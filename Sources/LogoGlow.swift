import AppKit
import SwiftUI
import ObjectiveC
import Darwin
import CoreGraphics
import IOKit.ps
import AVFoundation
import ServiceManagement
import Combine

// The private interface is loaded at runtime; no private framework is linked.
// API research: https://github.com/Ark0N/LogoLight/blob/main/docs/corebrightnessd.md
private final class LogoHardware {
    private typealias ReadIMP = @convention(c) (AnyObject, Selector, NSString) -> Unmanaged<AnyObject>?
    private typealias WriteIMP = @convention(c) (AnyObject, Selector, AnyObject, NSString) -> Bool
    private typealias KeyboardIMP = @convention(c) (AnyObject, Selector, AnyObject, NSString, UInt64) -> Bool
    private typealias IDsIMP = @convention(c) (AnyObject, Selector) -> Unmanaged<AnyObject>?
    private let client: NSObject
    private let read: ReadIMP
    private let write: WriteIMP
    private let keyboardWrite: KeyboardIMP?
    private let keyboardIDs: [UInt64]
    private typealias DisplayIMP = @convention(c) (AnyObject, Selector, AnyObject, NSString, UInt32) -> Bool
    private let displaySelector = NSSelectorFromString("setProperty:withKey:andDisplay:")
    private let displayWrite: DisplayIMP?
    private let readSelector = NSSelectorFromString("copyPropertyForKey:")
    private let writeSelector = NSSelectorFromString("setProperty:forKey:")
    private let keyboardSelector = NSSelectorFromString("setProperty:withKey:keyboardID:")

    init?() {
        guard dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_LAZY) != nil,
              let cls = NSClassFromString("BrightnessSystemClient") as? NSObject.Type,
              cls.instancesRespond(to: readSelector), cls.instancesRespond(to: writeSelector) else { return nil }
        guard let object = LGCreateClient(cls) else { return nil }
        client = object
        read = unsafeBitCast(object.method(for: readSelector), to: ReadIMP.self)
        write = unsafeBitCast(object.method(for: writeSelector), to: WriteIMP.self)
        keyboardWrite = object.responds(to: keyboardSelector) ? unsafeBitCast(object.method(for: keyboardSelector), to: KeyboardIMP.self) : nil
        displayWrite = object.responds(to: displaySelector) ? unsafeBitCast(object.method(for: displaySelector), to: DisplayIMP.self) : nil
        let idsSelector = NSSelectorFromString("copyKeyboardBacklightIDs")
        if let cls = NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type,
           cls.instancesRespond(to: idsSelector), let kb = LGCreateClient(cls) {
            let fn = unsafeBitCast(kb.method(for: idsSelector), to: IDsIMP.self)
            keyboardIDs = (fn(kb, idsSelector)?.takeRetainedValue() as? [NSNumber] ?? []).map { $0.uint64Value }
        } else { keyboardIDs = [] }
    }
    func get(_ key: String) -> Any? { read(client, readSelector, key as NSString)?.takeRetainedValue() }
    @discardableResult func set(_ key: String, _ value: AnyObject) -> Bool { write(client, writeSelector, value, key as NSString) }
    var mode: Int? { (get("LEBacklightMode") as? NSNumber)?.intValue }
    var factor: Double? {
        guard let value = (get("LEPWMState") as? [String: Any])?["Factor"] as? NSNumber,
              value.doubleValue.isFinite else { return nil }
        return min(1, max(0, value.doubleValue))
    }
    var supported: Bool { mode != nil && factor != nil }
    var canAnimate: Bool { supported && keyboardWrite != nil && !keyboardIDs.isEmpty }
    var lidClosed: Bool { (get("CBClamshellState") as? NSNumber)?.boolValue == true }
    func fade(_ state: Int, seconds: Double, closed: Bool = false) -> Bool {
        guard set("LEPWMFactorFadeDuration", NSNumber(value: seconds)),
              set("DisplayLogicalState", NSNumber(value: state)) else { return false }
        if (state == 1 || closed), let keyboardWrite {
            for id in keyboardIDs {
                if !keyboardWrite(client, keyboardSelector, NSNumber(value: closed ? 1 : 2), "DisplayLogicalState" as NSString, id), closed { return false }
            }
        }
        return true
    }
    private let mapKey = "LEPWMBrightnessNitsMapping"
    private let backupKey = "OriginalLogoMappingV2"
    private let flat: [[Double]] = [[0, 1000], [3.402823e38, 1000]]
    private var mapping: [[Double]]? {
        (get(mapKey) as? [[NSNumber]])?.map { $0.map(\.doubleValue) }
    }
    private func isOurMap(_ m: [[Double]]) -> Bool {
        m.count == 2 && m.allSatisfy { $0.count == 2 && abs($0[1] - 1000) < 0.01 } && m[0][0] == 0 && m[1][0] > 1e30
    }
    var mappingInstalled: Bool { mapping.map(isOurMap) ?? false }
    func installMapping() -> Bool {
        guard let current = mapping, !current.isEmpty else { return false }
        if isOurMap(current) { return UserDefaults.standard.array(forKey: backupKey) != nil }
        // Keep the exact device-specific mapping, never overwrite it with our flat mapping.
        UserDefaults.standard.set(current, forKey: backupKey)
        guard set(mapKey, flat as NSArray), mappingInstalled else { return false }
        if !lidClosed { _ = Self.rewriteDisplayBrightness() }
        return true
    }
    @discardableResult func restoreMapping() -> Bool {
        guard mappingInstalled else { return true }
        guard let original = UserDefaults.standard.array(forKey: backupKey) as? [[Double]], !original.isEmpty,
              set(mapKey, original as NSArray), !mappingInstalled else { return false }
        if !lidClosed { _ = Self.rewriteDisplayBrightness() }
        return true
    }
    static func displays() -> [CGDirectDisplayID] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 32), count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }
    static var connectedExternalDisplay: Bool { displays().contains { CGDisplayIsBuiltin($0) == 0 } }
    static var externalDisplay: Bool { displays().contains { CGDisplayIsBuiltin($0) == 0 && CGDisplayIsAsleep($0) == 0 } }
    static var awakeDisplay: Bool { displays().contains { CGDisplayIsAsleep($0) == 0 } }
    static func builtInBrightness() -> Double? {
        typealias Get = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
        guard let id = displays().first(where: { CGDisplayIsBuiltin($0) != 0 && CGDisplayIsAsleep($0) == 0 }),
              let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY) else { return nil }
        defer { dlclose(handle) }
        guard let symbol = dlsym(handle, "DisplayServicesGetBrightness") else { return nil }
        var value: Float = 0
        guard unsafeBitCast(symbol, to: Get.self)(id, &value) == 0, value.isFinite, (0...1).contains(value) else { return nil }
        return Double(value)
    }
    static func rewriteDisplayBrightness() -> Bool {
        typealias Get = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
        typealias Set = @convention(c) (UInt32, Float) -> Int32
        guard let id = displays().first(where: { CGDisplayIsBuiltin($0) != 0 && CGDisplayIsAsleep($0) == 0 }),
              let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY) else { return false }
        defer { dlclose(handle) }
        guard let g = dlsym(handle, "DisplayServicesGetBrightness"), let s = dlsym(handle, "DisplayServicesSetBrightness") else { return false }
        var value: Float = 0
        guard unsafeBitCast(g, to: Get.self)(id, &value) == 0, value.isFinite, value >= 0, value <= 1 else { return false }
        // Reapply exactly the current value; never change the user's screen brightness.
        return unsafeBitCast(s, to: Set.self)(id, value) == 0
    }
    var appliedMapping: Bool {
        guard let state = get("LEPWMState") as? [String: Any], let n = state["PWMNitsPreRestriction"] as? NSNumber else { return false }
        return abs(n.doubleValue - 1000) < 1
    }
    func overrideLid() -> Bool {
        guard lidClosed, let keyboardWrite, !keyboardIDs.isEmpty, let displayWrite else { return false }
        guard set("ClamshellUpdate", NSNumber(value: false)) else { return false }
        var ok = true
        for id in keyboardIDs {
            if !keyboardWrite(client, keyboardSelector, NSNumber(value: true), "ClamshellUpdate" as NSString, id) { ok = false }
            if !keyboardWrite(client, keyboardSelector, NSNumber(value: 1), "DisplayLogicalState" as NSString, id) { ok = false }
        }
        for id in Self.displays() {
            if !displayWrite(client, displaySelector, NSNumber(value: true), "ClamshellUpdate" as NSString, id) { ok = false }
        }
        if !ok { _ = set("ClamshellUpdate", NSNumber(value: true)) }
        return ok
    }
    func reset(awake: Bool, closed: Bool = false) {
        _ = set("LEPWMFactorFadeDuration", NSNumber(value: 0))
        if canAnimate && (awake || closed) {
            if closed { _ = set("ClamshellUpdate", NSNumber(value: false)) }
            _ = fade(1, seconds: 0.25, closed: closed)
            _ = fade(2, seconds: 0.25, closed: closed)
            _ = set("LEPWMFactorFadeDuration", NSNumber(value: 0))
        }
        if closed { _ = set("ClamshellUpdate", NSNumber(value: true)) }
    }
}

private enum LightMode: String, CaseIterable, Identifiable {
    case steady = "Steady", off = "Off", breathe = "Breathe", battery = "Battery", mic = "Mic", music = "Music", morse = "Morse Code", automatic = "Automatic", charging = "Charging", performance = "Performance", heartbeat = "Heartbeat", pattern = "Pattern", focus = "Focus", progress = "Progress", meeting = "Meeting", notifications = "Notifications", smart = "Smart"
    var id: String { rawValue }
    var detail: String {
        switch self {
        case .steady: return "Fixed logo brightness, or follows the screen when enabled."
        case .off: return "Dark, even after you quit."
        case .breathe: return "One gentle breath every five seconds by default."
        case .battery: return "Brightness follows remaining battery charge."
        case .mic: return "Reacts to room sound. Nothing is recorded or sent."
        case .music: return "Adaptive beat, build-up and drop lighting from system audio."
        case .morse: return "Flashes your message as Morse code using short dots and long dashes. Type a message and press Play in the main menu. Adjust timing in the Mode Guide."
        case .automatic: return "Original macOS lighting behavior."
        case .charging: return "Breathes while charging; steady when plugged in and not charging."
        case .performance: return "Follows total CPU utilization."
        case .heartbeat: return "A soft double pulse."
        case .pattern: return "Your own repeatable lighting pattern."
        case .focus: return "Start a focus timer; the logo dims as time passes."
        case .progress: return "Shows progress supplied by an opted-in local script."
        case .meeting: return "Glows when a local integration signals an active meeting."
        case .notifications: return "Soft pulses for notifications supplied by local integrations."
        case .smart: return "Chooses a light based on battery, quiet hours, charging and app brightness rules."
        }
    }
}

private func batteryFraction() -> Double? {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
          let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
    for source in sources {
        guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
              d["Type"] as? String == "InternalBattery",
              let current = d["Current Capacity"] as? NSNumber,
              let maxCapacity = d["Max Capacity"] as? NSNumber, maxCapacity.doubleValue > 0 else { continue }
        return min(1, max(0, current.doubleValue / maxCapacity.doubleValue))
    }
    return nil
}

// Only a scalar RMS envelope leaves the audio callback. No recording, file or network output.
private final class MicMeter {
    private let lock = NSLock()
    private var scalar = 0.0
    private var lastSample = 0.0
    private var engine: AVAudioEngine?
    var level: Double {
        lock.lock(); defer { lock.unlock() }
        return ProcessInfo.processInfo.systemUptime - lastSample < 0.4 ? scalar : 0
    }
    func start() throws {
        stop()
        let e = AVAudioEngine(), input = e.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw NSError(domain: "LogoGlow.Mic", code: 1) }
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            guard let self, let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return }
            let n = Int(buffer.frameLength)
            var sum = 0.0
            for i in 0..<n { let x = Double(samples[i]); sum += x*x }
            let db = 20 * log10(max(0.000001, sqrt(sum / Double(n))))
            let normalized = min(1, max(0, (db + 55) / 40))
            self.lock.lock()
            self.scalar += (normalized - self.scalar) * (normalized > self.scalar ? 0.7 : 0.22)
            self.lastSample = ProcessInfo.processInfo.systemUptime
            self.lock.unlock()
        }
        do { try e.start(); engine = e }
        catch { input.removeTap(onBus: 0); throw error }
    }
    func stop() {
        if let e = engine { e.stop(); e.inputNode.removeTap(onBus: 0); engine = nil }
        lock.lock(); scalar = 0; lastSample = 0; lock.unlock()
    }
}

@MainActor private final class LogoModel: ObservableObject {
    static let shared = LogoModel()
    @Published private(set) var available = false
    @Published private(set) var effectsAvailable = false
    @Published private(set) var mode: LightMode = .automatic
    @Published private(set) var factor = 0.0
    @Published private(set) var status = "Checking hardware..."
    @Published private(set) var independent = false
    @Published private(set) var battery: Double? = nil
    @Published private(set) var micActive = false
    @Published private(set) var musicActive = false
    @Published private(set) var musicStatus = "Music is off."
    @Published private(set) var musicNeedsAttention = false
    private var musicAccess = MusicAccessGate()
    func retryMusic() {
        guard mode == .music else { select(.music); return }
        guard musicTask == nil else { return }
        stopMusic()
        musicAccess.retry(); musicNeedsAttention=false
        musicStatus="Checking system audio access…"
    }
    func openMusicPrivacy() {
        if let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") { NSWorkspace.shared.open(url) }
    }
    private func musicWait(_ message: String) {
        musicAccess.failed(); musicNeedsAttention=true; musicStatus=message
    }
    @Published var intensity = 0.75 { didSet { prefs.set(intensity, forKey: "musicIntensity") } }
    private var music: MusicMeter?
    private var musicTask: Task<Void, Never>?
    private var musicGeneration = 0
    private var musicStartedAt = 0.0, nextMusicHealth = 0.0
    @Published private(set) var musicPeak = 0.0
    @Published private(set) var closedActive = false
    @Published private(set) var lidSession = false
    @Published private(set) var lidReady = false
    @Published private(set) var lidStatus = "Lid lighting off."
    private let lidLease = LidLease()
    private var nextLeaseBeat = 0.0, leaseDeadline = 0.0, nextLidRetry = 0.0
    private var lidRequested: Bool { litWithLidClosed || sleepLight }
    private var lidArmGate = LidArmGate()
    private var lidCleanupFailed = false
    private func setLidStatus(_ message: String) {
        if lidStatus != message { lidStatus = message }
    }
    private func standalonePowerOK() -> Bool {
        let p = PowerSnapshot.read()
        return lidPowerEligible(sourceKnown: p.sourceKnown, battery: batteryFraction(),
            thermalSafe: ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue)
    }
    private func prepareLidAutomatically() {
        guard lidRequested, !simulation, !lidSession, !closed, !systemSleeping else { return }
        guard !lidCleanupFailed else { setLidStatus("Sleep cleanup could not be confirmed. Restart your Mac before transport."); return }
        guard mode != .off && mode != .automatic && !automaticDark else {
            setLidStatus("Select Steady or an effect to enable lid lighting."); return
        }
        guard !lidArmGate.attempted else { return }
        guard standalonePowerOK() else {
            setLidStatus("Waiting for safe temperature and at least 20% battery."); return
        }
        if LogoHardware.connectedExternalDisplay {
            setLidStatus("External display connected; no sleep override needed."); return
        }
        guard independent && !screenSleeping && !locked else {
            setLidStatus("Preparing independent brightness. Keep the lid open."); return
        }
        guard lidArmGate.claim(eligible: available && effectsAvailable, helperIdle: lidLease.idle) else { return }
        guard lidLease.start() else {
            setLidStatus("Keep-awake helper could not start. Turn lid lighting off and on to retry."); return
        }
        lidSession = true; lidReady = false; nextLeaseBeat = 0; leaseDeadline = now + 1800
        setLidStatus("Preparing closed-lid lighting…")
    }
    private func lidPreferenceChanged(wasRequested: Bool) {
        if !lidRequested {
            endClosed(); stopLidSession(); setLidStatus("Lid lighting off.")
        } else if !wasRequested {
            lidArmGate.reset(); setLidStatus("Preparing closed-lid lighting…")
        }
        nextLidRetry = 0
    }
    func stopLidSession(_ reason: String = "Temporary session ended.") {
        guard lidSession else { return }
        if closed { closedExpired = true; endClosed(); pause() }
        lidLease.stop(); lidSession = false; lidReady = false; lidStatus = reason
    }
    private func pollLidSession(_ t: Double) {
        guard lidSession, t >= nextLeaseBeat else { return }
        nextLeaseBeat = t + 1
        guard lidRequested, mode != .off, !smartWantsDark, !systemSleeping, t < leaseDeadline,
              !LogoHardware.connectedExternalDisplay,
              standalonePowerOK(), lidLease.heartbeat() else {
            stopLidSession("Session ended. Reopen the lid or toggle lid lighting off and on to retry."); return
        }
        if lidLease.ready && !lidReady { lidReady = true; lidStatus = "Ready — close the lid on a desk." }
        if !lidReady && t > leaseDeadline - 1790 { stopLidSession("Keep-awake helper did not confirm readiness. Toggle lid lighting to retry.") }
    }
    @Published var followScreenBrightness = false { didSet {
        prefs.set(followScreenBrightness, forKey: "followScreenBrightness")
        if !followScreenBrightness { screenGate.update(enabled: false, lidClosed: false, brightness: nil); screenBrightness = nil }
        pollTime = 0; nextTarget = 0
    } }
    @Published private(set) var screenBrightness: Double? = nil
    private var screenGate = ScreenFollowGate()
    var followingScreen: Bool { followScreenBrightness && effectMode && !closed }
    var effectiveBrightness: Double {
        guard followingScreen else { return brightness }
        return screenGate.effective(manual: brightness)
    }
    private var smartWantsDark: Bool { mode == .smart && (smartState == .critical || smartState == .quiet) }
    @Published var brightness = 0.65 { didSet { prefs.set(brightness, forKey: "brightness"); if mode == .steady { nextTarget = 0 } } }
    @Published var period = 5.0 { didSet { prefs.set(period, forKey: "period") } }
    @Published var litWithLidClosed = false { didSet {
        prefs.set(litWithLidClosed, forKey: "litWithLidClosed")
        if oldValue != litWithLidClosed { lidPreferenceChanged(wasRequested: oldValue || sleepLight) }
    } }
    @Published var sleepLight = false { didSet {
        prefs.set(sleepLight, forKey: "sleepLight")
        if !sleepLight { previewUntil = 0 }
        if oldValue != sleepLight { lidPreferenceChanged(wasRequested: oldValue || litWithLidClosed); nextPhase = 0; nextTarget = 0 }
    } }
    @Published var guideOpen = false
    @Published private(set) var morseMessage = "SOS"
    @Published var morseDraft = "SOS" { didSet { if oldValue != morseDraft { morseError = "" } } }
    @Published var morseUnit = 0.75 { didSet { prefs.set(morseUnit,forKey:"morseUnit"); resetMorse() } }
    @Published var morseRepeat = false { didSet { prefs.set(morseRepeat,forKey:"morseRepeat"); resetMorse() } }
    @Published private(set) var morseError = ""
    private var morseTimeline = MorseMessage("SOS")!
    private var morseStart: Double?
    private var morseLastMark: Bool?
    private func resetMorse() { morseStart=nil; morseLastMark=nil }
    @discardableResult func applyMorse() -> Bool {
        guard let code = MorseMessage(morseDraft) else { morseError="Use 1–80 letters, digits, spaces or supported punctuation."; return false }
        morseMessage=code.text; morseDraft=code.text; morseTimeline=code
        prefs.set(code.text,forKey:"morseMessage"); morseError=""; resetMorse(); return true
    }
    func replayMorse() { guard applyMorse() else { return }; if mode == .morse { resetMorse() } else { select(.morse) } }
    var morseCode: String { MorseMessage(morseDraft)?.notation ?? "—" }
    var morseDuration: Double { Double(morseTimeline.totalUnits)*morseUnit }

    let simulation = ProcessInfo.processInfo.environment["LOGOGLOW_SIMULATE"] == "1"
    private var prefs: UserDefaults { simulation ? (UserDefaults(suiteName: "local.logoglow.simulation") ?? .standard) : .standard }
    @Published var patternKind: PatternKind = .breathe { didSet { prefs.set(patternKind.rawValue,forKey:"patternKind") } }
    @Published var patternDuration = 3.0 { didSet { prefs.set(patternDuration,forKey:"patternDuration") } }
    @Published var patternMinimum = 0.10 { didSet { prefs.set(patternMinimum,forKey:"patternMinimum") } }
    @Published var patternPeak = 1.0 { didSet { prefs.set(patternPeak,forKey:"patternPeak") } }
    @Published var notificationKind: PatternKind = .doublePulse { didSet { prefs.set(notificationKind.rawValue,forKey:"notificationKind") } }
    @Published var notificationCycle = 3.0 { didSet { prefs.set(notificationCycle,forKey:"notificationCycle") } }
    @Published var notificationMinimum = 0.1 { didSet { prefs.set(notificationMinimum,forKey:"notificationMinimum") } }
    @Published var notificationPeak = 1.0 { didSet { prefs.set(notificationPeak,forKey:"notificationPeak") } }
    @Published var notificationDuration = 12.0 { didSet { prefs.set(notificationDuration,forKey:"notificationDuration") } }
    private var notificationPreviewStart: Double?
    func previewNotification() {
        if mode != .notifications { select(.notifications) }
        guard mode == .notifications else { return }
        notificationPreviewStart=now; nextTarget=0
    }
    func stopNotificationPreview() { notificationPreviewStart=nil; nextTarget=0 }
    @Published var quietHours = true { didSet { prefs.set(quietHours,forKey:"quietHours") } }
    @Published var autoCharging = true { didSet { prefs.set(autoCharging,forKey:"autoCharging") } }
    @Published var scriptControl = false { didSet { prefs.set(scriptControl,forKey:"scriptControl"); lastCommandID = simulation ? "" : (LocalControl.load("command.json",as:ControlCommand.self)?.id ?? "") } }
    @Published private(set) var loginEnabled = false
    @Published private(set) var loginState: LoginRegistrationState = .notRegistered
    @Published private(set) var loginError = ""
    var loginInstalled: Bool {
        loginInstallLocationAllowed(bundle: Bundle.main.bundleURL, home: FileManager.default.homeDirectoryForCurrentUser)
    }
    var loginNotice: String {
        if simulation { return "" }
        if !loginInstalled { return "Install LogoGlow in Applications and reopen it to manage login items." }
        if loginState == .requiresApproval { return "Waiting for approval in Login Items." }
        return loginError
    }
    func openLoginSettings() { SMAppService.openSystemSettingsLoginItems() }
    func refreshLoginStatus() {
        guard !simulation else { return }
        let state: LoginRegistrationState
        switch SMAppService.mainApp.status {
        case .enabled: state = .enabled
        case .requiresApproval: state = .requiresApproval
        case .notRegistered: state = .notRegistered
        case .notFound: state = .notFound
        @unknown default: state = .unknown
        }
        if state != loginState {
            loginState = state
            loginError = ""
        }
        if loginEnabled != state.registered { loginEnabled = state.registered }
    }
    @Published var appRules: [String:Double] = [:]
    @Published var appBundleID = ""
    @Published var appBrightness = 0.5
    private var frontAppLevel: Double?
    func saveAppRule() {
        let id=appBundleID.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !id.isEmpty, id.count <= 200, id.contains("."), !id.contains(" "), appRules.count<50 || appRules[id] != nil else { featureStatus="Enter a valid bundle identifier; up to 50 app rules."; return }
        appRules[id]=appBrightness; prefs.set(appRules,forKey:"appRules"); appBundleID=""; featureStatus="App rule saved."
    }
    func removeAppRule(_ id:String) { appRules.removeValue(forKey:id); prefs.set(appRules,forKey:"appRules") }
    @Published var hotkeyEnabled = false
    func setHotkey(_ value: Bool) {
        if value && !simulation {
            hotkeyEnabled=LGInstallHotKey { Task { @MainActor in LogoModel.shared.toggleLight() } }
            if !hotkeyEnabled { featureStatus="Option-Command-L is unavailable or already in use." }
        } else { LGRemoveHotKey(); hotkeyEnabled=false }
        prefs.set(hotkeyEnabled,forKey:"hotkeyEnabled")
    }
    @Published var presets: [LightingPreset] = []
    @Published var presetName = ""
    @Published var focusMinutes = 25.0
    @Published private(set) var focusRemaining: Double = 0
    @Published private(set) var focusRunning = false
    @Published private(set) var featureStatus = ""
    @Published var musicStyle: MusicStyle = .adaptive { didSet { prefs.set(musicStyle.rawValue,forKey:"musicStyle") } }
    @Published private(set) var cpuLevel = 0.0
    @Published private(set) var power = PowerSnapshot()
    private let cpu = CPUMeter()
    private var focusEnd = 0.0, focusLength = 0.0, focusFinished = 0.0
    private var nextFeaturePoll = 0.0, automaticDark = false
    private var lastCommandID = ""
    private var previousMode: LightMode = .steady
    private var smartState = SmartRule.normal
    private var progressSignal: ExternalSignal?, meetingSignal: ExternalSignal?, notificationSignal: ExternalSignal?
    // The first eligible installed launch opts in once; never re-register after
    // a user disables the login item or macOS removes it later.
    private func applyDefaultLogin() {
        guard !simulation else { return }
        refreshLoginStatus()
        let key = "loginDefaultHandledV115"
        let action = defaultLoginAction(installed: loginInstalled, handled: prefs.bool(forKey: key), state: loginState)
        guard action != .deferUntilInstalled else { return }
        prefs.set(true, forKey: key)
        if action == .register { setLogin(true, openApprovalSettings: false) }
    }
    func setLogin(_ enabled: Bool, openApprovalSettings: Bool = true) {
        guard !simulation else { return }
        guard loginInstalled else { loginError = "Move LogoGlow into Applications first."; return }
        prefs.set(true, forKey: "loginDefaultHandledV115")
        refreshLoginStatus()
        loginError = ""
        let service = SMAppService.mainApp
        // A pending registration is already registered. Do not ask repeatedly.
        if enabled && loginState == .requiresApproval { if openApprovalSettings { openLoginSettings() }; return }
        if !loginState.needsChange(to: enabled) { return }
        var failure: NSError?
        do { if enabled { try service.register() } else { try service.unregister() } }
        catch { failure = error as NSError }
        refreshLoginStatus()
        if enabled && loginState == .requiresApproval { if openApprovalSettings { openLoginSettings() }; return }
        if loginEnabled != enabled || (!enabled && loginState == .unknown) {
            if let failure {
                loginError = "Login item: \(failure.localizedDescription) (\(failure.domain), \(failure.code))."
            } else {
                loginError = "macOS has not confirmed the login-item change. Check Login Items."
            }
        }
    }
    func startFocus() { focusLength = clamp(focusMinutes,1,120)*60; focusEnd = now+focusLength; focusRemaining = focusLength; focusFinished = 0; focusRunning = true }
    func stopFocus() { focusRunning = false; focusRemaining = 0; focusFinished = 0; focusEnd = 0 }
    func toggleLight() { if mode == .off { select(effectsAvailable && previousMode != .off ? previousMode : .automatic) } else { select(.off) } }
    func setModeToggle(_ selected: LightMode, enabled: Bool) {
        if enabled { if mode != selected { select(selected) } }
        else if mode == selected { select(effectsAvailable ? .steady : .automatic) }
    }
    private func savePresets() { if let data = try? JSONEncoder().encode(presets) { prefs.set(data,forKey:"presets") } }
    func addPreset() {
        let name = presetName.trimmingCharacters(in:.whitespacesAndNewlines)
        let preset = LightingPreset(name:name,mode:LightMode.pattern.rawValue,brightness:brightness,pattern:patternKind,duration:patternDuration,minimum:patternMinimum,period:period,intensity:intensity,patternPeak:patternPeak)
        guard preset.valid, presets.count < 50 else { featureStatus = "Enter a name (1-80 characters); maximum 50 profiles."; return }
        presets.append(preset); savePresets(); presetName = ""; featureStatus = "Preset saved."
    }
    func usePreset(_ p: LightingPreset) { guard p.valid, let selected = LightMode(rawValue:p.mode) else { return }; brightness=p.brightness; patternKind=p.pattern; patternDuration=p.duration; patternMinimum=p.minimum; patternPeak=p.patternPeak ?? 1; period=p.period; intensity=p.intensity; if selected == .morse { if let message=p.morseMessage { morseDraft=message; applyMorse() }; if let unit=p.morseUnit { morseUnit=unit }; if let repeating=p.morseRepeat { morseRepeat=repeating } }; select(selected) }
    func deletePreset(_ p: LightingPreset) { presets.removeAll { $0.id == p.id }; savePresets() }
    func exportPresets() {
        let dialog = NSSavePanel(); dialog.nameFieldStringValue="LogoGlow-presets.json"
        guard dialog.runModal() == .OK, let url=dialog.url else { return }
        do { try JSONEncoder().encode(presets).write(to:url,options:.atomic); featureStatus="Presets exported." } catch { featureStatus=error.localizedDescription }
    }
    func importPresets() {
        let dialog=NSOpenPanel(); dialog.allowsMultipleSelection=false; dialog.canChooseDirectories=false
        guard dialog.runModal() == .OK, let url=dialog.url else { return }
        do { let attrs=try FileManager.default.attributesOfItem(atPath:url.path); guard ((attrs[.size] as? NSNumber)?.intValue ?? 1000000)<100000 else { featureStatus="Preset file too large."; return }
            let list=try JSONDecoder().decode([LightingPreset].self,from:Data(contentsOf:url)); guard list.allSatisfy({$0.valid && LightMode(rawValue:$0.mode) != nil}), presets.count+list.count <= 50 else { featureStatus="Invalid presets or too many profiles."; return }
            for var p in list { p.id=UUID(); presets.append(p) }; savePresets(); featureStatus="Presets imported."
        } catch { featureStatus=error.localizedDescription }
    }
    private func featurePoll(_ t: Double) {
        guard t >= nextFeaturePoll else { return }; nextFeaturePoll=t+0.5
        if mode == .performance { cpuLevel = simulation ? (sin(t/3)+1)/2 : (cpu.read() ?? cpuLevel) }
        if mode == .smart { smartState=smartRule(battery:battery,plugged:power.plugged,hour:Calendar.current.component(.hour,from:Date()),quiet:quietHours,charging:autoCharging) }
        if focusRunning { focusRemaining=max(0,focusEnd-t); if focusRemaining == 0 { focusRunning=false; focusFinished=t+12 } }
        if scriptControl && !simulation {
            progressSignal=LocalControl.signal("progress"); meetingSignal=LocalControl.signal("meeting"); notificationSignal=LocalControl.signal("notification")
            if let cmd=LocalControl.load("command.json",as:ControlCommand.self), cmd.id != lastCommandID { lastCommandID=cmd.id; if cmd.valid(at:Date().timeIntervalSince1970) {
                switch cmd.action { case "mode": if let v=cmd.mode, let selected=LightMode(rawValue:v) { select(selected) }; case "brightness": if let v=cmd.value, (5...100).contains(v) { brightness=v/100 }; case "toggle": toggleLight(); case "focus": if let v=cmd.value, (1...120).contains(v) { select(.focus); focusMinutes=v; startFocus() }; default: break }
            } }
        } else { progressSignal=nil; meetingSignal=nil; notificationSignal=nil }
        if mode == .smart {
            let bundle=simulation ? nil : NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            frontAppLevel=bundle.flatMap { appRules[$0] }
            featureStatus=smartState == .normal && frontAppLevel != nil ? "Active rule: foreground app" : "Active rule: \(smartState.rawValue)"
        }
    }
    private func automaticOff(_ off: Bool) -> Bool {
        if off == automaticDark { return true }
        if off {
            // Screen dimming must not cancel an already armed closed-lid lease.
            // Smart battery/quiet rules still take precedence and stop the helper.
            endClosed(); pause()
            if smartWantsDark { stopLidSession() }
            prefs.set(true,forKey:"automaticWasDark")
            if !simulation && (h?.set("LEBacklightMode",NSNumber(value:0)) != true || h?.mode != 0) {
                prefs.set(false,forKey:"automaticWasDark"); status="Automatic logo off rejected or not confirmed."; return false
            }
            automaticDark=true; factor=0
        } else {
            if !simulation && (h?.set("LEBacklightMode",NSNumber(value:2)) != true || h?.mode != 2) {
                status="Automatic logo restore not confirmed."; return false
            }
            automaticDark=false; prefs.set(false,forKey:"automaticWasDark"); mappingTime=0; nextTarget=0; pollTime=0
            if simulation { virtualFrom=1; virtualTo=1; virtualDuration=0 }
            status=mode.detail
        }
        return true
    }
    private var h: LogoHardware?
    private let mic = MicMeter()
    private var timer: Timer?
    private var tokens: [NSObjectProtocol] = []
    private var lockTokens: [NSObjectProtocol] = []
    private var systemSleeping = false, screenSleeping = false, locked = false
    private var previousClosed = false, closedDeadline = 0.0, closedExpired = false
    private var active = false, started = false, mappingTime = 0.0, pollTime = 0.0
    private var nextTarget = 0.0, nextPhase = 0.0, up = true
    private var nextBatteryPoll = 0.0
    private var previewUntil = 0.0
    private var direction = 2, moving = false, target = 1.0, deadline = 0.0
    private var lastCommand = 0.0, lastActivation = 0.0
    private var held = false
    private var virtualFrom = 1.0, virtualTo = 1.0, virtualStart = 0.0, virtualDuration = 0.0, virtualState = 2
    private var micRequest = 0
    private var micPending = false
    private var now: Double { ProcessInfo.processInfo.systemUptime }
    private var closed: Bool { h?.lidClosed ?? false }
    private var effectMode: Bool { mode != .off && mode != .automatic }
    private var isPreview: Bool { previewUntil > now }
    private var runnable: Bool { !systemSleeping && (closedActive || (!closed && !screenSleeping && !locked)) }
    func start() {
        guard !started else { return }; started = true
        let d = prefs
        followScreenBrightness = d.bool(forKey: "followScreenBrightness")
        if let value = d.object(forKey: "brightness") as? Double { brightness = clamp(value,0.05,1) }
        if let value = d.object(forKey: "period") as? Double { period = clamp(value,3,10) }
        // Old versions did not automatically prevent sleep. Require a fresh opt-in
        // once on upgrade rather than silently reinterpreting a saved preference.
        if d.bool(forKey: "automaticLidConsentV104") {
            litWithLidClosed = d.bool(forKey: "litWithLidClosed")
            sleepLight = d.bool(forKey: "sleepLight")
        } else {
            d.set(false, forKey: "litWithLidClosed"); d.set(false, forKey: "sleepLight")
            d.set(true, forKey: "automaticLidConsentV104")
        }
        d.removeObject(forKey: "lidAllowBattery")
        patternKind=PatternKind(rawValue:d.string(forKey:"patternKind") ?? "") ?? .breathe
        patternDuration=clamp(d.object(forKey:"patternDuration") as? Double ?? 3,2,15)
        patternMinimum=clamp(d.object(forKey:"patternMinimum") as? Double ?? 0.10,0.02,1)
        patternPeak=clamp(d.object(forKey:"patternPeak") as? Double ?? 1,0.05,1)
        notificationKind=PatternKind(rawValue:d.string(forKey:"notificationKind") ?? "") ?? .doublePulse
        notificationCycle=clamp(d.object(forKey:"notificationCycle") as? Double ?? 3,2,15)
        notificationMinimum=clamp(d.object(forKey:"notificationMinimum") as? Double ?? 0.1,0.02,1)
        notificationPeak=clamp(d.object(forKey:"notificationPeak") as? Double ?? 1,0.05,1)
        notificationDuration=clamp(d.object(forKey:"notificationDuration") as? Double ?? 12,2,20)
        quietHours=d.object(forKey:"quietHours") as? Bool ?? true; autoCharging=d.object(forKey:"autoCharging") as? Bool ?? true
        appRules=(d.dictionary(forKey:"appRules") as? [String:Double] ?? [:]).filter { (0.05...1).contains($0.value) }; scriptControl=d.bool(forKey:"scriptControl")
        d.removeObject(forKey:"autoAgents")
        if d.string(forKey:"mode") == "Agents" { d.set("Steady",forKey:"mode") }
        if d.string(forKey:"previousMode") == "Agents" { d.set("Steady",forKey:"previousMode") }
        if let stored = d.string(forKey:"morseMessage"), let code = MorseMessage(stored) { morseMessage = code.text; morseDraft = code.text }
        morseUnit = clamp(d.object(forKey:"morseUnit") as? Double ?? 0.75,0.60,1.50)
        morseRepeat = d.object(forKey:"morseRepeat") as? Bool ?? false
        morseTimeline = MorseMessage(morseMessage)!
        musicStyle=MusicStyle(rawValue:d.string(forKey:"musicStyle") ?? "") ?? .adaptive
        if let data=d.data(forKey:"presets"), let list=try? JSONDecoder().decode([LightingPreset].self,from:data) { presets=Array(list.map { p in var migrated=p; if p.mode == "Agents" { migrated.mode = "Steady" }; return migrated }.filter { $0.valid && LightMode(rawValue:$0.mode) != nil }.prefix(50)); savePresets() }
        if !simulation { applyDefaultLogin(); if d.bool(forKey:"hotkeyEnabled") { setHotkey(true) } }
        if let value = d.object(forKey: "musicIntensity") as? Double { intensity = clamp(value,0.1,1) }
        if !simulation { h = LogoHardware() }
        available = simulation || (h?.supported ?? false)
        effectsAvailable = simulation || (h?.canAnimate ?? false)
        guard available else { status = "Compatible PROLED hardware not detected."; return }
        if !simulation { h?.reset(awake: !closed, closed: closed); _ = h?.restoreMapping() }
        // Recover a temporary hardware Off after a crash; never undo explicit Off.
        if (d.bool(forKey:"automaticWasDark") || d.bool(forKey:"smartWasDark")), d.string(forKey:"mode") != LightMode.off.rawValue {
            if !simulation, h?.mode == 0 { _ = h?.set("LEBacklightMode",NSNumber(value:2)) }
        }
        d.set(false,forKey:"automaticWasDark"); d.removeObject(forKey:"smartWasDark")
        mode = (simulation ? d.string(forKey:"mode") == "Off" : h?.mode == 0) ? .off : .automatic
        factor = mode == .off ? 0 : (h?.factor ?? 1)
        previousMode = LightMode(rawValue: d.string(forKey: "previousMode") ?? "") ?? .steady
        // Do not resume audio capture just by restoring the master switch after a relaunch.
        if previousMode == .mic || previousMode == .music || previousMode == .off { previousMode = .steady }
        previousClosed = closed
        if mode != .off, let saved = d.string(forKey: "mode"), let selected = LightMode(rawValue: saved), selected != .off, selected != .mic, selected != .music {
            select(selected)
        } else if mode != .off && effectsAvailable { select(.steady) } else { status = simulation ? "Simulation — no hardware writes" : mode.detail }
        let center = NSWorkspace.shared.notificationCenter
        let events: [(Notification.Name, Int)] = [(NSWorkspace.willSleepNotification, 0), (NSWorkspace.didWakeNotification, 1), (NSWorkspace.screensDidSleepNotification, 2), (NSWorkspace.screensDidWakeNotification, 3)]
        for (name, event) in events {
            tokens.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.powerEvent(event) }
            })
        }
        for (name, value) in [("com.apple.screenIsLocked", true), ("com.apple.screenIsUnlocked", false)] {
            lockTokens.append(DistributedNotificationCenter.default().addObserver(forName: Notification.Name(name), object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.locked = value }
            })
        }
        timer = Timer(timeInterval: 0.04, repeats: true) { [weak self] _ in Task { @MainActor in self?.tick() } }
        if let timer { RunLoop.main.add(timer, forMode: .common) }
    }
    private func powerEvent(_ event: Int) {
        switch event {
        case 0: systemSleeping = true; if closed { closedExpired = true }; endClosed(); pause(); stopLidSession("Mac is sleeping; session ended.")
        case 1: systemSleeping = false; screenSleeping = false; mappingTime = 0; nextTarget = 0; if !simulation && !closed { _ = LogoHardware.rewriteDisplayBrightness() }
        case 2: screenSleeping = true; if !closedActive && !lidRequested { pause() }
        case 3: screenSleeping = false; mappingTime = 0; nextTarget = 0
        default: break
        }
    }
    private func stopMic() { micRequest += 1; micPending = false; mic.stop(); micActive = false }
    private func startMic() {
        guard mode == .mic, !micActive, !micPending, !simulation else { return }
        micPending = true
        micRequest += 1; let request = micRequest
        let begin: @MainActor () -> Void = { [weak self] in
            guard let self, self.micRequest == request, self.mode == .mic, self.runnable, !self.closedActive else { return }
            self.micPending = false
            do { try self.mic.start(); self.micActive = true; self.status = "Listening locally · no recording" }
            catch { self.select(.steady); self.status = "Microphone unavailable; switched to Steady." }
        }
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: begin()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { allowed in
                Task { @MainActor in
                    guard self.micRequest == request, self.mode == .mic else { return }
                    if allowed { begin() } else { self.select(.steady); self.status = "Microphone permission denied." }
                }
            }
        default: select(.steady); status = "Allow microphone access in System Settings to use Mic."
        }
    }
    private func stopMusic() {
        musicGeneration += 1
        musicTask?.cancel(); musicTask = nil
        if let meter = music { Task { await meter.stop() } }
        music = nil; musicActive = false; musicPeak = 0
        if mode == .music && !musicNeedsAttention { musicStatus="System audio paused." }
    }
    private func startMusic() {
        guard !simulation, music == nil, musicTask == nil, mode == .music, !musicAccess.blocked else { return }
        let meter = MusicMeter(); music = meter; musicGeneration += 1
        let generation = musicGeneration
        musicStatus = "Connecting to system audio…"; musicNeedsAttention=false
        musicTask = Task { @MainActor [weak self] in
            do {
                try await meter.start()
                guard let self, self.musicGeneration == generation else { await meter.stop(); return }
                guard self.mode == .music, self.runnable, !Task.isCancelled else { self.stopMusic(); return }
                self.musicActive = true; self.musicTask = nil; self.musicStartedAt = self.now; self.nextMusicHealth = 0; self.musicStatus = "Waiting for system audio. Play a song."
            } catch {
                guard let self, self.musicGeneration == generation else { await meter.stop(); return }
                self.stopMusic()
                self.musicWait("Capture could not start: \(error.localizedDescription). Check privacy access, quit and reopen if just granted, or click Retry audio.")
            }
        }
    }
    func select(_ newMode: LightMode) {
        guard available else { return }
        guard newMode == .off || newMode == .automatic || effectsAvailable else { status = "Advanced interface unavailable."; return }
        if mode != .off && newMode == .off { previousMode=mode; prefs.set(mode.rawValue, forKey: "previousMode") }
        stopMic(); stopMusic(); endClosed(); pause(); previewUntil = 0
        if newMode == .off || newMode == .automatic { stopLidSession() }
        else if mode == .off || mode == .automatic { lidArmGate.reset() }
        if !simulation, h?.mode != (newMode == .off ? 0 : 2), h?.set("LEBacklightMode", NSNumber(value: newMode == .off ? 0 : 2)) != true {
            status = "macOS rejected the logo mode."; return
        }
        if !simulation, h?.mode != (newMode == .off ? 0 : 2) { status = "Mode change not confirmed by macOS."; return }
        mode = newMode; prefs.set(newMode.rawValue, forKey: "mode"); automaticDark=false; prefs.set(false,forKey:"automaticWasDark"); pollTime=0; featureStatus = ""; nextFeaturePoll = 0
        notificationPreviewStart=nil
        if newMode == .music { musicAccess.retry(); musicNeedsAttention=false; musicStatus="Checking system audio access…" }
        else { musicStatus="Music is off."; musicNeedsAttention=false }
        if newMode == .off || newMode == .automatic {
            _ = h?.restoreMapping(); independent = false; factor = newMode == .off ? 0 : 1
        }
        if simulation { virtualFrom = newMode == .off ? 0 : 1; virtualTo = virtualFrom; virtualDuration = 0; virtualState = 2 }
        status = newMode.detail
        mappingTime = 0; nextTarget = 0
    }
    func showSleepPreview() {
        guard effectsAvailable, mode != .off, runnable else { return }
        previewUntil = now + 10; nextPhase = 0; up = true; moving = false; nextTarget = 0; mappingTime = 0
    }
    private func pause() {
        if active { h?.reset(awake: !closed && !screenSleeping && !systemSleeping, closed: closed); _ = h?.restoreMapping() }
        active = false; independent = false; moving = false; held = false; stopMic(); stopMusic(); nextTarget = 0; resetMorse()
    }
    private func endClosed() {
        guard closedActive else { return }
        h?.reset(awake: !closed, closed: closed); closedActive = false; active = false; moving = false
        _ = h?.restoreMapping(); independent = false; nextTarget = 0
    }
    private func updateLid() {
        let lid = closed
        if lid != previousClosed {
            previousClosed = lid; closedExpired = false; nextLidRetry = 0
            if lid {
                // Preserve the already-applied mapping: there may be no built-in
                // display brightness event to apply it after the lid closes.
                stopMic(); stopMusic(); moving = false; held = false; resetMorse()
                closedDeadline = now + 1800
            } else {
                endClosed(); stopLidSession("Lid opened; preparing for next closure."); lidArmGate.reset()
                closedDeadline = 0; nextTarget = 0; mappingTime = 0; status = mode.detail
                if !simulation { _ = LogoHardware.rewriteDisplayBrightness() }
            }
        }
        guard lid else { return }
        if closedDeadline == 0 { closedDeadline = now + 1800 }
        if now >= closedDeadline { closedExpired = true }
        let external = LogoHardware.externalDisplay
        let allowed = closedLidEligible(requested: lidRequested, logoOn: mode != .off && !automaticDark,
            lidClosed: lid, systemAwake: !systemSleeping, displayAwake: external || lidReady,
            battery: battery, thermalSafe: ProcessInfo.processInfo.thermalState.rawValue < ProcessInfo.ThermalState.serious.rawValue,
            expired: closedExpired, supported: effectsAvailable, sourceKnown: power.sourceKnown)
        if !allowed {
            if closedActive { endClosed() }
            if active { pause() }
            return
        }
        if now >= nextLidRetry {
            nextLidRetry = now + 2
            // The daemon may reset lid state as displays come and go. Refresh
            // while eligible, and retry transient writes rather than latching failure.
            if h?.overrideLid() == true {
                if !closedActive {
                    closedActive = true; nextPhase = 0; up = true; mappingTime = 0; nextTarget = 0
                    status = sleepLight ? "Sleep light · closed lid, Mac awake" : "Lit with lid closed · Mac awake"
                }
            } else {
                if closedActive { endClosed() }
                status = "Waiting for closed-lid hardware override…"
            }
        }
    }
    private func activate() -> Bool {
        if !simulation {
            guard let h, h.installMapping() else { _ = h?.restoreMapping(); status = "Independent mapping unavailable; automatic lighting retained."; return false }
        }
        resetMorse(); active = true; lastActivation=now; held = false; independent = simulation || (h?.appliedMapping ?? false); nextTarget = 0; nextPhase = 0; up = true
        return true
    }
    private func readFactor() -> Double? {
        if !simulation { return h?.factor }
        if virtualDuration <= 0 { return virtualTo }
        let t = min(1, max(0, (now - virtualStart) / virtualDuration))
        let p = t >= 1 ? 1 : 1 - (1 + 6.51*t)*exp(-6.51*t)
        return virtualFrom + (virtualTo-virtualFrom)*p
    }
    private func fade(_ state: Int, _ duration: Double) -> Bool {
        if simulation {
            if virtualState != state { virtualFrom = readFactor() ?? factor; virtualTo = state == 2 ? 1 : 0; virtualStart = now; virtualDuration = duration; virtualState = state }
            return true
        }
        return h?.fade(state, seconds: duration, closed: closedActive) ?? false
    }
    // Stretch the full hardware fade so its crossing of an intermediate target occurs at the desired time.
    private func move(_ level: Double, over seconds: Double) {
        guard let current = readFactor() else { fail("Logo state unavailable."); return }
        target = min(1, max(0.02, level)); direction = target >= current ? 2 : 1
        if abs(current-target) < 0.015 && !moving {
            if !held {
                guard fade(1, 1e9), fade(2, 1e9) else { fail("Could not hold brightness."); return }
                held = true
            }
            return
        }
        let distance = direction == 2 ? 1-current : current
        let fraction = min(0.999, max(0.001, abs(target-current)/max(0.001,distance)))
        var lo = 0.0, hi = 1.0
        for _ in 0..<22 { let m = (lo+hi)/2; if 1-(1+6.51*m)*exp(-6.51*m) < fraction { lo = m } else { hi = m } }
        let duration = min(120, max(0.12, seconds/max(0.025,(lo+hi)/2)))
        guard fade(direction == 2 ? 1 : 2, 1e9), fade(direction, duration) else { fail("Hardware rejected fade."); return }
        moving = true; held = false; deadline = now + seconds + 1.1; lastCommand = now
    }
    private func fail(_ reason: String) {
        if closed { closedExpired = true }; endClosed(); pause(); stopLidSession(); _ = h?.restoreMapping(); mode = .automatic; prefs.set(mode.rawValue, forKey: "mode"); status = reason + " Automatic mode selected; check diagnostics if the logo remains stuck."
    }
    private func tick() {
        let t = now
        guard available else { return }
        if t >= pollTime {
            pollTime = t + 0.25
            if t >= nextBatteryPoll { battery = simulation ? 0.76 : batteryFraction(); power = simulation ? PowerSnapshot(plugged:true,charging:true,sourceKnown:true) : PowerSnapshot.read(); nextBatteryPoll = t + 3 }
            if !simulation {
                pollLidSession(t)
                if !lidLease.reap() { lidCleanupFailed = true; lidStatus = "Sleep cleanup could not be confirmed. Restart your Mac before transport." }
            }
            let value = followingScreen && !systemSleeping && !simulation ? LogoHardware.builtInBrightness() : nil
            let prior = screenGate.level
            screenGate.update(enabled: followingScreen, lidClosed: closed, brightness: value)
            if screenBrightness != screenGate.level { screenBrightness = screenGate.level }
            if prior != screenGate.level { nextTarget = 0 }
            if !automaticDark { updateLid() }
            if !simulation && !screenGate.dark { prepareLidAutomatically() }
            if !simulation, h?.mode == 0 && mode != .off && !automaticDark { endClosed(); pause(); stopLidSession(); _ = h?.restoreMapping(); mode = .off; prefs.set(mode.rawValue,forKey:"mode"); status = mode.detail }
            if !simulation, mode == .off, let state = h?.mode, state != 0 { mode = .automatic; status = mode.detail }
            if active, !simulation { let before=independent; independent = h?.appliedMapping ?? false; if before && !independent { lastActivation=t } }
            if !active && mode == .automatic { factor=simulation ? 1 : (h?.factor ?? 0) }
        }
        featurePoll(t)
        let dark = mode != .off && (screenGate.dark || smartWantsDark)
        if smartWantsDark && lidSession { stopLidSession() }
        if dark || automaticDark {
            guard !systemSleeping else { return }
            // On lid closure, release screen-only suppression before the next lid update.
            // Smart still wins if a quiet-hours or critical-battery rule is active.
            guard !dark || screenGate.dark || runnable || automaticDark else { return }
            guard automaticOff(dark) else { return }
            if dark { factor=0; return }
        }
        guard runnable, mode != .off, (effectMode || closedActive || isPreview) else {
            if lidSession && lidRequested && !closed && !systemSleeping && mode != .off && mode != .automatic { stopMic(); stopMusic(); return }
            if active || micPending || micActive || music != nil { pause() }; if mode == .off { factor=0 }; return
        }
        if !active {
            guard t >= mappingTime else { return }; mappingTime = t + 5
            guard activate() else { fail("Independent brightness could not be activated."); return }
        }
        if t >= mappingTime {
            mappingTime = t + 5
            if !simulation && h?.mappingInstalled != true { guard h?.installMapping() == true else { fail("Independent mapping lost."); return } }
            if !simulation && !independent && !closed { _ = LogoHardware.rewriteDisplayBrightness() }
        }
        if !simulation && !independent {

            if t-lastActivation > 12 { fail("Independent mapping was not confirmed."); return }
            return
        }
        guard let current = readFactor() else { fail("No brightness feedback."); return }; factor = current
        if moving {
            let crossed = direction == 2 ? current >= target - 0.008 : current <= target + 0.008
            if crossed {
                guard fade(direction == 2 ? 1 : 2, 1e9) else { fail("Could not hold brightness."); return }
                moving = false; held = true
            } else if t > deadline { fail("Brightness target not reached."); return }
        }
        // Keep the manual level for lid lighting and its preview; use the
        // live screen level as the ceiling for all open-lid effects.
        let brightness = closedActive || isPreview ? self.brightness : effectiveBrightness
        if closedActive && !sleepLight {
            if micActive || micPending { stopMic() }
            if music != nil { stopMusic() }
            if t >= nextTarget {
                nextTarget = t + 0.25
                if !moving || abs(brightness-target) > 0.04 { move(brightness, over: 0.55) }
            }
            return
        }
        if closedActive || isPreview || mode == .breathe {
            if micActive || micPending { stopMic() }
            if music != nil { stopMusic() }
            let cycle = closedActive || isPreview ? 5.0 : period
            let peak = closedActive || isPreview ? min(brightness, 0.45) : brightness
            if !moving && t >= nextPhase {
                nextPhase = t + cycle/2
                move(up ? peak : max(0.025, peak*0.15), over: cycle/2 - 0.12); up.toggle()
            }
            return
        }
        switch mode {
        case .steady, .battery:
            if t >= nextTarget {
                nextTarget = t + 0.25
                let level = mode == .battery ? brightness * (battery ?? 1) : brightness
                if !moving || abs(level-target) > 0.04 { move(level, over: 0.55) }
            }
        case .mic:
            if !micActive && !simulation { startMic(); return }
            if t >= nextTarget {
                nextTarget = t + 0.20
                let sample = simulation ? (sin(t*2.5)+1)/2 : mic.level
                let level = max(0.03, brightness*sample)
                if abs(level-target) > 0.065 || (!moving && abs(level-current) > 0.065) { move(level, over: 0.19) }
            }
        case .music:
            if !simulation {
                if !musicActive {
                    startMusic()
                    // Leave a steady light while access is pending; no more capture attempts until Retry.
                    if !moving && abs(current-brightness)>0.04 { move(brightness,over:0.55) }
                    return
                }
            }
            if !simulation, let meter = music, t >= nextMusicHealth {
                nextMusicHealth = t + 0.5
                let health = meter.health()
                musicPeak = health.callbackAge < 1 ? clamp(health.peak) : 0
                switch health.state(elapsed: t-musicStartedAt) {
                case .waiting: musicStatus = "Waiting for system audio. Play a song."; musicNeedsAttention = false
                case .noCallbacks: musicStatus = "No audio callbacks. Check System Audio Recording access and click Retry audio."; musicNeedsAttention = true
                case .silent: musicStatus = "Audio device open, but no audible signal. Play music and check audio permission."; musicNeedsAttention = true
                case .receiving: musicStatus = "Receiving system audio. No audio saved."; musicNeedsAttention = false
                }
            }
            if t >= nextTarget {
                nextTarget = t + 0.14
                let beat = simulation ? pow(max(0,cos(t*2*Double.pi*1.7)),5) : (music?.level(for:musicStyle) ?? 0)
                let level = max(0.025,brightness*(0.08 + beat*intensity*0.92))
                if (!moving && abs(level-current)>0.045) || (moving && level>target+0.25 && t-lastCommand>0.20) { move(level, over: level>current ? 0.12 : 0.23) }
            }
        case .morse:
            if morseStart == nil { morseStart=t }
            let elapsed=t-(morseStart ?? t)
            if !morseRepeat && elapsed >= morseDuration { select(.steady); return }
            let mark=morseTimeline.mark(at: elapsed, unit: morseUnit, repeating: morseRepeat)
            if morseLastMark != mark || (!moving && abs(current-(mark ? brightness : 0.02)) > 0.025) {
                morseLastMark=mark
                move(mark ? brightness : 0.02, over: 0.16)
            }
        case .charging, .performance, .heartbeat, .pattern, .focus, .progress, .meeting, .notifications, .smart:
            guard t >= nextTarget, !moving else { return }
            nextTarget=t+0.24
            let phase=t.truncatingRemainder(dividingBy:3)/3
            let breath=0.15+0.85*PatternKind.breathe.sample(t/5)
            let base: Double
            switch mode {
            case .charging: base = power.plugged ? (power.charging ? breath : 1) : 0.05; featureStatus=power.charging ? "Charging" : power.plugged ? "Connected to power" : "On battery"
            case .performance: base = 0.08+0.92*cpuLevel; featureStatus="CPU: \(Int(cpuLevel*100))%"
            case .heartbeat: base=0.10+0.90*PatternKind.heartbeat.sample(t/3)
            case .pattern: base=customPatternLevel(kind:patternKind,elapsed:t,cycle:patternDuration,floor:patternMinimum,peak:patternPeak)
            case .focus: base=focusRunning ? 0.10+0.90*clamp(focusRemaining/max(1,focusLength)) : (focusFinished>t ? 0.15+0.85*PatternKind.doublePulse.sample(phase) : 0.12)
            case .progress: base=progressSignal?.value ?? 0.05; featureStatus=progressSignal.map { "Progress: \(Int($0.value*100))%" } ?? "Waiting for a progress signal"
            case .meeting: base=meetingSignal?.value == 1 ? 1 : 0.05; featureStatus=meetingSignal?.value == 1 ? "Meeting active" : "Waiting for a meeting signal"
            case .notifications:
                let previewAge=notificationPreviewStart.flatMap { notificationAge(now:t,updated:$0,duration:notificationDuration,ttl:notificationDuration) }
                let signalAge=notificationSignal.flatMap { signal in signal.value > 0 ? notificationAge(now:Date().timeIntervalSince1970,updated:signal.updated,duration:notificationDuration,ttl:signal.ttl) : nil }
                if let elapsed=previewAge ?? signalAge {
                    base=customPatternLevel(kind:notificationKind,elapsed:elapsed,cycle:notificationCycle,floor:notificationMinimum,peak:notificationPeak)
                    featureStatus=previewAge != nil ? "Previewing notification" : "Notification received"
                } else { base=0.05; featureStatus="Waiting for notification signal" }
            case .smart:
                switch smartState {
                case .low: base=battery ?? 0.15
                case .charging: base=power.charging ? breath : 1
                default: base=1
                }
            default: base=1
            }
            let level=max(0.02, mode == .smart && smartState == .normal ? (followingScreen ? min(frontAppLevel ?? brightness, brightness) : (frontAppLevel ?? brightness)) : brightness*clamp(base))
            if abs(level-current)>0.035 { move(level,over:0.24) }
        default: break
        }
    }
    func shutdown() {
        timer?.invalidate(); LGRemoveHotKey(); if automaticDark { _ = automaticOff(false) }; endClosed(); pause(); stopMic(); stopLidSession()
        if available { if mode != .off { h?.reset(awake: !closed && !screenSleeping && !systemSleeping, closed: closed) }; _ = h?.restoreMapping() }
        for token in tokens { NSWorkspace.shared.notificationCenter.removeObserver(token) }
        for token in lockTokens { DistributedNotificationCenter.default().removeObserver(token) }
    }
    func diagnostics() -> String {
        "LogoGlow 1.1.5 RC\nMode: \(mode.rawValue)\nHardware: \(available)\nMapping applied: \(independent)\nMapping stored: \(h?.mappingInstalled ?? simulation)\nFollow screen brightness: \(followScreenBrightness)\nBuilt-in brightness: \(String(describing: screenBrightness))\nEffective logo ceiling: \(effectiveBrightness)\nScreen darkness requested: \(screenGate.dark)\nTemporary automatic off: \(automaticDark)\nFactor: \(factor)\nPWM state: \(String(describing: h?.get("LEPWMState")))\nLid closed: \(closed)\nExternal awake display: \(LogoHardware.externalDisplay)\nLit with lid closed: \(litWithLidClosed)\nSleep light: \(sleepLight)\nClosed-lid active: \(closedActive)\nLid power policy: AC or battery\nAutomatic arm attempted: \(lidArmGate.attempted)\nPower source known: \(power.sourceKnown)\nTemporary session: \(lidSession) / ready: \(lidReady)\nLid status: \(lidStatus)\nLogin installed: \(loginInstalled)\nLogin status: \(loginState.rawValue)\nLogin error: \(loginError)\nMusic active: \(musicActive)\nMusic input peak: \(musicPeak)\nMusic status: \(musicStatus)\nStatus: \(status)"
    }
}

@MainActor private struct ControlPanel: View {
    @ObservedObject var model: LogoModel
    @State private var showActivity = false
    @State private var showAdvanced = false
    @State private var expandedGuide: Set<String> = []
    @State private var editor: LightMode?
    private func openEditor(_ mode: LightMode) { editor=mode; model.guideOpen=true }
    private func closeGuide() { editor=nil; model.guideOpen=false }
    private func icon(_ mode: LightMode) -> String {
        switch mode {
        case .steady: return "sun.max"
        case .off: return "power"
        case .breathe: return "waveform.path"
        case .battery: return "battery.75percent"
        case .mic: return "mic"
        case .music: return "music.note"
        case .morse: return "ellipsis.rectangle"
        case .automatic: return "gearshape"
        case .charging: return "bolt.batteryblock"
        case .performance: return "cpu"
        case .heartbeat: return "heart"
        case .pattern: return "waveform.path.ecg"
        case .focus: return "timer"
        case .progress: return "chart.bar.xaxis"
        case .meeting: return "video"
        case .notifications: return "bell"
        case .smart: return "sparkles"
        }
    }
    private func modeColor(_ mode: LightMode) -> Color {
        switch mode {
        case .battery: return .green
        case .charging: return .yellow
        case .breathe: return .cyan
        case .heartbeat: return .pink
        case .music: return .purple
        case .mic, .pattern: return .indigo
        case .morse, .performance, .progress: return .blue
        case .focus, .notifications: return .orange
        case .meeting: return .teal
        case .smart: return .mint
        default: return .gray
        }
    }
    private func tile(_ symbol: String, color: Color) -> some View {
        Image(systemName: symbol).font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white).frame(width: 28, height: 28)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 8))
            .accessibilityHidden(true)
    }
    private func sectionTitle(_ title: String) -> some View {
        Text(title.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(0.7)
            .foregroundStyle(.secondary).padding(.leading, 10).padding(.top, 3)
    }
    private func group<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0, content: content).frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.5))
    }
    private func rowDivider() -> some View { Divider().opacity(0.65).padding(.leading, 50).padding(.trailing, 11) }
    private func toggleRow(_ title: String, symbol: String, color: Color, value: Binding<Bool>, disabled: Bool = false, indicator: String? = nil, editMode: LightMode? = nil) -> some View {
        HStack(alignment: .center, spacing: 10) {
            tile(symbol, color: color)
            Text(title).font(.system(size: 13, weight: .medium)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            if let indicator {
                Button { editor=nil; model.guideOpen=true; expandedGuide.insert("Lid lighting") } label: {
                    Image(systemName: indicator).foregroundStyle(model.lidReady || model.closedActive ? Color.green : Color.orange)
                }.buttonStyle(.plain).help(model.lidStatus).accessibilityLabel(model.lidStatus)
            }
            if let editMode {
                Button { openEditor(editMode) } label: {
                    Image(systemName: editMode == .music && model.musicNeedsAttention ? "exclamationmark.circle" : "slider.horizontal.3")
                        .font(.system(size: 13, weight: .medium)).frame(width: 24,height: 26)
                        .foregroundStyle(editMode == .music && model.musicNeedsAttention ? Color.orange : Color.secondary)
                }.buttonStyle(.plain).help("Configure \(title)").accessibilityLabel("Configure \(title)")
            }
            Toggle(title, isOn: value).labelsHidden().toggleStyle(.switch).controlSize(.regular)
                .frame(width: 44, alignment: .trailing).accessibilityLabel(title).disabled(disabled)
        }.padding(.horizontal, 11).padding(.vertical, 7).frame(minHeight: 42)
    }
    private func foldHeader(_ title: String, expanded: Binding<Bool>) -> some View {
        Button { expanded.wrappedValue.toggle() } label: {
            HStack { Text(title.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(0.7)
                Spacer(); Image(systemName: expanded.wrappedValue ? "chevron.up" : "chevron.down").font(.system(size: 10, weight: .semibold))
            }.foregroundStyle(.secondary).padding(.horizontal, 10).padding(.vertical, 5).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
    private var lidIndicator: String { model.lidReady || model.closedActive ? "checkmark.circle.fill" : "info.circle" }
    private var lidControls: some View {
        group {
            toggleRow("Lit with Lid Closed", symbol: "laptopcomputer", color: .gray,
                value: $model.litWithLidClosed, disabled: !model.effectsAvailable, indicator: model.litWithLidClosed ? lidIndicator : nil)
            rowDivider()
            toggleRow("Sleep Light", symbol: "moon.zzz", color: .indigo,
                value: $model.sleepLight, disabled: !model.effectsAvailable, indicator: model.sleepLight ? lidIndicator : nil)
        }
    }
    private func modeRow(_ mode: LightMode) -> some View {
        toggleRow(mode.rawValue, symbol: icon(mode), color: modeColor(mode), value: Binding(
            get: { model.mode == mode }, set: { model.setModeToggle(mode, enabled: $0) }),
            disabled: !model.available || model.mode == .off || (!model.effectsAvailable && mode != .automatic),
            editMode: [.pattern,.notifications,.music].contains(mode) ? mode : nil)
            .help(mode.detail)
    }
    private func modeGroup(_ modes: [LightMode]) -> some View {
        group {
            ForEach(modes) { mode in
                if mode != modes.first { rowDivider() }
                modeRow(mode)
            }
        }
    }
    private func guideDisclosure<Content: View>(_ name: String, symbol: String, color: Color, @ViewBuilder content: @escaping () -> Content) -> some View {
        DisclosureGroup(isExpanded: Binding(get: { expandedGuide.contains(name) }, set: { if $0 { expandedGuide.insert(name) } else { expandedGuide.remove(name) } })) {
            VStack(alignment: .leading, spacing: 9, content: content)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 9).padding(.leading, 4)
        } label: {
            HStack(spacing: 10) {
                tile(symbol, color: color)
                Text(name).font(.system(size: 13, weight: .medium))
            }
        }.padding(11)
    }
    private func guideText(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
    }
    private func guideMode(_ mode: LightMode) -> some View {
        guideDisclosure(mode.rawValue, symbol: icon(mode), color: modeColor(mode)) {
            guideText(mode.detail)
            modeOptions(mode)
        }
    }
    private var modeGuide: some View {
        VStack(alignment: .leading, spacing: 8) {
            guideText("Tap a mode to learn what it does and adjust its options. In the main menu, turn an effect on to select it; turn it off to return to Steady.")
                .padding(.horizontal, 8)
            sectionTitle("Essentials")
            group {
                guideMode(.steady); rowDivider(); guideMode(.off); rowDivider()
                guideMode(.battery); rowDivider(); guideMode(.charging); rowDivider()
                guideDisclosure("Follow Screen Brightness", symbol: "sun.min", color: .gray) {
                    guideText("Enable this switch to make the logo follow the built-in screen brightness keys, Control Center and automatic brightness changes. The screen level becomes the brightness target in Steady and the ceiling for effects. At minimum brightness the logo turns off; brighten the screen to resume. Disable the switch to restore your saved manual slider. Manual Off, Smart safety rules and Automatic mode retain priority. Closed-lid lighting uses the saved manual brightness. This reads the screen level without changing it.")
                    Toggle("Follow Screen Brightness", isOn: $model.followScreenBrightness)
                    if let value = model.screenBrightness { Text("Screen brightness: \(Int(value*100))%").font(.caption).foregroundStyle(.secondary) }
                    else if model.followScreenBrightness { guideText("Waiting for a built-in brightness reading. Using the saved manual level until one is available.") }
                }
            }
            sectionTitle("Lid lighting")
            group {
                guideDisclosure("Lid lighting", symbol: "laptopcomputer", color: .gray) {
                    guideText("Lit with Lid Closed: keeps your selected brightness when the lid is shut. Sleep Light: gentle five-second breathing; takes priority if both switches are on. Enable either switch while the lid is open. The helper prepares automatically on AC or battery. A green check in the main menu indicates the helper is ready; click the status icon for details. External-display operation may not need the helper.")
                    Label(model.simulation ? "Simulation only" : model.lidStatus, systemImage: model.lidReady || model.closedActive ? "checkmark.circle" : "info.circle")
                        .font(.system(size: 12)).fixedSize(horizontal:false,vertical:true)
                    guideText("This is not true sleep. Standalone lighting keeps the Mac awake for up to 30 minutes from preparation, stops below 20% battery or at serious thermal pressure, and restores sleep on exit. Use on a ventilated desk only. Disable before transport; lock the Mac manually.")
                    Button("Preview Sleep Light for 10 seconds") { model.showSleepPreview() }.disabled(!model.effectsAvailable || model.mode == .off)
                }
            }
            sectionTitle("Effects")
            group {
                ForEach([LightMode.breathe,.heartbeat,.music,.mic,.morse,.pattern]) { mode in
                    if mode != .breathe { rowDivider() }; guideMode(mode)
                }
            }
            sectionTitle("Activity")
            group {
                ForEach([LightMode.performance,.focus,.progress,.meeting,.notifications]) { mode in
                    if mode != .performance { rowDivider() }; guideMode(mode)
                }
                rowDivider()
                guideDisclosure("Local integrations", symbol: "terminal", color: .gray) {
                    guideText("Progress, Meeting and Notifications only receive signals from your own scripts or Shortcuts; they do not read other apps. Enable this permission only if needed. See README for exact commands.")
                    Toggle("Allow local scripts and Shortcuts", isOn: $model.scriptControl).disabled(model.simulation)
                }
            }
            sectionTitle("Advanced")
            group { guideMode(.smart); rowDivider(); guideMode(.automatic) }
            Button("Copy diagnostics") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(model.diagnostics(), forType: .string) }
                .padding(.leading, 8)
            Button("Back to controls") { closeGuide() }.padding(.leading, 8)
        }
    }
    @ViewBuilder private func modeOptions(_ mode: LightMode) -> some View {
        switch mode {
        case .steady:
            guideText("Use the main brightness slider. The master switch restores your last mode when turned back on.")
            Toggle("Option-Command-L shortcut", isOn: Binding(get: { model.hotkeyEnabled }, set: { model.setHotkey($0) })).disabled(model.simulation)
        case .breathe:
            HStack { Text("Cycle duration"); Spacer(); Text(String(format:"%.1f s",model.period)).monospacedDigit() }
            Slider(value:$model.period,in:3...10,step:0.5).accessibilityLabel("Breathing cycle")
        case .battery:
            if let battery=model.battery { Text("Battery: \(Int(battery*100))%") }
        case .music:
            guideText("Music uses an audio-only Core Audio tap. Allow System Audio Recording when macOS asks; screen recording is not needed. Play a song to check the input meter.")
            if model.mode == .music {
                Label(model.simulation ? "Simulation — no audio capture" : model.musicStatus, systemImage: model.musicNeedsAttention ? "exclamationmark.circle" : "info.circle")
                    .font(.system(size:12)).fixedSize(horizontal:false,vertical:true)
                if !model.simulation {
                    ProgressView(value: model.musicPeak).accessibilityLabel("System audio input level")
                    Button("Open Privacy Settings") { model.openMusicPrivacy() }
                    Button("Retry audio") { model.retryMusic() }
                }
            } else { Button("Enable Music") { model.select(.music) }.disabled(!model.effectsAvailable) }
            Picker("Response",selection:$model.musicStyle) { ForEach(MusicStyle.allCases) { Text($0.rawValue).tag($0) } }
            HStack { Text("Intensity"); Spacer(); Text("\(Int(model.intensity*100))%") }
            Slider(value:$model.intensity,in:0.1...1,step:0.05).accessibilityLabel("Music intensity")
        case .mic:
            guideText("Enable Mic and grant microphone permission when requested. Switch modes to stop capture.")
        case .morse:
            morseOptions
        case .pattern:
            patternOptions
        case .focus:
            guideText("Choose a duration and start the timer here. The logo dims during the session and pulses briefly when time is up.")
            if model.focusRunning {
                Text(String(format:"%02d:%02d",Int(model.focusRemaining)/60,Int(model.focusRemaining)%60)).font(.title.monospacedDigit())
                Button("Stop timer") { model.stopFocus() }
            } else {
                Stepper("\(Int(model.focusMinutes)) minute session",value:$model.focusMinutes,in:1...120,step:1)
                Button("Start focus") { if model.mode != .focus { model.select(.focus) }; if model.mode == .focus { model.startFocus() } }.disabled(!model.effectsAvailable || model.mode == .off)
            }
        case .notifications:
            notificationOptions
        case .progress, .meeting:
            guideText("Enable Local integrations in this guide, select this mode, then send a signal using logoglowctl.py. See README for examples. Without a signal the light stays dim.")
        case .smart:
            guideText("Priority: critical battery, quiet hours, low battery, charging, foreground-app brightness, then Steady.")
            Toggle("Quiet hours (11 PM–7 AM)",isOn:$model.quietHours)
            Toggle("Charging effects",isOn:$model.autoCharging)
            TextField("App bundle ID",text:$model.appBundleID)
            HStack { Slider(value:$model.appBrightness,in:0.05...1,step:0.05); Button("Add rule") { model.saveAppRule() } }
            ForEach(model.appRules.keys.sorted(),id:\.self) { id in
                HStack { Text(id).lineLimit(1); Spacer(); Text("\(Int((model.appRules[id] ?? 0)*100))%"); Button { model.removeAppRule(id) } label: { Image(systemName:"trash") }.help("Remove app rule") }
            }
        default: EmptyView()
        }
    }
    // Compact inline player, shared by the main menu and the Mode Guide.
    private var morsePlaying: Bool { model.mode == .morse }
    private var morsePlayer: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                TextField("SOS", text: $model.morseDraft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14, weight: .medium))
                    .padding(.horizontal, 10)
                    .frame(maxWidth: .infinity, minHeight: 32, maxHeight: 32, alignment: .leading)
                    .background(Color.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
                    .accessibilityLabel("Morse code message")
                    .onSubmit { if model.effectsAvailable { model.replayMorse() } }
                Button {
                    if morsePlaying { model.select(.steady) } else { model.replayMorse() }
                } label: {
                    Image(systemName: morsePlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .background(morsePlaying ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.10), in: Circle())
                        .foregroundStyle(morsePlaying ? Color.accentColor : Color.primary)
                        .contentShape(Circle())
                }.buttonStyle(.plain)
                    .disabled(!model.effectsAvailable)
                    .help(morsePlaying ? "Stop Morse code" : "Play Morse code")
                    .accessibilityLabel(morsePlaying ? "Stop Morse code" : "Play Morse code")
                Button { model.morseRepeat.toggle() } label: {
                    Image(systemName: "repeat")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .background(model.morseRepeat ? Color.accentColor : Color.primary.opacity(0.10), in: Circle())
                        .foregroundStyle(model.morseRepeat ? Color.white : Color.primary)
                        .contentShape(Circle())
                }.buttonStyle(.plain)
                    .help(model.morseRepeat ? "Repeat on; click to play once" : "Repeat off; click to loop")
                    .accessibilityLabel("Repeat Morse code")
                    .accessibilityValue(model.morseRepeat ? "On" : "Off")
            }
            if !model.morseError.isEmpty {
                Text(model.morseError).font(.caption).foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.padding(9).frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.5))
    }
    private var morseOptions: some View {
        VStack(alignment:.leading,spacing:8) {
            guideText("Enter up to 80 letters, numbers, spaces or common punctuation. Dots last one unit and dashes three. Gaps dim the LED almost completely; actual fade timing depends on hardware. Use a comfortable brightness and avoid flashing around sensitive people.")
            morsePlayer
            Text(model.morseCode).font(.system(.body,design:.monospaced)).textSelection(.enabled)
                .fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading).padding(8)
                .background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:8))
            HStack { Text("Dot length"); Spacer(); Text(String(format:"%.2f s",model.morseUnit)).monospacedDigit() }
            Slider(value:$model.morseUnit,in:0.60...1.50,step:0.05).accessibilityLabel("Morse dot duration")
            guideText("Play uses the text currently in the field. With Repeat off, the logo returns to Steady after one transmission.")
        }
    }
    private func patternGraph(kind: PatternKind, floor: Double, peak: Double) -> some View {
        GeometryReader { geometry in
            Path { path in
                for i in 0...120 {
                    let f=Double(i)/120
                    let y=customPatternLevel(kind:kind,elapsed:f*3,cycle:3,floor:floor,peak:peak)
                    let pt=CGPoint(x:geometry.size.width*CGFloat(f),y:geometry.size.height*CGFloat(1-y))
                    if i == 0 { path.move(to:pt) } else { path.addLine(to:pt) }
                }
            }.stroke(Color.accentColor,lineWidth:2)
        }.frame(height:68).padding(8).background(Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:8)).accessibilityLabel("Lighting pattern preview")
    }
    private func levelSlider(_ title:String, value:Binding<Double>, range:ClosedRange<Double>, step:Double, suffix:String) -> some View {
        VStack(alignment:.leading,spacing:3) {
            HStack { Text(title); Spacer(); Text(suffix).monospacedDigit().foregroundStyle(.secondary) }
            Slider(value:value,in:range,step:step).accessibilityLabel(title)
        }
    }
    private var notificationOptions: some View {
        VStack(alignment:.leading,spacing:9) {
            guideText("Choose how a local notification signal lights the logo. Preview works without script permission. This does not monitor Notification Center.")
            Picker("Light style",selection:$model.notificationKind) { ForEach(PatternKind.allCases) { Text($0.rawValue).tag($0) } }
            patternGraph(kind:model.notificationKind,floor:model.notificationMinimum,peak:model.notificationPeak)
            levelSlider("Cycle",value:$model.notificationCycle,range:2...15,step:0.5,suffix:String(format:"%.1f s",model.notificationCycle))
            levelSlider("Minimum of peak",value:$model.notificationMinimum,range:0.02...1,step:0.01,suffix:"\(Int(model.notificationMinimum*100))%")
            levelSlider("Peak of main brightness",value:$model.notificationPeak,range:0.05...1,step:0.05,suffix:"\(Int(model.notificationPeak*100))%")
            levelSlider("Alert duration",value:$model.notificationDuration,range:2...20,step:1,suffix:"\(Int(model.notificationDuration)) s")
            HStack {
                Button { model.previewNotification() } label: { Label("Test light",systemImage:"play.fill") }.buttonStyle(.borderedProminent).disabled(!model.effectsAvailable)
                Button("Stop test") { model.stopNotificationPreview() }.disabled(model.mode != .notifications)
            }
            Toggle("Allow local scripts and Shortcuts",isOn:$model.scriptControl).disabled(model.simulation)
            guideText("For real alerts, turn on Notifications and send a local notification signal. See README for the command.")
        }
    }
    private var patternOptions: some View {
        VStack(alignment:.leading,spacing:8) {
            Picker("Pattern",selection:$model.patternKind) { ForEach(PatternKind.allCases.filter { $0 != .steady }) { Text($0.rawValue).tag($0) } }
            patternGraph(kind:model.patternKind,floor:model.patternMinimum,peak:model.patternPeak)
            levelSlider("Cycle duration",value:$model.patternDuration,range:2...15,step:0.5,suffix:String(format:"%.1f s",model.patternDuration))
            levelSlider("Minimum of peak",value:$model.patternMinimum,range:0.02...1,step:0.01,suffix:"\(Int(model.patternMinimum*100))%")
            levelSlider("Peak of main brightness",value:$model.patternPeak,range:0.05...1,step:0.05,suffix:"\(Int(model.patternPeak*100))%")
            Button { model.select(.pattern) } label: { Label("Play pattern",systemImage:"play.fill") }.buttonStyle(.borderedProminent).disabled(!model.effectsAvailable)
            Divider()
            Text("Presets").font(.subheadline.weight(.medium))
            guideText("Save this custom pattern and brightness, then apply it later.")
            HStack { TextField("Preset name",text:$model.presetName); Button("Save") { model.addPreset() } }
            ForEach(model.presets) { preset in HStack { Text(preset.name).lineLimit(1); Spacer(); Button("Apply") { model.usePreset(preset); closeGuide() }; Button { model.deletePreset(preset) } label: { Image(systemName:"trash") }.help("Delete preset") } }
            HStack { Button("Import JSON") { model.importPresets() }; Button("Export JSON") { model.exportPresets() } }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 10) {
                tile("lightbulb.fill", color: .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.guideOpen ? (editor?.rawValue ?? "Mode Guide") : "LogoGlow").font(.system(size: 16, weight: .semibold))
                }.frame(maxWidth: .infinity, alignment: .leading)
                if !model.guideOpen {
                    Toggle("Logo power", isOn: Binding(get: { model.mode != .off && model.available }, set: { enabled in
                        if enabled != (model.mode != .off) { model.toggleLight() }
                    })).labelsHidden().toggleStyle(.switch).frame(width: 44, alignment: .trailing).disabled(!model.available)
                }
                Button { if model.guideOpen { closeGuide() } else { editor=nil; expandedGuide.insert(model.mode.rawValue); model.guideOpen=true } } label: {
                    Image(systemName: model.guideOpen ? "chevron.left" : "questionmark.circle")
                        .font(.system(size: 15, weight: .medium)).frame(width: 28, height: 28)
                        .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
                }.buttonStyle(.plain).help(model.guideOpen ? "Back to controls" : "Mode guide and options")
            }.padding(.horizontal, 3)
            if !model.guideOpen {
                ZStack {
                    RoundedRectangle(cornerRadius: 13).fill(LinearGradient(colors: [Color(white: 0.23), Color(white: 0.105)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    RoundedRectangle(cornerRadius: 13).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
                    Image(systemName: "apple.logo").font(.system(size: 36, weight: .regular))
                        .foregroundStyle(Color.white.opacity(0.10 + 0.90 * model.factor))
                        .shadow(color: .white.opacity(model.factor * 0.60), radius: 10)
                }.frame(maxWidth: .infinity).frame(height: 108)
                    .accessibilityLabel("Live Apple logo preview")
            }
            if model.simulation || !model.available {
                Text(model.simulation ? "Simulation — no hardware writes" : model.status)
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            ScrollView(showsIndicators: false) { VStack(alignment: .leading, spacing: 8) {
            if model.guideOpen {
                if let editor {
                    VStack(alignment:.leading,spacing:10) {
                        guideText(editor.detail)
                        HStack {
                            Spacer()
                            Image(systemName:"apple.logo").font(.system(size:34))
                                .foregroundStyle(Color.white.opacity(0.10+0.90*model.factor))
                                .shadow(color:.white.opacity(model.factor*0.6),radius:9)
                            Spacer()
                        }.frame(height:64).background(Color(white:0.14),in:RoundedRectangle(cornerRadius:10))
                        .accessibilityLabel("Live logo preview")
                        modeOptions(editor)
                        Button("All modes and help") { self.editor=nil; expandedGuide.insert(editor.rawValue) }
                    }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                        .background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:12))
                } else { modeGuide }
            } else {
                group {
                    HStack(spacing: 9) {
                        Image(systemName: "sun.min").foregroundStyle(.secondary)
                        Slider(value: Binding(get: { model.effectiveBrightness }, set: { model.brightness = $0 }), in: (model.followingScreen ? 0.0 : 0.05)...1.0, step: 0.01)
                            .accessibilityLabel(model.followingScreen ? "Screen-linked logo brightness" : "Logo brightness")
                            .disabled(!model.effectsAvailable || model.mode == .off || model.mode == .automatic || model.followingScreen)
                        Image(systemName: "sun.max").font(.system(size: 18)).foregroundStyle(.secondary)
                    }.padding(.horizontal, 12).padding(.vertical, 12)
                    rowDivider()
                    toggleRow("Follow Screen Brightness", symbol: "sun.min", color: .gray,
                        value: $model.followScreenBrightness, disabled: !model.effectsAvailable)
                        .help("Follow the built-in screen brightness. Turn off to restore independent logo brightness.")
                    rowDivider()
                    modeRow(.battery)
                    rowDivider()
                    modeRow(.charging)
                }
                sectionTitle("Lid lighting")
                lidControls
                sectionTitle("Effects")
                modeGroup([.breathe, .heartbeat, .music, .mic, .pattern])
                sectionTitle("Morse Code")
                morsePlayer
                foldHeader("Activity", expanded: $showActivity)
                if showActivity || [.performance,.focus,.progress,.meeting,.notifications].contains(model.mode) {
                    modeGroup([.performance, .focus, .progress, .meeting, .notifications])
                }
                foldHeader("Advanced", expanded: $showAdvanced)
                if showAdvanced || [.smart,.automatic].contains(model.mode) { modeGroup([.smart, .automatic]) }



            }
            if model.guideOpen && !model.featureStatus.isEmpty { Text(model.featureStatus).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true) }
            if model.guideOpen || !model.available || model.status.contains("rejected") || model.status.contains("could not") || model.status.contains("Automatic mode selected") || model.status.contains("unavailable") || model.status.contains("denied") || model.status.contains("not confirmed") { Text(model.status).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            }.toggleStyle(.switch).padding(.bottom, 4) }
            Divider().opacity(0.7)
            if !model.guideOpen {
                toggleRow("Launch at Login", symbol: "arrow.clockwise", color: .gray,
                    value: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }), disabled: model.simulation || !model.loginInstalled)
                if !model.loginNotice.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(model.loginNotice).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        if model.loginInstalled {
                            Button("Open Login Items") { model.openLoginSettings() }.font(.caption)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12)
                }
                Divider().opacity(0.7)
            }
            HStack {
                Button { NSApp.terminate(nil) } label: { Label("Quit LogoGlow", systemImage: "power").font(.system(size: 12, weight: .medium)) }.buttonStyle(.plain).keyboardShortcut("q", modifiers: .command)
                Spacer()
                Text("v1.1.5").font(.caption2).foregroundStyle(.secondary)
            }.padding(.horizontal, 5)
        }.padding(14).frame(width: 350, height: min(700, max(420, (NSScreen.main?.visibleFrame.height ?? 760) - 50))).onAppear { model.start(); model.refreshLoginStatus() }
            .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in model.refreshLoginStatus() }

    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) { LogoModel.shared.start() }
    func applicationDidBecomeActive(_ notification: Notification) { LogoModel.shared.refreshLoginStatus() }
    func applicationWillTerminate(_ notification: Notification) { LogoModel.shared.shutdown() }
}
@main @MainActor struct LogoGlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    var body: some Scene {
        let filledSymbol = NSImage(systemSymbolName: "lightbulb.led.fill", accessibilityDescription: nil) != nil
            ? "lightbulb.led.fill" : "lightbulb.fill"
        MenuBarExtra("LogoGlow", systemImage: filledSymbol) { ControlPanel(model: LogoModel.shared) }.menuBarExtraStyle(.window)
    }
}
