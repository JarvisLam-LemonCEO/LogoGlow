import AppKit
import SwiftUI
import ObjectiveC
import Darwin
import CoreGraphics
import IOKit.ps
import AVFoundation
import ServiceManagement
import Combine
#if LOGOGLOW_APPINTENTS
import AppIntents
#endif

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
    case steady = "Steady", off = "Off", breathe = "Breathe", battery = "Battery", mic = "Mic", music = "Music", morse = "Morse Code", nativeFallback = "Native recovery", charging = "Charging", performance = "Performance", heartbeat = "Heartbeat", pattern = "Pattern", focus = "Focus", progress = "Progress", meeting = "Meeting", notifications = "Notifications", countdown = "Countdown"
    var id: String { rawValue }
    var detail: String {
        switch self {
        case .steady: return "Fixed logo brightness, or follows the screen when enabled."
        case .off: return "Dark, even after you quit."
        case .breathe: return "Customizable inhale, hold and exhale durations."
        case .battery: return "Brightness follows remaining battery charge."
        case .mic: return "Reacts to room sound. Nothing is recorded or sent."
        case .music: return "Adaptive beat, build-up and drop lighting from system audio."
        case .morse: return "Flashes your message as Morse code using short dots and long dashes. Type a message and press Play in the main menu. Adjust timing using the settings button beside Morse Code."
        case .nativeFallback: return "Native lighting recovery. Select an effect or restart LogoGlow to retry."
        case .charging: return "Separate patterns for charging and fully charged."
        case .performance: return "Follows total CPU utilization."
        case .heartbeat: return "Customizable heart rate, pulse intensity and rhythm."
        case .pattern: return "Your own repeatable lighting pattern."
        case .focus: return "Start a focus timer; the logo dims as time passes."
        case .progress: return "Shows progress supplied by an opted-in local script."
        case .meeting: return "Glows when a local integration signals an active meeting."
        case .countdown: return "Dims during a countdown and plays a chosen completion effect."
        case .notifications: return "Soft pulses for notifications supplied by local integrations."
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

@MainActor private final class LogoPreviewState: ObservableObject {
    @Published var level = 0.0
}
@MainActor private struct LiveLogoPreview: View {
    @ObservedObject var state: LogoPreviewState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let enabled: Bool
    let label: String
    var height: CGFloat = 108
    var body: some View {
        let level = enabled ? clamp(state.level) : 0
        ZStack {
            RoundedRectangle(cornerRadius: 13).fill(LinearGradient(colors: [Color(white: 0.23), Color(white: 0.105)], startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 13).strokeBorder(Color.white.opacity(0.10), lineWidth: 0.7)
            Image(systemName: "apple.logo").font(.system(size: 36, weight: .regular))
                .foregroundStyle(Color.white.opacity(0.10 + 0.90 * level))
                .shadow(color: .white.opacity(level * 0.60), radius: 10)
                .animation(reduceMotion ? nil : .linear(duration: 0.12), value: level)
        }.frame(maxWidth: .infinity).frame(height: height).accessibilityLabel(label)
    }
}
@MainActor private final class LogoModel: ObservableObject {
    static let shared = LogoModel()
    @Published private(set) var available = false
    @Published private(set) var effectsAvailable = false
    @Published private(set) var mode: LightMode = .nativeFallback
    let previewState = LogoPreviewState()
    private(set) var factor = 0.0 { didSet { if factor != oldValue { previewState.level = factor } } }
    // Avoid invalidating the whole SwiftUI panel at 25 Hz when the LED is steady.
    private var lastPreviewPublish = 0.0
    private func publishFactor(_ value: Double) {
        let t=ProcessInfo.processInfo.systemUptime
        if (value == 0 || value == 1) && factor != value { factor=value; lastPreviewPublish=t }
        else if t-lastPreviewPublish>=0.125 && abs(value-factor)>=0.003 { factor=value; lastPreviewPublish=t }
    }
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
        guard mode != .off && mode != .nativeFallback && !automaticDark else {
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
        guard lidRequested, mode != .off, !systemSleeping, t < leaseDeadline,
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
    var mainMenu: MainMenuLayout { (pro.mainMenu ?? MainMenuLayout()).normalized }
    var compactMenu: MainMenuLayout { (pro.compactMenu ?? .compactDefault).limited(to: MainMenuLayout.compactLimit) }
    func menuLayout(for density: MainMenuDensity) -> MainMenuLayout { density == .compact ? compactMenu : mainMenu }
    private func saveMenu(_ layout: MainMenuLayout, for density: MainMenuDensity) {
        if density == .compact { pro.compactMenu = layout.limited(to: MainMenuLayout.compactLimit) }
        else { pro.mainMenu = layout.normalized }
    }
    func moveMenuItem(_ name: String, by delta: Int, in density: MainMenuDensity) {
        var layout=menuLayout(for:density); layout.move(name,by:delta); saveMenu(layout,for:density)
    }
    func commitMenuDrag(_ drag: MenuDragSession, in density: MainMenuDensity) {
        if let layout=drag.committed(to:menuLayout(for:density)) { saveMenu(layout,for:density) }
    }
    var menuDensity: MainMenuDensity { pro.menuDensity ?? .full }
    func setMenuDensity(_ density: MainMenuDensity) { pro.menuDensity=density }
    func setMenuVisible(_ name: String, _ visible: Bool, in density: MainMenuDensity) {
        var layout=menuLayout(for:density)
        if density == .compact { guard layout.setCompactVisible(name,visible) else { return } }
        else { layout.setVisible(name,visible) }
        saveMenu(layout,for:density)
    }
    func resetMainMenu(_ density: MainMenuDensity) { saveMenu(density == .compact ? .compactDefault : MainMenuLayout(),for:density) }
    var livePreviewEnabled: Bool { pro.livePreview ?? true }
    func setLivePreview(_ value: Bool) { pro.livePreview=value }
    @Published var pro = ProPreferences() { didSet { if let data=try? JSONEncoder().encode(pro) { prefs.set(data,forKey:"proPreferences") }; nextTarget=0 } }
    @Published private(set) var musicBands = MusicFeatures()
    @Published var musicPresetName = ""
    private var musicDelay = MusicDelayBuffer()
    @Published private(set) var countdownRemaining = 0.0
    @Published private(set) var countdownRunning = false
    @Published private(set) var countdownCompleted = false
    private var countdownEnd = 0.0, countdownLength = 0.0, countdownFinished = 0.0
    private var welcomeStart: Double?
    private var welcomeEvent = WelcomeEvent.startup
    private var pendingWelcome: (event: WelcomeEvent, expires: Double)?
    @Published private(set) var countdownPaused = false
    @Published var timerPresetName = ""
    @Published private(set) var focusStage = FocusStage.work
    @Published private(set) var completedWork = 0
    @Published private var focusNextAt = 0.0
    var focusTransitionPending: Bool { focusNextAt > 0 }
    private var micSmoothed = 0.0
    private var breathEpoch: Double?
    @Published private(set) var pauseUntil: Double? = nil
    @Published var tutorialOpen = false
    private var nightHour = 0
    var nightActive: Bool { pro.night && isNightHour(nightHour,start:pro.nightStart,end:pro.nightEnd) }
    var paused: Bool { pauseUntil.map { $0 > now } ?? false }
    func pauseLighting(minutes: Double) { guard mode != .off, effectsAvailable else { return }; pauseUntil=now+clamp(minutes,1,120)*60; stopMic(); stopMusic(); stopLidSession("Lighting paused."); nextTarget=0 }
    func resumeLighting() { pauseUntil=nil; lidArmGate.reset(); nextTarget=0 }
    func startCountdown() { guard pro.countdownDuration.totalSeconds > 0 else { return }; if mode != .countdown { select(.countdown) }; guard mode == .countdown else { return }; countdownLength=Double(pro.countdownDuration.totalSeconds); countdownEnd=now+countdownLength; countdownRemaining=countdownLength; countdownRunning=true; countdownPaused=false; countdownCompleted=false; countdownFinished=0 }
    func clearCountdownCompletion() { if countdownCompleted { countdownCompleted=false; countdownFinished=0; nextTarget=0 } }
    func stopCountdown() { countdownRunning=false; countdownPaused=false; countdownCompleted=false; countdownRemaining=0; countdownFinished=0 }
    func pauseCountdown() { guard countdownRunning else { return }; countdownRemaining=max(0,countdownEnd-now); if countdownRemaining>0 { countdownRunning=false; countdownPaused=true } }
    func resumeCountdown() { guard countdownPaused, mode == .countdown else { return }; countdownEnd=now+countdownRemaining; countdownPaused=false; countdownRunning=true }
    func saveTimerPreset() { let name=timerPresetName.trimmingCharacters(in:.whitespacesAndNewlines); let item=TimerPreset(name:name,seconds:pro.countdownDuration.totalSeconds,kind:pro.countdownKind); guard item.valid,pro.upgrades.countdownPresets.count<50 else { return }; pro.upgrades.countdownPresets.append(item); timerPresetName="" }
    func applyTimerPreset(_ item: TimerPreset) { guard item.valid,!countdownRunning,!countdownPaused else { return }; pro.countdownMinutes=Double(item.seconds)/60; pro.countdownKind=item.kind; clearCountdownCompletion() }
    func triggerWelcome(_ event: WelcomeEvent = .startup) {
        guard pro.welcome, effectMode else { pendingWelcome=nil; return }
        guard !closed, !locked, !screenSleeping, !systemSleeping, !paused, !screenGate.dark else { pendingWelcome=(event,now+10); return }
        pendingWelcome=nil; welcomeEvent=event; welcomeStart=now; nextTarget=0
    }
    func finishTutorial() { tutorialOpen=false; prefs.set(true,forKey:"tutorialSeen210") }
    func saveMusicPreset() { let item=MusicPreset(name:musicPresetName.trimmingCharacters(in:.whitespacesAndNewlines),tuning:pro.tuning,style:musicStyle.rawValue,intensity:intensity); guard item.valid,pro.musicPresets.count<50 else { featureStatus="Enter a valid preset name."; return }; pro.musicPresets.append(item); musicPresetName="" }
    func useMusicPreset(_ item: MusicPreset) { guard item.valid else { return }; pro.tuning=item.tuning; musicStyle=MusicStyle(rawValue:item.style) ?? .adaptive; intensity=item.intensity }
    func addProfile() { let name=presetName.trimmingCharacters(in:.whitespacesAndNewlines); let item=LightingPreset(name:name,mode:mode == .nativeFallback ? "Steady" : mode.rawValue,brightness:brightness,pattern:patternKind,duration:patternDuration,minimum:patternMinimum,period:period,intensity:intensity,patternPeak:patternPeak,morseMessage:morseMessage,morseUnit:morseUnit,morseRepeat:morseRepeat,musicTuning:pro.tuning,musicStyle:musicStyle.rawValue,followScreen:followScreenBrightness,breathTiming:BreathTiming(inhale:pro.upgrades.inhale,hold:pro.upgrades.hold,exhale:pro.upgrades.exhale)); guard item.valid,presets.count<50 else { featureStatus="Enter a valid profile name."; return }; presets.append(item); savePresets(); presetName="" }
    func exportPreferences() {
        var nums:[String:Double]=[:], words:[String:String]=[:], flags:[String:Bool]=[:]
        for key in PreferenceArchive.numericRanges.keys { if let value=prefs.object(forKey:key) as? Double { nums[key]=value } }
        for key in PreferenceArchive.stringKeys { if let value=prefs.string(forKey:key) { words[key]=migrateLightingMode(value) } }
        for key in PreferenceArchive.switchKeys where key != "autoCheckUpdates" { flags[key]=key == "launchAtLogin" ? loginEnabled : prefs.bool(forKey:key) }
        let archive=PreferenceArchive(numbers:nums,strings:words,switches:flags,pro:pro,presets:presets)
        guard archive.valid else { featureStatus="Current preferences could not be exported."; return }
        let dialog=NSSavePanel(); dialog.nameFieldStringValue="LogoGlow-preferences.json"
        NSApp.activate(ignoringOtherApps:true)
        guard dialog.runModal() == .OK,let url=dialog.url else { return }
        do { let encoder=JSONEncoder(); encoder.outputFormatting=[.prettyPrinted,.sortedKeys]; try encoder.encode(archive).write(to:url,options:.atomic); featureStatus="Preferences exported." } catch { featureStatus=error.localizedDescription }
    }
    func importPreferences() {
        let dialog=NSOpenPanel(); dialog.allowsMultipleSelection=false; dialog.canChooseDirectories=false
        NSApp.activate(ignoringOtherApps:true)
        guard dialog.runModal() == .OK,let url=dialog.url else { return }
        do { let attrs=try FileManager.default.attributesOfItem(atPath:url.path); guard ((attrs[.size] as? NSNumber)?.intValue ?? 2_000_000)<=1_000_000 else { featureStatus="Preference file is too large."; return }
            let archive=try JSONDecoder().decode(PreferenceArchive.self,from:Data(contentsOf:url)); guard archive.valid else { featureStatus="Invalid preference file."; return }
            let alert=NSAlert(); alert.messageText=tr("Replace LogoGlow preferences?"); alert.informativeText=tr("Existing settings and presets will be replaced. Lid keep-awake, local control and login registration must be reviewed separately. LogoGlow will quit; reopen it to apply."); alert.addButton(withTitle:tr("Import and Quit")); alert.addButton(withTitle:tr("Cancel")); guard alert.runModal() == .alertFirstButtonReturn else { return }
            shutdown(); clearSavedPreferences()
            for (key,value) in archive.numbers { prefs.set(value,forKey:key) }; for (key,value) in archive.strings { prefs.set(value,forKey:key) }
            for (key,value) in archive.switches where !["launchAtLogin","litWithLidClosed","sleepLight","scriptControl","autoCheckUpdates"].contains(key) { prefs.set(value,forKey:key) }
            prefs.set(try JSONEncoder().encode(archive.pro),forKey:"proPreferences"); prefs.set(try JSONEncoder().encode(archive.presets),forKey:"presets")
            NSApp.terminate(nil)
        } catch { featureStatus=error.localizedDescription }
    }
    private func clearSavedPreferences() {
        for key in PreferenceArchive.numericRanges.keys { prefs.removeObject(forKey:key) }; for key in PreferenceArchive.stringKeys { prefs.removeObject(forKey:key) }; for key in PreferenceArchive.switchKeys where key != "launchAtLogin" { prefs.removeObject(forKey:key) }
        for key in ["proPreferences","presets","tutorialSeen210","musicCapturePreviouslyStarted"] { prefs.removeObject(forKey:key) }
        prefs.set(true,forKey:"automaticLidConsentV104")
    }
    func resetPreferences() {
        let alert=NSAlert(); alert.messageText=tr("Reset LogoGlow preferences?"); alert.informativeText=tr("This removes saved profiles and custom settings. Login registration and macOS permissions are unchanged. Reopen the app after it quits."); alert.addButton(withTitle:tr("Reset and Quit")); alert.addButton(withTitle:tr("Cancel")); NSApp.activate(ignoringOtherApps:true); guard alert.runModal() == .alertFirstButtonReturn else { return }
        shutdown(); clearSavedPreferences(); NSApp.terminate(nil)
    }
    func handleShortcutURL(_ url:URL) {
        guard scriptControl, !simulation, url.scheme == "logoglow", let host=url.host, let parts=URLComponents(url:url,resolvingAgainstBaseURL:false), parts.user==nil,parts.password==nil,parts.port==nil else { return }
        let args=parts.queryItems ?? []
        guard args.count<=1 else { return }; let value=args.first?.name == "value" ? args.first?.value : nil
        switch host { case "toggle": if args.isEmpty { toggleLight() }; case "brightness": if let value,let number=Double(value),(5...100).contains(number) { brightness=number/100 }; case "mode": if let value,isSelectableLightingMode(value),let mode=LightMode(rawValue:value),mode != .music,mode != .mic,mode != .morse { select(mode) }; case "pause": if let value,let minutes=Double(value),(1...120).contains(minutes) { pauseLighting(minutes:minutes) }; case "resume": if args.isEmpty { resumeLighting() }; default: break }
    }
    private static let translationBundles:[String:Bundle] = Dictionary(uniqueKeysWithValues:["zh-Hant","zh-Hans"].compactMap { lang in
        guard let path=Bundle.main.path(forResource:lang,ofType:"lproj"),let bundle=Bundle(path:path) else { return nil }; return (lang,bundle)
    })
    func tr(_ value:String) -> String {
        let lang:String
        switch pro.language { case .english: return value; case .traditional: lang="zh-Hant"; case .simplified: lang="zh-Hans"; case .system: let preferred=Locale.preferredLanguages.first ?? "en"; if preferred.hasPrefix("zh-Hant") || preferred.hasPrefix("zh-TW") || preferred.hasPrefix("zh-HK") || preferred.hasPrefix("zh-MO") { lang="zh-Hant" } else if preferred.hasPrefix("zh") { lang="zh-Hans" } else { return value } }
        guard let bundle=Self.translationBundles[lang] else { return value }
        let exact=bundle.localizedString(forKey:value,value:value,table:nil)
        if exact != value { return exact }
        for prefix in ["Up to date. Latest eligible DMG: ", "Installed version is invalid: ", "Version ", "Newer release ", "Update check failed: ", "GitHub returned HTTP ", "Login item: ", "Capture could not start: ", "CPU: ", "Progress: "] where value.hasPrefix(prefix) {
            let rest=String(value.dropFirst(prefix.count))
            if prefix == "Version ", rest.hasSuffix(" is available.") { return String(format:bundle.localizedString(forKey:"Version %@ is available.",value:"Version %@ is available.",table:nil),String(rest.dropLast(" is available.".count))) }
            if prefix == "Newer release ", rest.hasSuffix(" has no uploaded DMG.") { return String(format:bundle.localizedString(forKey:"Newer release %@ has no uploaded DMG.",value:"Newer release %@ has no uploaded DMG.",table:nil),String(rest.dropLast(" has no uploaded DMG.".count))) }
            return bundle.localizedString(forKey:prefix,value:prefix,table:nil)+rest
        }
        for suffix in [" Native lighting restored; check diagnostics if the logo remains stuck.", " Native lighting recovery not confirmed. Quit and restart your Mac; check diagnostics."] where value.hasSuffix(suffix) {
            let first=String(value.dropLast(suffix.count)); return bundle.localizedString(forKey:first,value:first,table:nil)+bundle.localizedString(forKey:suffix,value:suffix,table:nil)
        }
        return value
    }
    func changeShortcut(_ key: ShortcutKey) { pro.shortcut=key; if hotkeyEnabled { setHotkey(true) } }
    @Published var hotkeyEnabled = false
    func setHotkey(_ value: Bool) {
        if value && !simulation {
            hotkeyEnabled=LGInstallHotKey(pro.shortcut.code) { Task { @MainActor in LogoModel.shared.toggleLight() } }
            if !hotkeyEnabled { featureStatus="The selected Option-Command shortcut is unavailable or already in use." }
        } else { LGRemoveHotKey(); hotkeyEnabled=false }
        prefs.set(hotkeyEnabled,forKey:"hotkeyEnabled")
    }
    @Published var presets: [LightingPreset] = []
    @Published var presetName = ""
    @Published var focusMinutes = 25.0 { didSet { prefs.set(focusMinutes,forKey:"focusMinutes") } }
    @Published private(set) var focusRemaining: Double = 0
    @Published private(set) var focusRunning = false
    @Published private(set) var featureStatus = ""
    private func setFeatureStatus(_ text:String) { if text != featureStatus { featureStatus=text } }
    @Published var musicStyle: MusicStyle = .adaptive { didSet { prefs.set(musicStyle.rawValue,forKey:"musicStyle") } }
    @Published private(set) var cpuLevel = 0.0
    @Published private(set) var power = PowerSnapshot()
    private let cpu = CPUMeter()
    private var focusEnd = 0.0, focusLength = 0.0, focusFinished = 0.0
    @Published private(set) var checkingUpdates = false
    @Published private(set) var updateStatus = "Check for a newer release."
    @Published private(set) var updateAvailable = false
    @Published private(set) var latestUpdateVersion: String?
    @Published private(set) var releaseNotes = ""
    @Published private(set) var lastUpdateCheck: Date?
    private var latestReleaseURL: URL?
    func openUpdateRelease() { if let url = latestReleaseURL { NSWorkspace.shared.open(url) } }
    private var updateTask: Task<Void, Never>?
    private var updateRepository: GitHubRepository? {
        GitHubRepository(Bundle.main.object(forInfoDictionaryKey: "LogoGlowUpdateRepository") as? String ?? "JarvisLam-LemonCEO/LogoGlow")
    }
    var installedUpdateVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.2.3" }
    var updatesConfigured: Bool { updateRepository != nil }
    func openReleases() { if let repo = updateRepository { NSWorkspace.shared.open(repo.releasesURL) } }
    @Published private(set) var updateRetryAt: Date?
    private func applyUpdateSelection(_ selection: ReleaseSelection, repo: GitHubRepository) {
        latestReleaseURL = selection.available.flatMap { repo.releaseURL(tag: $0.tag_name) }
        latestUpdateVersion = latestReleaseURL == nil ? nil : selection.available?.tag_name
        updateAvailable = latestReleaseURL != nil
        releaseNotes = updateAvailable ? (selection.available?.notes ?? "") : ""
        updateStatus = selection.status
    }
    func checkUpdates() {
        guard !simulation, !checkingUpdates else { return }
        guard let repo = updateRepository else { updateStatus = "Invalid update repository."; return }
        let current = installedUpdateVersion
        let retryKey = "updateRetryAt." + repo.slug
        checkingUpdates = true; updateStatus = "Checking GitHub…"
        updateRetryAt = nil
        updateAvailable = false; latestReleaseURL = nil; latestUpdateVersion = nil; releaseNotes = ""
        updateTask = Task { [weak self] in
            guard let self else { return }
            defer { self.checkingUpdates = false; self.updateTask = nil; self.lastUpdateCheck = Date() }
            // Prefer the static release asset, which does not consume REST API quota.
            var manifestRequest = URLRequest(url: repo.manifestURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
            manifestRequest.setValue("LogoGlow/" + current, forHTTPHeaderField: "User-Agent")
            if let (data, response) = try? await URLSession.shared.data(for: manifestRequest),
               !Task.isCancelled, (response as? HTTPURLResponse)?.statusCode == 200,
               let release = ReleaseManifest.decode(data) {
                self.applyUpdateSelection(ReleaseSelection(releases: [release], current: current), repo: repo)
                return
            }
            guard !Task.isCancelled else { return }
            // Older releases do not have a manifest. Fall back to the API only when allowed.
            if let retry = self.prefs.object(forKey: retryKey) as? Date, retry > Date() {
                self.updateRetryAt = retry
                self.updateStatus = "GitHub API temporarily limited. Open releases to check manually."
                return
            }
            do {
                var request = URLRequest(url: repo.listURL, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 20)
                request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
                request.setValue("LogoGlow/" + current, forHTTPHeaderField: "User-Agent")
                request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
                let (data, response) = try await URLSession.shared.data(for: request)
                guard !Task.isCancelled else { return }
                guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
                if http.statusCode != 200 {
                    self.updateStatus = updateHTTPError(http.statusCode, rateRemaining: http.value(forHTTPHeaderField: "X-RateLimit-Remaining"))
                    if let retry = updateRetryDeadline(code: http.statusCode, remaining: http.value(forHTTPHeaderField: "X-RateLimit-Remaining"), reset: http.value(forHTTPHeaderField: "X-RateLimit-Reset"), retryAfter: http.value(forHTTPHeaderField: "Retry-After"), now: Date()) {
                        self.prefs.set(retry, forKey: retryKey); self.updateRetryAt = retry
                    }
                } else {
                    guard data.count <= 16_000_000 else { throw URLError(.dataLengthExceedsMaximum) }
                    let releases = try JSONDecoder().decode([PublicRelease].self, from: data)
                    self.prefs.removeObject(forKey: retryKey)
                    self.applyUpdateSelection(ReleaseSelection(releases: releases, current: current), repo: repo)
                }
            } catch {
                guard !Task.isCancelled else { return }
                self.updateStatus = "Update check failed: \(error.localizedDescription)"
            }
        }
    }
    private var nextFeaturePoll = 0.0, automaticDark = false
    private var lastCommandID = ""
    private var previousMode: LightMode = .steady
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
    func startFocus() { guard mode == .focus else { return }; completedWork=0; focusStage = .work; focusNextAt=0; beginFocusStage() }
    private func beginFocusStage() { let minutes=focusStage == .work ? focusMinutes : focusStage == .short ? pro.upgrades.shortBreak : pro.upgrades.longBreak; focusLength=clamp(minutes,1,120)*60; focusEnd=now+focusLength; focusRemaining=focusLength; focusFinished=0; focusRunning=true }
    func stopFocus() { focusRunning=false; focusRemaining=0; focusFinished=0; focusEnd=0; focusNextAt=0; focusStage = .work; completedWork=0 }
    func toggleLight() { if mode == .off { select(effectsAvailable && previousMode != .off && previousMode != .nativeFallback ? previousMode : (effectsAvailable ? .steady : .nativeFallback)) } else { select(.off) } }
    func setModeToggle(_ selected: LightMode, enabled: Bool) {
        if enabled { if mode != selected { select(selected) } }
        else if mode == selected { select(effectsAvailable ? .steady : .nativeFallback) }
    }
    private func savePresets() { if let data = try? JSONEncoder().encode(presets) { prefs.set(data,forKey:"presets") } }
    func addPreset() {
        let name = presetName.trimmingCharacters(in:.whitespacesAndNewlines)
        let preset = LightingPreset(name:name,mode:LightMode.pattern.rawValue,brightness:brightness,pattern:patternKind,duration:patternDuration,minimum:patternMinimum,period:period,intensity:intensity,patternPeak:patternPeak)
        guard preset.valid, presets.count < 50 else { featureStatus = "Enter a name (1-80 characters); maximum 50 profiles."; return }
        presets.append(preset); savePresets(); presetName = ""; featureStatus = "Preset saved."
    }
    func usePreset(_ p: LightingPreset) { guard p.valid, isSelectableLightingMode(p.mode), let selected = LightMode(rawValue:p.mode) else { return }; brightness=p.brightness; patternKind=p.pattern; patternDuration=p.duration; patternMinimum=p.minimum; patternPeak=p.patternPeak ?? 1; period=p.period; if selected == .breathe { pro.upgrades.inhale=p.breathTiming?.inhale ?? p.period/2; pro.upgrades.exhale=p.breathTiming?.exhale ?? p.period/2; pro.upgrades.hold=p.breathTiming?.hold ?? 0 }; intensity=p.intensity; if let tuning=p.musicTuning { pro.tuning=tuning }; if let style=p.musicStyle { musicStyle=MusicStyle(rawValue:style) ?? .adaptive }; if let follow=p.followScreen { followScreenBrightness=follow }; if selected == .morse { if let message=p.morseMessage { morseDraft=message; applyMorse() }; if let unit=p.morseUnit { morseUnit=unit }; if let repeating=p.morseRepeat { morseRepeat=repeating } }; select(selected) }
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
            let list=try JSONDecoder().decode([LightingPreset].self,from:Data(contentsOf:url)).map { p in var migrated = p; migrated.mode = migrateLightingMode(p.mode); return migrated }; guard list.allSatisfy({$0.valid && isSelectableLightingMode($0.mode)}), presets.count+list.count <= 50 else { featureStatus="Invalid presets or too many profiles."; return }
            for var p in list { p.id=UUID(); presets.append(p) }; savePresets(); featureStatus="Presets imported."
        } catch { featureStatus=error.localizedDescription }
    }
    private func featurePoll(_ t: Double) {
        guard t >= nextFeaturePoll else { return }; nextFeaturePoll=t+0.5
        nightHour=Calendar.current.component(.hour,from:Date())
        if let until=pauseUntil, t>=until { resumeLighting() }
        if countdownRunning { countdownRemaining=max(0,countdownEnd-t); if countdownRemaining==0 { countdownRunning=false; countdownCompleted=true; countdownFinished=t+12 } }
        if mode == .performance { cpuLevel = simulation ? (sin(t/3)+1)/2 : (cpu.read() ?? cpuLevel) }
        if focusRunning { focusRemaining=max(0,focusEnd-t); if focusRemaining == 0 { focusRunning=false; focusFinished=t+12; if pro.upgrades.pomodoro && mode == .focus { if focusStage == .work { completedWork+=1 }; focusStage=pro.upgrades.nextFocusStage(focusStage,completed:completedWork); focusNextAt=t+12 } } }
        if focusNextAt>0 && t>=focusNextAt { focusNextAt=0; if mode == .focus && pro.upgrades.pomodoro { beginFocusStage() } }
        if scriptControl && !simulation {
            progressSignal=LocalControl.signal("progress"); meetingSignal=LocalControl.signal("meeting"); notificationSignal=LocalControl.signal("notification")
            if let cmd=LocalControl.load("command.json",as:ControlCommand.self), cmd.id != lastCommandID { lastCommandID=cmd.id; if cmd.valid(at:Date().timeIntervalSince1970) {
                switch cmd.action { case "mode": if let v=cmd.mode, isSelectableLightingMode(v), let selected=LightMode(rawValue:v) { select(selected) }; case "brightness": if let v=cmd.value, (5...100).contains(v) { brightness=v/100 }; case "toggle": toggleLight(); case "focus": if let v=cmd.value, (1...120).contains(v) { select(.focus); focusMinutes=v; startFocus() }; default: break }
            } }
        } else { progressSignal=nil; meetingSignal=nil; notificationSignal=nil }
    }
    private func automaticOff(_ off: Bool) -> Bool {
        if off == automaticDark { return true }
        if off {
            // Screen dimming must not cancel an already armed closed-lid lease.
            endClosed(); pause()
            prefs.set(true,forKey:"automaticWasDark")
            if !simulation && (h?.set("LEBacklightMode",NSNumber(value:0)) != true || h?.mode != 0) {
                prefs.set(false,forKey:"automaticWasDark"); status="Automatic logo off rejected or not confirmed."; return false
            }
            automaticDark=true; publishFactor(0)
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
    private var didShutdown = false
    private var active = false, started = false, mappingTime = 0.0, pollTime = 0.0
    private var nextTarget = 0.0, nextPhase = 0.0, up = true
    private var nextBatteryPoll = 0.0
    private var previewUntil = 0.0
    private var direction = 2, moving = false, target = 1.0, deadline = 0.0
    private var lastCommand = 0.0, lastActivation = 0.0
    private var held = false
    private var virtualFrom = 1.0, virtualTo = 1.0, virtualStart = 0.0, virtualDuration = 0.0, virtualState = 2
    private var restoredMicNeedsConsent = false
    private var micRequest = 0
    private var micPending = false
    private var now: Double { ProcessInfo.processInfo.systemUptime }
    private var closed: Bool { h?.lidClosed ?? false }
    private var effectMode: Bool { mode != .off && mode != .nativeFallback }
    private var isPreview: Bool { previewUntil > now }
    private var runnable: Bool { !systemSleeping && (closedActive || (!closed && !screenSleeping && (!locked || pro.lockLight))) }
    func start() {
        guard !started else { return }; started = true
        // Retire obsolete update preferences. No request is made on launch.
        prefs.removeObject(forKey: "autoCheckUpdates")
        prefs.removeObject(forKey: "includePrereleases")
        let d = prefs
        focusMinutes=clamp(d.object(forKey:"focusMinutes") as? Double ?? 25,1,120)
        if let data=d.data(forKey:"proPreferences"), let saved=try? JSONDecoder().decode(ProPreferences.self,from:data), saved.valid { pro=saved }

        tutorialOpen = !d.bool(forKey:"tutorialSeen210")
        nightHour=Calendar.current.component(.hour,from:Date())
        followScreenBrightness = d.bool(forKey: "followScreenBrightness")
        if let value = d.object(forKey: "brightness") as? Double { brightness = clamp(value,0.05,1) }
        if let value = d.object(forKey: "period") as? Double { period = clamp(value,3,10) }
        if pro.modeUpgrades == nil { var upgraded=ModeUpgrades(); upgraded.inhale=period/2; upgraded.exhale=period/2; pro.upgrades=upgraded }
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
        scriptControl=d.bool(forKey:"scriptControl")
        for key in ["quietHours", "autoCharging", "appRules", "autoAgents"] { d.removeObject(forKey:key) }
        for key in ["mode", "previousMode"] {
            if let old = d.string(forKey:key) { d.set(migrateLightingMode(old),forKey:key) }
        }
        if let stored = d.string(forKey:"morseMessage"), let code = MorseMessage(stored) { morseMessage = code.text; morseDraft = code.text }
        morseUnit = clamp(d.object(forKey:"morseUnit") as? Double ?? 0.75,0.60,1.50)
        morseRepeat = d.object(forKey:"morseRepeat") as? Bool ?? false
        morseTimeline = MorseMessage(morseMessage)!
        musicStyle=MusicStyle(rawValue:d.string(forKey:"musicStyle") ?? "") ?? .adaptive
        if let data=d.data(forKey:"presets"), let list=try? JSONDecoder().decode([LightingPreset].self,from:data) { presets=Array(list.map { p in var migrated=p; migrated.mode = migrateLightingMode(p.mode); return migrated }.filter { $0.valid && isSelectableLightingMode($0.mode) }.prefix(50)); savePresets() }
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
        mode = (simulation ? d.string(forKey:"mode") == "Off" : h?.mode == 0) ? .off : .nativeFallback
        factor = mode == .off ? 0 : (h?.factor ?? 1)
        previousMode = LightMode(rawValue: d.string(forKey: "previousMode") ?? "") ?? .steady
        previousMode = LightMode(rawValue:restoredLightingMode(previousMode.rawValue,repeatingMorse:morseRepeat)) ?? .steady
        if previousMode == .off { previousMode = .steady }
        previousClosed = closed
        // Restore the saved user selection, not a transient LED/PWM state. Explicit Off wins.
        if let saved = d.string(forKey:"mode") {
            let selected = LightMode(rawValue:restoredLightingMode(saved,repeatingMorse:morseRepeat)) ?? .steady
            let lastOn = previousMode
            if selected == .off || effectsAvailable { select(selected) }
            if selected == .off { previousMode=lastOn; d.set(lastOn.rawValue,forKey:"previousMode") }
            if mode == .music && !simulation && !d.bool(forKey:"musicCapturePreviouslyStarted") { musicWait("Music restored. Click Retry audio to resume capture.") }
            if mode == .mic && !simulation && AVCaptureDevice.authorizationStatus(for:.audio) != .authorized { restoredMicNeedsConsent=true; status="Mic restored. Toggle Mic off and on to grant access." }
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
                Task { @MainActor in guard let self else { return }; self.locked = value; self.nextTarget=0; if !value { self.triggerWelcome(.unlock) } }
            })
        }
        triggerWelcome()
        timer = Timer(timeInterval: 0.04, repeats: true) { [weak self] _ in Task { @MainActor in self?.tick() } }
        if let timer { timer.tolerance = 0.005; RunLoop.main.add(timer, forMode: .common) }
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
        guard mode == .mic, !micActive, !micPending, !simulation, !restoredMicNeedsConsent else { return }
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
        music = nil; musicActive = false; musicPeak = 0; musicBands=MusicFeatures()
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
                self.musicActive = true; self.prefs.set(true,forKey:"musicCapturePreviouslyStarted"); self.musicTask = nil; self.musicStartedAt = self.now; self.nextMusicHealth = 0; self.musicStatus = "Waiting for system audio. Play a song."
            } catch {
                guard let self, self.musicGeneration == generation else { await meter.stop(); return }
                self.stopMusic()
                self.musicWait("Capture could not start: \(error.localizedDescription). Check privacy access, quit and reopen if just granted, or click Retry audio.")
            }
        }
    }
    func select(_ newMode: LightMode) {
        guard available else { return }
        guard newMode == .off || newMode == .nativeFallback || effectsAvailable else { status = "Advanced interface unavailable."; return }
        if mode != .off && newMode == .off { previousMode = mode == .nativeFallback ? .steady : mode; prefs.set(previousMode.rawValue, forKey: "previousMode") }
        restoredMicNeedsConsent=false
        stopMic(); stopMusic(); endClosed(); pause(); previewUntil = 0
        if newMode == .off || newMode == .nativeFallback { stopLidSession() }
        else if mode == .off || mode == .nativeFallback { lidArmGate.reset() }
        if !simulation, h?.mode != (newMode == .off ? 0 : 2), h?.set("LEBacklightMode", NSNumber(value: newMode == .off ? 0 : 2)) != true {
            status = "macOS rejected the logo mode."; return
        }
        if !simulation, h?.mode != (newMode == .off ? 0 : 2) { status = "Mode change not confirmed by macOS."; return }
        mode = newMode; prefs.set(newMode == .nativeFallback ? "Steady" : newMode.rawValue, forKey: "mode"); automaticDark=false; prefs.set(false,forKey:"automaticWasDark"); pollTime=0; featureStatus = ""; nextFeaturePoll = 0
        notificationPreviewStart=nil; pauseUntil=nil; welcomeStart=nil; pendingWelcome=nil; musicDelay.reset()
        if newMode != .countdown { stopCountdown() }; if newMode != .focus { stopFocus() }; micSmoothed=0; breathEpoch=nil
        if newMode == .music { musicAccess.retry(); musicNeedsAttention=false; musicStatus="Checking system audio access…" }
        else { musicStatus="Music is off."; musicNeedsAttention=false }
        if newMode == .off || newMode == .nativeFallback {
            _ = h?.restoreMapping(); independent = false; factor = newMode == .off ? 0 : 1
        }
        if simulation { virtualFrom = newMode == .off ? 0 : 1; virtualTo = virtualFrom; virtualDuration = 0; virtualState = 2 }
        status = newMode.detail
        mappingTime = 0; nextTarget = 0
    }
    func showSleepPreview() {
        guard effectsAvailable, mode != .off, runnable else { return }
        previewUntil = now + 10; breathEpoch=nil; nextPhase = 0; up = true; moving = false; nextTarget = 0; mappingTime = 0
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
                if !simulation { _ = LogoHardware.rewriteDisplayBrightness() }; triggerWelcome(.lid)
            }
        }
        guard lid else { return }
        if closedDeadline == 0 { closedDeadline = now + 1800 }
        if now >= closedDeadline { closedExpired = true }
        let external = LogoHardware.externalDisplay
        let allowed = closedLidEligible(requested: lidRequested, logoOn: mode != .off && mode != .nativeFallback && !automaticDark,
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
                    closedActive = true; breathEpoch=nil; nextPhase = 0; up = true; mappingTime = 0; nextTarget = 0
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
        resetMorse(); active = true; lastActivation=now; held = false; independent = simulation || (h?.appliedMapping ?? false); nextTarget = 0; nextPhase = 0; up = true; breathEpoch=nil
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
        if closed { closedExpired = true }
        endClosed(); pause(); stopLidSession()
        let restored = simulation || h?.restoreMapping() == true
        mode = .nativeFallback // Keep the saved user selection for the next launch.
        status = reason + (restored ? " Native lighting restored; check diagnostics if the logo remains stuck." : " Native lighting recovery not confirmed. Quit and restart your Mac; check diagnostics.")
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
            if !simulation && !screenGate.dark && !paused { prepareLidAutomatically() }
            if !simulation, h?.mode == 0 && mode != .off && !automaticDark && !closed && !screenSleeping && !systemSleeping && !locked && !screenGate.dark {
                if mode != .nativeFallback { previousMode=mode; prefs.set(mode.rawValue,forKey:"previousMode") }
                endClosed(); pause(); stopLidSession(); _ = h?.restoreMapping(); mode = .off; prefs.set(mode.rawValue,forKey:"mode"); status = mode.detail
            }
            if !simulation, mode == .off, let state = h?.mode, state != 0, !closed, !systemSleeping, !screenSleeping { mode = .nativeFallback; status = mode.detail; if effectsAvailable { select(previousMode == .off || previousMode == .nativeFallback ? .steady : previousMode) } }
            if active, !simulation { let before=independent; independent = h?.appliedMapping ?? false; if before && !independent { lastActivation=t } }
            if !active && mode == .nativeFallback { publishFactor(simulation ? 1 : (h?.factor ?? 0)) }
        }
        featurePoll(t)
        if let pending=pendingWelcome {
            if t>=pending.expires || !pro.welcome || !effectMode { pendingWelcome=nil }
            else if !closed && !locked && !screenSleeping && !systemSleeping && !paused && !screenGate.dark { triggerWelcome(pending.event) }
        }
        let dark = mode != .off && (screenGate.dark || paused)
        if dark || automaticDark {
            guard !systemSleeping else { return }
            // On lid closure, release screen-only suppression before the next lid update.
            guard !dark || screenGate.dark || paused || runnable || automaticDark else { return }
            guard automaticOff(dark) else { return }
            if dark { publishFactor(0); return }
        }
        guard runnable, mode != .off, (effectMode || closedActive || isPreview) else {
            if lidSession && lidRequested && !closed && !systemSleeping && mode != .off && mode != .nativeFallback { stopMic(); stopMusic(); return }
            if active || micPending || micActive || music != nil { pause() }; if mode == .off || systemSleeping || screenSleeping || closed { publishFactor(0) }; return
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
        guard let current = readFactor() else { fail("No brightness feedback."); return }; publishFactor(current)
        if moving {
            let crossed = direction == 2 ? current >= target - 0.008 : current <= target + 0.008
            if crossed {
                guard fade(direction == 2 ? 1 : 2, 1e9) else { fail("Could not hold brightness."); return }
                moving = false; held = true
            } else if t > deadline { fail("Brightness target not reached."); return }
        }
        // Keep the manual level for lid lighting and its preview; use the
        // live screen level as the ceiling for all open-lid effects.
        let rawBrightness = closedActive || isPreview ? self.brightness : effectiveBrightness
        let brightness = nightActive ? min(rawBrightness,pro.nightLevel) : rawBrightness
        // Priority: Off / sleep / lid safety, pause, lock, welcome, selected effect.
        if paused && !closedActive {
            if micActive || micPending { stopMic() }; if music != nil { stopMusic() }
            if !moving && abs(current-0.02)>0.02 { move(0.02,over:0.5) }; return
        }
        if locked && pro.lockLight && !closedActive {
            if micActive || micPending { stopMic() }; if music != nil { stopMusic() }
            if t>=nextTarget && !moving { nextTarget=t+0.24; let level=min(brightness,pro.lockLevel)*(0.08+0.92*pro.lockKind.sample(t/5)); if abs(level-current)>0.035 { move(max(0.02,level),over:0.24) } }; return
        }
        if let start=welcomeStart {
            if !pro.welcome || t-start>=pro.welcomeSeconds || closedActive || locked { welcomeStart=nil }
            else { if t>=nextTarget && !moving { nextTarget=t+0.24; let level=brightness*(0.08+0.92*pro.upgrades.welcomeKind(welcomeEvent,fallback:pro.welcomeKind).sample((t-start)/pro.welcomeSeconds)); if abs(level-current)>0.035 { move(max(0.02,level),over:0.24) } }; return }
        }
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
            let lid = closedActive || isPreview
            let peak = lid ? min(brightness, min(0.45,pro.upgrades.sleepLevel)) : brightness
            if breathEpoch == nil { breathEpoch=t }
            if !moving && t >= nextTarget {
                nextTarget=t+0.24
                let elapsed=t-(breathEpoch ?? t)+0.24
                let sample=lid ? PatternKind.breathe.sample(elapsed/pro.upgrades.sleepCycle) : pro.upgrades.breathLevel(elapsed)
                let level=max(0.025,peak*(0.15+0.85*sample))
                if abs(level-current)>0.025 { move(level,over:0.24) }
            }
            return
        }
        switch mode {
        case .steady, .battery:
            if t >= nextTarget {
                nextTarget = t + 0.25
                let level = mode == .battery ? brightness * pro.upgrades.batteryLevel(battery ?? 1) : brightness
                if !moving || abs(level-target) > 0.04 { move(level, over: 0.55) }
            }
        case .mic:
            if !micActive && !simulation { if restoredMicNeedsConsent { if !moving && abs(current-brightness)>0.04 { move(brightness,over:0.55) } } else { startMic() }; return }
            if t >= nextTarget {
                nextTarget = t + 0.20
                let sample = simulation ? (sin(t*2.5)+1)/2 : mic.level
                micSmoothed += (pro.upgrades.micLevel(sample)-micSmoothed)*(1-exp(-0.20/pro.upgrades.micResponse))
                let level = max(0.03, brightness*micSmoothed)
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
                nextMusicHealth = t + 0.25
                let health = meter.health()
                musicPeak = health.callbackAge < 1 ? clamp(health.peak) : 0; musicBands=meter.snapshot()
                switch health.state(elapsed: t-musicStartedAt) {
                case .waiting: musicStatus = "Waiting for system audio. Play a song."; musicNeedsAttention = false
                case .noCallbacks: musicStatus = "No audio callbacks. Check System Audio Recording access and click Retry audio."; musicNeedsAttention = true
                case .silent: musicStatus = "No audible signal. Play music to resume."; musicNeedsAttention = false
                case .receiving: musicStatus = "Receiving system audio. No audio saved."; musicNeedsAttention = false
                }
            }
            if t >= nextTarget {
                nextTarget = t + 0.14
                let snapshot=music?.snapshot() ?? MusicFeatures()
                let sample=simulation ? pow(max(0,cos(t*2*Double.pi*1.7)),5) : pro.tuning.response(snapshot,style:musicStyle)
                let beat=musicDelay.sample(time:t,value:sample,delay:pro.tuning.delay)
                let silent = !simulation && (music?.health().signalAge ?? .infinity)>0.8
                let quiet: Double = pro.tuning.silence == .steady ? brightness : pro.tuning.silence == .dim ? brightness*0.08 : 0.02
                let level = silent ? max(0.02,quiet) : max(0.025,brightness*(0.08 + beat*intensity*0.92))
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
        case .charging, .performance, .heartbeat, .pattern, .focus, .progress, .meeting, .notifications, .countdown:
            guard t >= nextTarget, !moving else { return }
            nextTarget=t+0.24
            let phase=t.truncatingRemainder(dividingBy:3)/3
            let chargeKind=pro.upgrades.chargeKind(charging:power.charging,fullyCharged:power.fullyCharged || (battery ?? 0)>=0.995)
            let breath=0.15+0.85*chargeKind.sample(t/5)
            let base: Double
            switch mode {
            case .charging: base = power.plugged ? breath : 0.05; setFeatureStatus(power.charging ? "Charging" : power.plugged ? ((power.fullyCharged || (battery ?? 0)>=0.995) ? "Fully charged" : "Connected to power") : "On battery")
            case .performance: base = 0.08+0.92*cpuLevel; setFeatureStatus("CPU: \(Int(cpuLevel*100))%")
            case .heartbeat: base=0.10+0.90*pro.upgrades.heartLevel(t)
            case .pattern: base=customPatternLevel(kind:patternKind,elapsed:t,cycle:patternDuration,floor:patternMinimum,peak:patternPeak)
            case .countdown: base=(countdownRunning || countdownPaused) ? countdownLevel(remaining:countdownRemaining,length:countdownLength) : (countdownFinished>t ? 0.08+0.92*pro.countdownKind.sample(t/3) : 0.12)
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
            default: base=1
            }
            let level=max(0.02, brightness*clamp(base))
            if abs(level-current)>0.035 { move(level,over:0.24) }
        default: break
        }
    }
    func shutdown() {
        guard !didShutdown else { return }; didShutdown=true
        timer?.invalidate(); updateTask?.cancel(); LGRemoveHotKey(); if automaticDark { _ = automaticOff(false) }; endClosed(); pause(); stopMic(); stopLidSession()
        if available { if mode != .off { h?.reset(awake: !closed && !screenSleeping && !systemSleeping, closed: closed) }; _ = h?.restoreMapping() }
        for token in tokens { NSWorkspace.shared.notificationCenter.removeObserver(token) }
        for token in lockTokens { DistributedNotificationCenter.default().removeObserver(token) }
    }
    func diagnostics() -> String {
        "LogoGlow \(installedUpdateVersion) RC\nMode: \(mode.rawValue)\nHardware: \(available)\nMapping applied: \(independent)\nMapping stored: \(h?.mappingInstalled ?? simulation)\nFollow screen brightness: \(followScreenBrightness)\nBuilt-in brightness: \(String(describing: screenBrightness))\nEffective logo ceiling: \(effectiveBrightness)\nScreen darkness requested: \(screenGate.dark)\nTemporary automatic off: \(automaticDark)\nFactor: \(factor)\nPWM state: \(String(describing: h?.get("LEPWMState")))\nLid closed: \(closed)\nExternal awake display: \(LogoHardware.externalDisplay)\nLit with lid closed: \(litWithLidClosed)\nSleep light: \(sleepLight)\nClosed-lid active: \(closedActive)\nLid power policy: AC or battery\nAutomatic arm attempted: \(lidArmGate.attempted)\nPower source known: \(power.sourceKnown)\nTemporary session: \(lidSession) / ready: \(lidReady)\nLid status: \(lidStatus)\nLogin installed: \(loginInstalled)\nLogin status: \(loginState.rawValue)\nLogin error: \(loginError)\nMusic active: \(musicActive)\nMusic input peak: \(musicPeak)\nMusic status: \(musicStatus)\nStatus: \(status)"
    }
}

// Native mouse tracking avoids NSItemProvider/drop-target negotiation inside a transient
// menu-bar popover. The hit view stays attached to the same identified card throughout.
private struct MenuMouseHandle: NSViewRepresentable {
    var began: () -> Void
    var moved: (Double) -> Void
    var ended: () -> Void
    var cancelled: () -> Void
    func makeNSView(context: Context) -> TrackingView { TrackingView() }
    func updateNSView(_ view: TrackingView, context: Context) {
        view.began=began; view.moved=moved; view.ended=ended; view.cancelled=cancelled
    }
    static func dismantleNSView(_ view: TrackingView, coordinator: ()) { view.stopTracking(notify: false) }

    final class TrackingView: NSView {
        var began: () -> Void = {}
        var moved: (Double) -> Void = { _ in }
        var ended: () -> Void = {}
        var cancelled: () -> Void = {}
        private weak var dragScroll: NSScrollView?
        private var startY: CGFloat?
        private var active=false
        private var timer: Timer?
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func resetCursorRects() { addCursorRect(bounds,cursor:.openHand) }
        private func documentY(_ point: NSPoint) -> CGFloat {
            if let doc=dragScroll?.documentView {
                let y=doc.convert(point,from:nil).y
                return doc.isFlipped ? y : -y
            }
            return -point.y
        }
        override func mouseDown(with event: NSEvent) {
            stopTracking(notify:true)
            dragScroll=enclosingScrollView
            startY=documentY(event.locationInWindow)
        }
        override func mouseDragged(with event: NSEvent) {
            guard let startY else { return }
            let delta=documentY(event.locationInWindow)-startY
            if !active {
                guard abs(delta)>=3 else { return }
                active=true; began(); NSCursor.closedHand.set()
                let ticker=Timer(timeInterval:0.035,repeats:true) { [weak self] _ in
                    // The timer is installed on the main run loop below.
                    MainActor.assumeIsolated { self?.scrollAtEdge() }
                }
                timer=ticker; RunLoop.main.add(ticker,forMode:.common)
            }
            moved(Double(delta))
        }
        override func mouseUp(with event: NSEvent) {
            if active, let startY { moved(Double(documentY(event.locationInWindow)-startY)); ended() }
            stopTracking(notify:false)
        }
        override func viewWillMove(toWindow newWindow: NSWindow?) {
            if newWindow == nil { stopTracking(notify:false) }
            super.viewWillMove(toWindow:newWindow)
        }
        func stopTracking(notify: Bool) {
            let wasActive=active
            timer?.invalidate(); timer=nil; startY=nil; dragScroll=nil; active=false
            if wasActive { NSCursor.arrow.set(); if notify { cancelled() } }
        }
        private func scrollAtEdge() {
            guard active, let startY, let window, let scroll=dragScroll else { return }
            let clip=scroll.contentView
            let pointer=window.mouseLocationOutsideOfEventStream
            let local=clip.convert(pointer,from:nil)
            let b=clip.bounds
            guard local.x >= b.minX-20, local.x <= b.maxX+20 else { return }
            let down=clip.isFlipped ? local.y-b.minY : b.maxY-local.y
            let edge:CGFloat=42
            var step:CGFloat=0
            if down<edge { step = -min(14,max(0,(edge-down)*0.35)) }
            else if down>b.height-edge { step = min(14,max(0,(down-(b.height-edge))*0.35)) }
            guard step != 0 else { return }
            var proposed=b; proposed.origin.y += clip.isFlipped ? step : -step
            let next=clip.constrainBoundsRect(proposed).origin
            guard next != b.origin else { return }
            clip.scroll(to:next); scroll.reflectScrolledClipView(clip)
            moved(Double(documentY(pointer)-startY))
        }
    }
}

@MainActor private struct ControlPanel: View {
    @ObservedObject var model: LogoModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showActivity = false
    @State private var expandedGuide: Set<String> = []
    @State private var editor: LightMode?
    @State private var settingsPage: String?
    @State private var guideQuery = ""
    @State private var welcomePreviewEvent = WelcomeEvent.startup
    @State private var menuDrag: MenuDragSession?
    @State private var menuDragDensity: MainMenuDensity?
    private func clearMenuDrag() { menuDrag=nil; menuDragDensity=nil }
    private func beginMenuDrag(_ name: String, density: MainMenuDensity) {
        clearMenuDrag()
        menuDrag=MenuDragSession(source:name,order:model.menuLayout(for:density).order)
        if menuDrag != nil { menuDragDensity=density }
    }
    private func updateMenuDrag(_ name: String, density: MainMenuDensity, delta: Double) {
        guard menuDragDensity == density, var drag=menuDrag, drag.source == name else { return }
        drag.update(delta:delta); menuDrag=drag
    }
    private func finishMenuDrag(_ name: String, density: MainMenuDensity) {
        guard menuDragDensity == density, let drag=menuDrag, drag.source == name else { return }
        withAnimation(menuReorderAnimation) {
            model.commitMenuDrag(drag,in:density); clearMenuDrag()
        }
    }
    private var menuReorderAnimation: Animation? { reduceMotion ? nil : .easeInOut(duration: 0.22) }
    private var compactMain: Bool { !model.guideOpen && model.menuDensity == .compact }
    private var usesGroupedMenu: Bool { !compactMain && model.mainMenu == MainMenuLayout() }
    private var readingGuide: Bool { model.guideOpen && editor == nil && settingsPage == nil }
    private func openEditor(_ mode: LightMode) { settingsPage=nil; editor=mode; model.guideOpen=true }
    private func openSettings(_ name: String) { editor=nil; clearMenuDrag(); settingsPage=name; model.guideOpen=true }
    private func closeGuide() { editor=nil; settingsPage=nil; guideQuery=""; clearMenuDrag(); model.guideOpen=false }
    private func settingsButton(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action:action) { Image(systemName:"slider.horizontal.3").font(.system(size:13,weight:.medium)).frame(width:24,height:26).foregroundStyle(.secondary) }
            .buttonStyle(.plain).help(model.tr("Configure") + " " + model.tr(name)).accessibilityLabel(model.tr("Configure") + " " + model.tr(name))
    }
    private func icon(_ mode: LightMode) -> String {
        switch mode {
        case .steady: return "sun.max"
        case .off: return "power"
        case .breathe: return "waveform.path"
        case .battery: return "battery.75percent"
        case .mic: return "mic"
        case .music: return "music.note"
        case .morse: return "ellipsis.rectangle"
        case .nativeFallback: return "gearshape"
        case .charging: return "bolt.batteryblock"
        case .performance: return "cpu"
        case .heartbeat: return "heart"
        case .pattern: return "waveform.path.ecg"
        case .focus: return "timer"
        case .progress: return "chart.bar.xaxis"
        case .meeting: return "video"
        case .countdown: return "hourglass"
        case .notifications: return "bell"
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
        Text(model.tr(title).uppercased()).font(.system(size: 10, weight: .semibold)).tracking(0.7)
            .foregroundStyle(.secondary).padding(.leading, 10).padding(.top, 3)
    }
    private func group<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0, content: content).frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.5))
    }
    private func rowDivider() -> some View { Divider().opacity(0.65).padding(.leading, 50).padding(.trailing, 11) }
    private func toggleRow(_ title: String, symbol: String, color: Color, value: Binding<Bool>, disabled: Bool = false, indicator: String? = nil, editMode: LightMode? = nil, editPage: String? = nil) -> some View {
        HStack(alignment: .center, spacing: 10) {
            tile(symbol, color: color)
            Text(model.tr(title)).font(.system(size: 13, weight: .medium)).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            if let indicator {
                Button { openSettings(title) } label: {
                    Image(systemName: indicator).foregroundStyle(model.lidReady || model.closedActive ? Color.green : Color.orange)
                }.buttonStyle(.plain) .help(model.tr(model.lidStatus)) .accessibilityLabel(model.tr(model.lidStatus))
            }
            if let editMode {
                Button { openEditor(editMode) } label: {
                    Image(systemName: editMode == .music && model.musicNeedsAttention ? "exclamationmark.circle" : "slider.horizontal.3")
                        .font(.system(size: 13, weight: .medium)).frame(width: 24,height: 26)
                        .foregroundStyle(editMode == .music && model.musicNeedsAttention ? Color.orange : Color.secondary)
                }.buttonStyle(.plain).help(model.tr("Configure") + " " + model.tr(title)).accessibilityLabel(model.tr("Configure") + " " + model.tr(title))
            }
            if let editPage { settingsButton(editPage) { openSettings(editPage) } }
            Toggle(model.tr(title), isOn: value).labelsHidden().toggleStyle(.switch).controlSize(.regular)
                .frame(width: 44, alignment: .trailing) .accessibilityLabel(model.tr(title)).disabled(disabled)
        }.padding(.horizontal, 11).padding(.vertical, 7).frame(minHeight: 42)
    }
    private func foldHeader(_ title: String, expanded: Binding<Bool>) -> some View {
        Button { expanded.wrappedValue.toggle() } label: {
            HStack { Text(model.tr(title).uppercased()).font(.system(size: 10, weight: .semibold)).tracking(0.7)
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
                value: $model.sleepLight, disabled: !model.effectsAvailable, indicator: model.sleepLight ? lidIndicator : nil, editPage: "Sleep Light")
        }
    }
    private func modeRow(_ mode: LightMode) -> some View {
        toggleRow(mode.rawValue, symbol: icon(mode), color: modeColor(mode), value: Binding(
            get: { model.mode == mode }, set: { model.setModeToggle(mode, enabled: $0) }),
            disabled: !model.available || model.mode == .off || (!model.effectsAvailable && mode != .nativeFallback),
            editMode: hasLightingEditor(mode.rawValue) ? mode : nil)
             .help(model.tr(mode.detail))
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
        let expanded = expandedGuide.contains(name)
        return VStack(alignment: .leading, spacing: 0) {
            Button {
                if expanded { expandedGuide.remove(name) } else { expandedGuide.insert(name) }
            } label: {
                HStack(spacing: 10) {
                    tile(symbol, color: color)
                    Text(model.tr(name)).font(.system(size: 13, weight: .medium))
                    Spacer(minLength: 0)
                    Image(systemName: expanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(11).contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityValue(model.tr(expanded ? "Expanded" : "Collapsed"))
            if expanded {
                VStack(alignment: .leading, spacing: 9, content: content)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 15).padding(.bottom, 11)
            }
        }
    }
    private func guideText(_ text: String) -> some View {
        Text(model.tr(text)).font(.system(size: 12)).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
    }
    private var mainLayoutPicker: some View {
        Picker(model.tr("Main menu layout"), selection: Binding(get: { model.menuDensity }, set: { model.setMenuDensity($0) })) {
            ForEach(MainMenuDensity.allCases, id: \.self) { density in Text(model.tr(density.rawValue)).tag(density) }
        }.pickerStyle(.segmented).labelsHidden()
            .accessibilityLabel(model.tr("Main menu layout"))
            .padding(.horizontal, 3)
    }
    private var menuGrip: some View {
        VStack(spacing: 2.5) {
            ForEach(0..<2) { _ in
                HStack(spacing: 2.5) {
                    ForEach(0..<3) { _ in Circle().fill(Color.secondary).frame(width: 3.5, height: 3.5) }
                }
            }
        }.frame(width: 22, height: 30).accessibilityHidden(true)
    }
    private func menuReorderRow(_ name: String, density: MainMenuDensity) -> some View {
        let layout = model.menuLayout(for:density)
        let dragging = menuDragDensity == density && menuDrag?.source == name
        let visible = !layout.hidden.contains(name)
        return HStack(spacing: 9) {
            HStack(spacing: 8) {
                menuGrip
                Text(model.tr(name)).font(.system(size: 13)).lineLimit(1)
                Spacer(minLength: 0)
                if dragging, let direction = menuDrag?.direction {
                    Image(systemName: direction == .up ? "arrow.up" : "arrow.down")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.accentColor)
                        .accessibilityLabel(model.tr(direction == .up ? "Move up" : "Move down"))
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).contentShape(Rectangle())
                .overlay {
                    MenuMouseHandle(
                        began: { beginMenuDrag(name,density:density) },
                        moved: { updateMenuDrag(name,density:density,delta:$0) },
                        ended: { finishMenuDrag(name,density:density) },
                        cancelled: { clearMenuDrag() }
                    ).frame(maxWidth:.infinity,maxHeight:.infinity).accessibilityHidden(true)
                }
                .help(model.tr("Drag to reorder"))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(model.tr("Drag to reorder") + " " + model.tr(name))
                .accessibilityAction(named: Text(model.tr("Move up"))) {
                    withAnimation(menuReorderAnimation) { model.moveMenuItem(name, by: -1, in: density) }
                }
                .accessibilityAction(named: Text(model.tr("Move down"))) {
                    withAnimation(menuReorderAnimation) { model.moveMenuItem(name, by: 1, in: density) }
                }
            Toggle(model.tr(name), isOn: Binding(get: { !model.menuLayout(for:density).hidden.contains(name) }, set: { model.setMenuVisible(name, $0, in:density) }))
                .labelsHidden().toggleStyle(.checkbox).controlSize(.regular)
                .disabled(density == .compact && !visible && layout.visible.count >= MainMenuLayout.compactLimit)
                .accessibilityLabel(model.tr(name))
        }.frame(height: 42).padding(.horizontal, 10)
            .background(dragging ? Color.accentColor.opacity(0.28) : Color.primary.opacity(0.075), in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(dragging ? Color.accentColor.opacity(0.8) : Color.clear, lineWidth: 1.5))
            .contentShape(Rectangle())
            .shadow(color: dragging ? .black.opacity(0.28) : .clear, radius: 5, y: 3)
    }
    // Fixed-height slots keep the pointer coordinates independent of animated row positions.
    private func reorderCards(_ layout: MainMenuLayout, density: MainMenuDensity) -> some View {
        let drag = menuDragDensity == density ? menuDrag : nil
        let order = drag?.originalOrder ?? layout.order
        let targetOrder = drag?.previewOrder ?? layout.order
        let pitch = MenuDragSession.rowPitch
        return ZStack(alignment: .topLeading) {
            ForEach(order, id: \.self) { name in
                let moving = drag?.source == name
                let y = drag?.y(for:name) ?? Double(layout.order.firstIndex(of:name) ?? 0)*pitch
                menuReorderRow(name,density:density)
                    .frame(maxWidth:.infinity)
                    .offset(y:CGFloat(y))
                    .animation(moving ? nil : menuReorderAnimation, value: targetOrder)
                    .zIndex(moving ? 10 : 0)
            }
        }.frame(height:CGFloat(max(0,Double(order.count)*pitch-10)),alignment:.topLeading)
    }
    private func menuCustomization(_ density: MainMenuDensity) -> some View {
        let layout=model.menuLayout(for:density)
        return VStack(alignment: .leading, spacing: 10) {
            if density == .compact {
                HStack {
                    Text(model.tr("Selected functions")).font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(layout.visible.count) / \(MainMenuLayout.compactLimit)").monospacedDigit().foregroundStyle(.secondary)
                }
                guideText("Choose up to six functions. Uncheck one before adding another.")
                guideText("Compact and Full menus are configured independently.")
            }
            guideText("Drag a handle over another row. The rows move as you drag.")
            reorderCards(layout,density:density)
            Button(model.tr("Restore default menu")) { clearMenuDrag(); withAnimation(menuReorderAnimation) { model.resetMainMenu(density) } }.frame(maxWidth: .infinity)
            if density == .full {
                Toggle(model.tr("Live animated preview"), isOn: Binding(get: { model.livePreviewEnabled }, set: { model.setLivePreview($0) }))
            }
        }.padding(12).onDisappear { clearMenuDrag() }
    }
    @ViewBuilder private func customFunctionRow(_ name:String) -> some View {
        switch name {
        case "Follow Screen Brightness": toggleRow(name,symbol:"sun.min",color:.gray,value:$model.followScreenBrightness,disabled:!model.effectsAvailable)
        case "Lit with Lid Closed": toggleRow(name,symbol:"laptopcomputer",color:.gray,value:$model.litWithLidClosed,disabled:!model.effectsAvailable,indicator:model.litWithLidClosed ? lidIndicator : nil)
        case "Sleep Light": toggleRow(name,symbol:"moon.zzz",color:.indigo,value:$model.sleepLight,disabled:!model.effectsAvailable,indicator:model.sleepLight ? lidIndicator : nil,editPage:name)
        case "Night Mode": toggleRow(name,symbol:"moon.stars",color:.indigo,value:$model.pro.night,editPage:name)
        case "Welcome Light": toggleRow(name,symbol:"sunrise",color:.orange,value:$model.pro.welcome,editPage:name)
        case "Lock Light": toggleRow(name,symbol:"lock",color:.blue,value:$model.pro.lockLight,editPage:name)
        case "Morse Code": VStack(spacing:4) { HStack { sectionTitle(name); Spacer(); settingsButton(name) { openEditor(.morse) }.padding(.trailing,11) }; morsePlayer }
        default: if let mode=LightMode(rawValue:name) { modeRow(mode) }
        }
    }
    private func isActiveMenuItem(_ name: String) -> Bool {
        name==model.mode.rawValue || (name=="Lit with Lid Closed" && model.litWithLidClosed) || (name=="Sleep Light" && model.sleepLight) || (name=="Follow Screen Brightness" && model.followScreenBrightness) || (name=="Night Mode" && model.pro.night) || (name=="Welcome Light" && model.pro.welcome) || (name=="Lock Light" && model.pro.lockLight)
    }
    private var compactHasHiddenActiveControls: Bool {
        compactMain && MainMenuLayout.standard.contains { isActiveMenuItem($0) && !model.compactMenu.visible.contains($0) }
    }
    private var visibleMenuItems: [String] {
        if compactMain { return model.compactMenu.visible }
        // Full always exposes active controls, including closed-lid safety switches.
        let layout=model.mainMenu
        return layout.order.filter { !layout.hidden.contains($0) || isActiveMenuItem($0) }
    }
    private var updateControls: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                tile("arrow.down.circle.fill", color: .blue)
                VStack(alignment: .leading, spacing: 3) {
                    Text("LogoGlow").font(.headline)
                    Text(model.tr("Installed version") + " " + model.installedUpdateVersion).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            Divider()
            if model.checkingUpdates {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(model.tr("Checking for updates…")).font(.subheadline)
                }
            } else if model.updateAvailable, let version = model.latestUpdateVersion {
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "arrow.down.circle.fill").font(.system(size: 22)).foregroundStyle(Color.accentColor)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.tr("Update available")).font(.headline)
                        Text("LogoGlow " + version).font(.subheadline)
                        guideText(model.tr("Download the new installer from the release page."))
                    }
                    Spacer(minLength: 0)
                }.padding(10).frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                Button { model.openUpdateRelease() } label: {
                    Label(model.tr("Update"), systemImage: "arrow.up.right").frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).controlSize(.large)
                Divider()
                Text(model.tr("Release notes")).font(.headline)
                if model.releaseNotes.isEmpty { guideText(model.tr("No release notes provided.")) }
                else { Text(model.releaseNotes).font(.system(size:12)).textSelection(.enabled).fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading) }
            } else {
                Label(model.tr(model.updateStatus), systemImage: model.updateStatus.hasPrefix("Up to date.") ? "checkmark.circle.fill" : "info.circle")
                    .font(.caption).fixedSize(horizontal: false, vertical: true)
            }
            if let retry = model.updateRetryAt {
                Text(model.tr("API retry after") + ": " + retry.formatted(date: .abbreviated, time: .shortened)).font(.caption2).foregroundStyle(.secondary)
            }
            if let checked = model.lastUpdateCheck {
                Text(model.tr("Last check") + ": " + checked.formatted(date: .abbreviated, time: .shortened)).font(.caption2).foregroundStyle(.secondary)
            }
            Button { model.checkUpdates() } label: {
                Label(model.tr("Check now"), systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
            }.disabled(model.simulation || !model.updatesConfigured || model.checkingUpdates)
            Button { model.openReleases() } label: {
                Label(model.tr("Open releases"), systemImage: "arrow.up.right").frame(maxWidth: .infinity)
            }.disabled(!model.updatesConfigured)
        }
    }
    private var musicAdvanced: some View {
        VStack(alignment:.leading,spacing:8) {
            HStack { Text(model.tr("Estimated BPM")); Spacer(); Text(model.musicBands.bpm>0 ? String(format:"%.0f",model.musicBands.bpm) : "—").monospacedDigit() }
            ForEach(0..<3,id:\.self) { index in HStack { Text(model.tr(["Bass","Midrange","Treble"][index])).frame(width:65,alignment:.leading); ProgressView(value:clamp([model.musicBands.bass,model.musicBands.mid,model.musicBands.treble][index])) } }
            Text(model.tr("Live FFT spectrum")).font(.caption.weight(.medium))
            HStack(alignment:.bottom,spacing:3) {
                ForEach(0..<16,id:\.self) { i in
                    RoundedRectangle(cornerRadius:2).fill(Color.accentColor).frame(height:max(2,CGFloat(model.musicBands.spectrum[i])*62)).frame(maxWidth:.infinity)
                }
            }.frame(height:64,alignment:.bottom).padding(8).background(Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:8)).accessibilityLabel(model.tr("Live FFT spectrum"))
            Picker(model.tr("Frequency range"),selection:$model.pro.tuning.band) { ForEach(FrequencyBand.allCases,id:\.self) { Text(model.tr($0.rawValue)).tag($0) } }
            levelSlider("Sensitivity",value:$model.pro.tuning.sensitivity,range:0...2,step:0.05,suffix:String(format:"%.2f×",model.pro.tuning.sensitivity))
            levelSlider("Bass sensitivity",value:$model.pro.tuning.bass,range:0...2,step:0.05,suffix:String(format:"%.2f×",model.pro.tuning.bass))
            levelSlider("Midrange sensitivity",value:$model.pro.tuning.mid,range:0...2,step:0.05,suffix:String(format:"%.2f×",model.pro.tuning.mid))
            levelSlider("Treble sensitivity",value:$model.pro.tuning.treble,range:0...2,step:0.05,suffix:String(format:"%.2f×",model.pro.tuning.treble))
            Toggle(model.tr("Beat synchronization"),isOn:$model.pro.tuning.beatSync)
            levelSlider("Audio delay",value:$model.pro.tuning.delay,range:0...0.5,step:0.025,suffix:"\(Int(model.pro.tuning.delay*1000)) ms")
            Picker(model.tr("When silent"),selection:$model.pro.tuning.silence) { ForEach(SilenceBehavior.allCases,id:\.self) { Text($0 == .off ? model.tr("Off (min PWM)") : model.tr($0.rawValue)).tag($0) } }
            HStack { TextField(model.tr("Music preset name"),text:$model.musicPresetName); Button(model.tr("Save")) { model.saveMusicPreset() } }
            ForEach(model.pro.musicPresets) { item in HStack { Text(item.name); Spacer(); Button(model.tr("Apply")) { model.useMusicPreset(item) }; Button { model.pro.musicPresets.removeAll { $0.id == item.id } } label: { Image(systemName:"trash") } } }
        }
    }
    private func modeInstructions(_ mode: LightMode) -> String {
        switch mode {
        case .steady: return "Use the main brightness slider or Follow Screen Brightness. Turn all effect switches off to return to Steady."
        case .off: return "Turn off the master switch. Turn it back on to restore lighting."
        case .performance: return "Enable its switch in the main menu. This effect has no adjustable parameters beyond main brightness."
        case .battery: return "Open Battery settings to adjust brightness at 0%, 50% and 100% battery charge."
        case .charging: return "Choose separate patterns for charging and fully charged. Paused charging stays steady."
        case .heartbeat: return "Adjust heart rate, pulse intensity and rhythm in Heartbeat settings."
        case .breathe: return "Adjust inhale, hold and exhale durations in Breathe settings."
        case .music: return "Open Music settings beside its switch. Grant System Audio Recording permission, play audio, then adjust response style, band sensitivity, beat synchronization, delay and silence behavior. The live FFT graph shows frequency magnitudes; BPM and band meters are estimates."
        case .mic: return "Enable Mic and grant microphone permission. Adjust noise gate, sensitivity and response time. Switch modes to stop capture."
        case .morse: return "Type a message in the main menu and press Play. Use Repeat to loop and the sliders button to change dot length."
        case .pattern: return "Open Pattern settings to choose a style, cycle, minimum and peak brightness. Save or import presets there. Includes 25 animated patterns, from Breathe to Cascade."
        case .focus: return "Open Focus settings for a single timer or Pomodoro work and break sessions. Stop timer cancels the session."
        case .countdown: return "Choose hours, minutes and seconds, a completion effect and timer presets. Pause, resume or restart while active."
        case .progress, .meeting, .notifications: return "Enable Local integrations in App Settings if needed and send a local script or Shortcut signal. Notifications settings let you customize and test the light style. These modes do not read other apps."
        case .nativeFallback: return "Internal recovery only."
        }
    }
    private func specialDetail(_ name: String) -> String {
        switch name {
        case "Night Mode": return "Enable Night Mode and use its sliders button to choose start and end hours and a brightness ceiling. It preserves the current effect. Equal hours disable the schedule."
        case "Welcome Light": return "Enable Welcome Light and choose a pattern for startup, unlock and lid opening. The shared duration applies to all three events."
        case "Lock Light": return "Enable Lock Light and choose its pattern and brightness using the sliders button. It runs while locked and awake, without preventing sleep."
        case "Lit with Lid Closed", "Sleep Light": return "Enable while the lid is open on AC or battery. Sleep Light takes priority when both are on. Check the readiness status before closing. This is not true sleep: standalone lighting keeps the Mac awake for up to 30 minutes from preparation, stops below 20% battery or at serious thermal pressure, and restores sleep on exit. Use on a ventilated desk only; disable before transport."
        case "Follow Screen Brightness": return "Enable on the main menu to follow the built-in brightness keys, Control Center and automatic brightness. Effects use the screen level as a ceiling. Disable to restore manual brightness. Manual Off takes priority. Closed-lid lighting uses saved manual brightness."
        default: return ""
        }
    }
    @ViewBuilder private func specialOptions(_ name: String) -> some View {
        guideText(specialDetail(name))
        switch name {
        case "Night Mode":
            Toggle(model.tr(name),isOn:$model.pro.night)
            Stepper(String(format:"%@ %02d:00",model.tr("Start time"),model.pro.nightStart),value:$model.pro.nightStart,in:0...23)
            Stepper(String(format:"%@ %02d:00",model.tr("End time"),model.pro.nightEnd),value:$model.pro.nightEnd,in:0...23)
            levelSlider("Night brightness",value:$model.pro.nightLevel,range:0.02...1,step:0.01,suffix:"\(Int(model.pro.nightLevel*100))%")
        case "Welcome Light":
            Toggle(model.tr(name),isOn:$model.pro.welcome)
            Picker(model.tr("Startup"),selection:$model.pro.welcomeKind) { ForEach(PatternKind.allCases) { Text(model.tr($0.rawValue)).tag($0) } }
            sourcePatternPicker("Unlock",\.unlockPattern,fallback:model.pro.welcomeKind)
            sourcePatternPicker("Lid opening",\.lidPattern,fallback:model.pro.welcomeKind)
            levelSlider("Duration",value:$model.pro.welcomeSeconds,range:2...10,step:0.5,suffix:String(format:"%.1f s",model.pro.welcomeSeconds))
            Picker(model.tr("Preview event"),selection:$welcomePreviewEvent) { ForEach(WelcomeEvent.allCases,id:\.self) { Text(model.tr($0.rawValue)).tag($0) } }
            Button(model.tr("Preview")) { model.triggerWelcome(welcomePreviewEvent) }.disabled(!model.pro.welcome || !model.effectsAvailable || model.mode == .off)
        case "Lock Light":
            Toggle(model.tr(name),isOn:$model.pro.lockLight)
            Picker(model.tr("Pattern"),selection:$model.pro.lockKind) { ForEach(PatternKind.allCases) { Text(model.tr($0.rawValue)).tag($0) } }
            levelSlider("Brightness",value:$model.pro.lockLevel,range:0.02...1,step:0.01,suffix:"\(Int(model.pro.lockLevel*100))%")
        case "Follow Screen Brightness":
            Toggle(model.tr(name),isOn:$model.followScreenBrightness).disabled(!model.effectsAvailable)
            if let value=model.screenBrightness { Text(model.tr("Screen brightness") + ": \(Int(value*100))%") }
        case "Lit with Lid Closed", "Sleep Light":
            if name == "Sleep Light" { Toggle(model.tr(name),isOn:$model.sleepLight).disabled(!model.effectsAvailable) }
            else { Toggle(model.tr(name),isOn:$model.litWithLidClosed).disabled(!model.effectsAvailable) }
            Label(model.tr(model.simulation ? "Simulation only" : model.lidStatus),systemImage:lidIndicator).font(.caption).fixedSize(horizontal:false,vertical:true)
            if name == "Sleep Light" {
                upgradeSlider("Sleep brightness",\.sleepLevel,range:0.05...0.45,step:0.01,format:"%.0f%%",multiplier:100)
                upgradeSlider("Breathing cycle",\.sleepCycle,range:3...15,step:0.5,format:"%.1f s")
                Button(model.tr("Preview Sleep Light for 10 seconds")) { model.showSleepPreview() }.disabled(!model.effectsAvailable || model.mode == .off) }
        default: EmptyView()
        }
    }
    private var personalization: some View {
        VStack(alignment:.leading,spacing:8) {
            guideDisclosure("Appearance & language",symbol:"globe",color:.blue) {
                Picker(model.tr("Language"),selection:$model.pro.language) { ForEach(AppLanguage.allCases,id:\.self) { Text(model.tr($0.rawValue)).tag($0) } }
                Picker(model.tr("Menu bar icon"),selection:$model.pro.menuSymbol) { ForEach(MenuSymbol.allCases,id:\.self) { Label(model.tr($0.rawValue),systemImage:$0.symbol).tag($0) } }
            }; rowDivider()
            guideDisclosure("Keyboard shortcut",symbol:"keyboard",color:.gray) {
                Toggle(model.tr("Global power shortcut"),isOn:Binding(get:{model.hotkeyEnabled},set:{model.setHotkey($0)}))
                Picker(model.tr("Option + Command +"),selection:Binding(get:{model.pro.shortcut},set:{model.changeShortcut($0)})) { ForEach(ShortcutKey.allCases,id:\.self) { Text(model.tr($0.rawValue)).tag($0) } }
            }; rowDivider()
            guideDisclosure("Lighting profiles",symbol:"person.crop.rectangle",color:.indigo) {
                guideText(model.tr("Save the selected mode, brightness, screen-follow, pattern, Morse and music settings as a named profile."))
                HStack { TextField(model.tr("Profile name"),text:$model.presetName); Button(model.tr("Save")) { model.addProfile() } }
                ForEach(model.presets) { item in HStack { Text(item.name).lineLimit(1); Spacer(); Button(model.tr("Apply")) { model.usePreset(item); closeGuide() }; Button { model.deletePreset(item) } label: { Image(systemName:"trash") } } }
            }; rowDivider()
            guideDisclosure("Pause lighting",symbol:"pause.circle",color:.gray) {
                HStack { Button(model.tr("15 min")) { model.pauseLighting(minutes:15) }; Button(model.tr("30 min")) { model.pauseLighting(minutes:30) }; Button(model.tr("Resume")) { model.resumeLighting() } }
            }; rowDivider()
            guideDisclosure("Preferences",symbol:"doc.badge.gearshape",color:.gray) {
                Button(model.tr("Export preferences")) { model.exportPreferences() }; Button(model.tr("Import preferences")) { model.importPreferences() }; Button(model.tr("Reset preferences"),role:.destructive) { model.resetPreferences() }
                Button(model.tr("Show welcome tutorial")) { model.tutorialOpen=true; closeGuide() }
            }
        }
    }
    private struct GuideTopic {
        let title: String
        let symbol: String
        let color: Color
        let paragraphs: [String]
    }
    private func topic(_ mode: LightMode) -> GuideTopic {
        GuideTopic(title:mode.rawValue,symbol:icon(mode),color:modeColor(mode),paragraphs:[mode.detail,modeInstructions(mode)])
    }
    private func topic(_ name: String, _ symbol: String, _ color: Color, paragraphs: [String]? = nil) -> GuideTopic {
        GuideTopic(title:name,symbol:symbol,color:color,paragraphs:paragraphs ?? [specialDetail(name)])
    }
    private var guideSections: [(title:String,topics:[GuideTopic])] {
        [
            ("Essentials",[topic(.steady),topic(.off),topic(.battery),topic(.charging),topic("Follow Screen Brightness","sun.min",.gray)]),
            ("Lid lighting",[topic("Lit with Lid Closed","laptopcomputer",.gray),topic("Sleep Light","moon.zzz",.indigo)]),
            ("Lighting options",[topic("Night Mode","moon.stars",.indigo),topic("Welcome Light","sunrise",.orange),topic("Lock Light","lock",.blue)]),
            ("Effects",[.breathe,.heartbeat,.music,.mic,.morse,.pattern].map { topic($0) }),
            ("Activity",[.performance,.focus,.progress,.meeting,.notifications,.countdown].map { topic($0) }),
            ("App Settings",[
                topic("Personalization","gearshape",.gray,paragraphs:["Use the main menu gear for language, menu bar icon, keyboard shortcut, profiles, preference backup and reset, tutorial and pause lighting."]),
                topic("Customize Main Menu","list.bullet",.blue,paragraphs:["Switch between Full and Compact on the main page. Open App Settings → Customize Main Menu to reorder by dragging or hide functions.","Compact and Full menus are configured independently."]),
                topic("Customize Compact Menu","list.bullet",.blue,paragraphs:["Choose up to six functions. Uncheck one before adding another.","Drag a handle over another row. The rows move as you drag.","Switch to Full to access hidden active controls."]),
                topic("Updates","arrow.down.circle",.blue,paragraphs:["Open App Settings → Updates and press Check now. When a newer stable installer is available, press Update to open its release page and download the DMG manually."])
            ])
        ]
    }
    private var searchingGuide: Bool { !guideQuery.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
    private var filteredGuide: [(title:String,topics:[GuideTopic])] {
        guideSections.compactMap { section in
            let matches=section.topics.filter { item in
                let fields=[section.title,item.title]+item.paragraphs
                return guideSearchMatches(guideQuery,fields:fields+fields.map { model.tr($0) })
            }
            return matches.isEmpty ? nil : (section.title,matches)
        }
    }
    private var guideSearchBar: some View {
        HStack(spacing:8) {
            Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
            TextField(model.tr("Search Mode Guide"),text:$guideQuery).textFieldStyle(.plain)
                .accessibilityLabel(model.tr("Search Mode Guide"))
            if !guideQuery.isEmpty {
                Button { guideQuery="" } label: { Image(systemName:"xmark.circle.fill").foregroundStyle(.secondary) }
                    .buttonStyle(.plain).help(model.tr("Clear search")).accessibilityLabel(model.tr("Clear search"))
            }
        }.padding(9).background(Color.primary.opacity(0.07),in:RoundedRectangle(cornerRadius:8))
    }
    private var modeGuide: some View {
        let sections=filteredGuide
        return VStack(alignment:.leading,spacing:8) {
            if !searchingGuide { guideText("Read about each mode here. To change a setting, return to the main menu and click the sliders icon beside that function. The gear opens App Settings.").padding(.horizontal,8) }
            if sections.isEmpty { guideText("No matching functions. Try another search.").padding(12) }
            ForEach(sections.indices,id:\.self) { index in
                let section=sections[index]
                sectionTitle(section.title)
                group {
                    ForEach(section.topics,id:\.title) { item in
                        if item.title != section.topics.first?.title { rowDivider() }
                        if searchingGuide {
                            VStack(alignment:.leading,spacing:8) {
                                HStack(spacing:10) { tile(item.symbol,color:item.color); Text(model.tr(item.title)).font(.system(size:13,weight:.medium)) }
                                ForEach(item.paragraphs,id:\.self) { paragraph in guideText(paragraph) }
                            }.padding(11).frame(maxWidth:.infinity,alignment:.leading)
                        } else {
                            guideDisclosure(item.title,symbol:item.symbol,color:item.color) {
                                ForEach(item.paragraphs,id:\.self) { paragraph in guideText(paragraph) }
                            }
                        }
                    }
                }
            }
        }
    }
    private var appSettings: some View {
        VStack(alignment:.leading,spacing:8) {
            sectionTitle("Personalization")
            group {
                ForEach(["Customize Main Menu", "Customize Compact Menu"], id: \.self) { name in
                    if name == "Customize Compact Menu" { rowDivider() }
                    Button { openSettings(name) } label: {
                        HStack(spacing:10) {
                            tile("list.bullet",color:.blue)
                            Text(model.tr(name)).font(.system(size:13,weight:.medium))
                            Spacer()
                            if name == "Customize Compact Menu" { Text("\(model.compactMenu.visible.count) / 6").font(.caption).foregroundStyle(.secondary) }
                            Image(systemName:"chevron.right").font(.system(size:11,weight:.semibold)).foregroundStyle(.secondary)
                        }.frame(maxWidth:.infinity,alignment:.leading).padding(11).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                }
            }
            group { personalization }
            sectionTitle("Local integrations")
            group { VStack(alignment:.leading,spacing:8) {
                guideText(model.tr("Progress, Meeting and Notifications only receive signals from your own scripts or Shortcuts. Enable only if needed."))
                Toggle(model.tr("Allow local scripts and Shortcuts"),isOn:$model.scriptControl).disabled(model.simulation)
            }.padding(11) }
            sectionTitle("Updates")
            group {
                Button { openSettings("Updates") } label: {
                    HStack(spacing: 10) {
                        tile("arrow.down.circle.fill", color: .blue)
                        Text(model.tr("Updates")).font(.system(size: 13, weight: .medium))
                        Spacer()
                        if model.updateAvailable {
                            Circle().fill(Color.accentColor).frame(width: 8, height: 8).accessibilityLabel(model.tr("Update available"))
                        }
                        Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    }.frame(maxWidth:.infinity,alignment:.leading).padding(11).contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
            Button(model.tr("Copy diagnostics")) { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(model.diagnostics(),forType:.string) }.padding(.leading,8)
        }
    }
    private func countdownComponent(_ title: String, keyPath: WritableKeyPath<CountdownDuration,Int>, range: ClosedRange<Int>) -> some View {
        let binding=Binding<Int>(get:{model.pro.countdownDuration[keyPath:keyPath]},set:{ value in
            var duration=model.pro.countdownDuration; duration[keyPath:keyPath]=value; model.pro.countdownMinutes=Double(duration.totalSeconds)/60; model.clearCountdownCompletion()
        })
        return VStack(spacing:4) {
            Text(model.tr(title)).font(.caption).foregroundStyle(.secondary)
            Picker(model.tr(title),selection:binding) { ForEach(Array(range),id:\.self) { n in Text(String(format:"%02d",n)).tag(n) } }.labelsHidden().pickerStyle(.menu).accessibilityLabel(model.tr(title))
        }.frame(maxWidth:.infinity)
    }
    private var countdownOptions: some View {
        VStack(alignment:.leading,spacing:10) {
            Text(CountdownDuration.clock(remaining:model.countdownRunning || model.countdownPaused || model.countdownCompleted ? model.countdownRemaining : Double(model.pro.countdownDuration.totalSeconds)))
                .font(.system(size:32,weight:.semibold,design:.monospaced)).frame(maxWidth:.infinity)
            HStack(spacing:8) {
                countdownComponent("Hours",keyPath:\.hours,range:0...23)
                countdownComponent("Minutes",keyPath:\.minutes,range:0...59)
                countdownComponent("Seconds",keyPath:\.seconds,range:0...59)
            }.disabled(model.countdownRunning || model.countdownPaused)
            Picker(model.tr("Completion effect"),selection:$model.pro.countdownKind) { ForEach(PatternKind.allCases) { Text(model.tr($0.rawValue)).tag($0) } }.disabled(model.countdownRunning || model.countdownPaused)
            if model.countdownCompleted { Text(model.tr("Countdown complete")).font(.caption).foregroundStyle(.secondary).frame(maxWidth:.infinity) }
            HStack {
                if model.countdownRunning { Button(model.tr("Pause")) { model.pauseCountdown() }; Button(model.tr("Stop timer")) { model.stopCountdown() } }
                else if model.countdownPaused { Button(model.tr("Resume")) { model.resumeCountdown() }.buttonStyle(.borderedProminent); Button(model.tr("Stop timer")) { model.stopCountdown() } }
                else { Button(model.tr("Start countdown")) { model.startCountdown() }.buttonStyle(.borderedProminent).disabled(!model.effectsAvailable || model.mode == .off || model.pro.countdownDuration.totalSeconds == 0) }
                if model.countdownRunning || model.countdownPaused || model.countdownCompleted { Button(model.tr("Restart")) { model.startCountdown() }.disabled(model.mode == .off || !model.effectsAvailable) }
            }.frame(maxWidth:.infinity)
            Divider()
            Text(model.tr("Timer presets")).font(.headline)
            HStack { TextField(model.tr("Preset name"),text:$model.timerPresetName); Button(model.tr("Save")) { model.saveTimerPreset() } }.disabled(model.countdownRunning || model.countdownPaused)
            ForEach(model.pro.upgrades.countdownPresets) { item in
                HStack { Text(item.name).lineLimit(1); Spacer(); Text(CountdownDuration.clock(remaining:Double(item.seconds))).monospacedDigit(); Button(model.tr("Apply")) { model.applyTimerPreset(item) }.disabled(model.countdownRunning || model.countdownPaused); Button { model.pro.upgrades.countdownPresets.removeAll { $0.id == item.id } } label: { Image(systemName:"trash") } }
            }
        }
    }
    private func upgradeSlider(_ title:String, _ key:WritableKeyPath<ModeUpgrades,Double>, range:ClosedRange<Double>, step:Double, format:String, multiplier:Double = 1) -> some View {
        levelSlider(title,value:Binding(get:{model.pro.upgrades[keyPath:key]},set:{model.pro.upgrades[keyPath:key]=$0}),range:range,step:step,suffix:String(format:format,model.pro.upgrades[keyPath:key]*multiplier))
    }
    private func sourcePatternPicker(_ title:String, _ key:WritableKeyPath<ModeUpgrades,PatternKind?>, fallback:PatternKind) -> some View {
        Picker(model.tr(title),selection:Binding<PatternKind?>(get:{model.pro.upgrades[keyPath:key]},set:{model.pro.upgrades[keyPath:key]=$0})) {
            Text(model.tr("Use default pattern")).tag(Optional<PatternKind>.none)
            ForEach(PatternKind.allCases) { Text(model.tr($0.rawValue)).tag(Optional($0)) }
        }
    }
    @ViewBuilder private func modeOptions(_ mode: LightMode) -> some View {
        switch mode {
        case .steady:
            guideText(model.tr("Use the main brightness slider. The master switch restores your last mode when turned back on."))
            Toggle(model.tr("Option-Command-L shortcut"), isOn: Binding(get: { model.hotkeyEnabled }, set: { model.setHotkey($0) })).disabled(model.simulation)
        case .breathe:
            upgradeSlider("Inhale",\.inhale,range:1...10,step:0.5,format:"%.1f s")
            upgradeSlider("Hold",\.hold,range:0...10,step:0.5,format:"%.1f s")
            upgradeSlider("Exhale",\.exhale,range:1...10,step:0.5,format:"%.1f s")
        case .battery:
            if let battery=model.battery { Text(model.tr("Battery") + ": \(Int(battery*100))%") }
            upgradeSlider("Brightness at 0% battery",\.batteryEmpty,range:0...1,step:0.05,format:"%.0f%%",multiplier:100)
            upgradeSlider("Brightness at 50% battery",\.batteryHalf,range:0...1,step:0.05,format:"%.0f%%",multiplier:100)
            upgradeSlider("Brightness at 100% battery",\.batteryFull,range:0...1,step:0.05,format:"%.0f%%",multiplier:100)
            GeometryReader { g in
                Path { path in
                    for i in 0...100 { let f=Double(i)/100; let pt=CGPoint(x:g.size.width*CGFloat(f),y:g.size.height*CGFloat(1-model.pro.upgrades.batteryLevel(f))); if i==0 { path.move(to:pt) } else { path.addLine(to:pt) } }
                }.stroke(Color.accentColor,lineWidth:2)
            }.frame(height:62).padding(8).background(Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:8))
        case .charging:
            Picker(model.tr("While charging"),selection:$model.pro.upgrades.chargingPattern) { ForEach(PatternKind.allCases) { Text(model.tr($0.rawValue)).tag($0) } }
            Picker(model.tr("Fully charged"),selection:$model.pro.upgrades.chargedPattern) { ForEach(PatternKind.allCases) { Text(model.tr($0.rawValue)).tag($0) } }
        case .heartbeat:
            upgradeSlider("Heart rate",\.heartBPM,range:30...120,step:1,format:"%.0f BPM")
            upgradeSlider("Pulse intensity",\.heartIntensity,range:0...1,step:0.05,format:"%.0f%%",multiplier:100)
            Picker(model.tr("Rhythm"),selection:$model.pro.upgrades.heartRhythm) { ForEach(HeartRhythm.allCases,id:\.self) { Text(model.tr($0.rawValue)).tag($0) } }
        case .music:
            guideText(model.tr("Music uses an audio-only Core Audio tap. Allow System Audio Recording when macOS asks; screen recording is not needed. Play a song to check the input meter."))
            if model.mode == .music {
                Label(model.tr(model.simulation ? "Simulation — no audio capture" : model.musicStatus), systemImage: model.musicNeedsAttention ? "exclamationmark.circle" : "info.circle")
                    .font(.system(size:12)).fixedSize(horizontal:false,vertical:true)
                if !model.simulation {
                    ProgressView(value: model.musicPeak).accessibilityLabel(model.tr("System audio input level"))
                    Button(model.tr("Open Privacy Settings")) { model.openMusicPrivacy() }
                    Button(model.tr("Retry audio")) { model.retryMusic() }
                }
            } else { Button(model.tr("Enable Music")) { model.select(.music) }.disabled(!model.effectsAvailable) }
            Picker(model.tr("Response"),selection:$model.musicStyle) { ForEach(MusicStyle.allCases) { Text(model.tr($0.rawValue)).tag($0) } }
            HStack { Text(model.tr("Intensity")); Spacer(); Text("\(Int(model.intensity*100))%") }
            tickFreeSlider(value:$model.intensity,in:0.1...1,step:0.05).accessibilityLabel(model.tr("Music intensity"))
            musicAdvanced
        case .mic:
            guideText(model.tr("Enable Mic and grant microphone permission when requested. Switch modes to stop capture."))
            upgradeSlider("Noise gate",\.micGate,range:0...0.5,step:0.01,format:"%.0f%%",multiplier:100)
            upgradeSlider("Sensitivity",\.micGain,range:0.1...3,step:0.05,format:"%.2f×")
            upgradeSlider("Response time",\.micResponse,range:0.1...1,step:0.05,format:"%.2f s")
        case .morse:
            morseOptions
        case .pattern:
            patternOptions
        case .focus:
            guideText(model.tr("Choose a duration and start the timer here. The logo dims during the session and pulses briefly when time is up."))
            Toggle(model.tr("Pomodoro"),isOn:$model.pro.upgrades.pomodoro).disabled(model.focusRunning || model.focusTransitionPending)
            if model.pro.upgrades.pomodoro {
                upgradeSlider("Short break (minutes)",\.shortBreak,range:1...60,step:1,format:"%.0f")
                upgradeSlider("Long break (minutes)",\.longBreak,range:1...60,step:1,format:"%.0f")
                upgradeSlider("Work sessions before long break",\.workCount,range:2...8,step:1,format:"%.0f")
                Text(model.tr(model.focusStage.rawValue) + " · " + String(format:model.tr("%d completed sessions"),model.completedWork))
            }
            if model.focusRunning || model.focusTransitionPending {
                if model.focusTransitionPending { Text(model.tr("Next session starts after the completion effect.")).font(.caption).foregroundStyle(.secondary) }
                Text(CountdownDuration.clock(remaining:model.focusRemaining)).font(.title.monospacedDigit())
                Button(model.tr("Stop timer")) { model.stopFocus() }
            } else {
                Stepper(String(format:model.tr("%d minute session"),Int(model.focusMinutes)),value:$model.focusMinutes,in:1...120,step:1)
                Button(model.tr("Start focus")) { if model.mode != .focus { model.select(.focus) }; if model.mode == .focus { model.startFocus() } }.disabled(!model.effectsAvailable || model.mode == .off)
            }
        case .countdown:
            countdownOptions
        case .notifications:
            notificationOptions
        case .progress, .meeting:
            guideText(model.tr("Enable Local integrations in App Settings, select this mode, then send a signal using logoglowctl.py. See README for examples. Without a signal the light stays dim."))
        default: guideText(modeInstructions(mode))
        }
    }
    // Compact inline player, shared by the main menu and the Morse Code editor.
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
                    .accessibilityLabel(model.tr("Morse code message"))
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
                    .help(model.tr(morsePlaying ? "Stop Morse code" : "Play Morse code"))
                    .accessibilityLabel(model.tr(morsePlaying ? "Stop Morse code" : "Play Morse code"))
                Button { model.morseRepeat.toggle() } label: {
                    Image(systemName: "repeat")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .background(model.morseRepeat ? Color.accentColor : Color.primary.opacity(0.10), in: Circle())
                        .foregroundStyle(model.morseRepeat ? Color.white : Color.primary)
                        .contentShape(Circle())
                }.buttonStyle(.plain)
                    .help(model.tr(model.morseRepeat ? "Repeat on; click to play once" : "Repeat off; click to loop"))
                    .accessibilityLabel(model.tr("Repeat Morse code"))
                    .accessibilityValue(model.tr(model.morseRepeat ? "On" : "Off"))
            }
            if !model.morseError.isEmpty {
                Text(model.tr(model.morseError)).font(.caption).foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }.padding(9).frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.5))
    }
    private var morseOptions: some View {
        VStack(alignment:.leading,spacing:8) {
            guideText(model.tr("Enter up to 80 letters, numbers, spaces or common punctuation. Dots last one unit and dashes three. Gaps dim the LED almost completely; actual fade timing depends on hardware. Use a comfortable brightness and avoid flashing around sensitive people."))
            morsePlayer
            Text(model.morseCode).font(.system(.body,design:.monospaced)).textSelection(.enabled)
                .fixedSize(horizontal:false,vertical:true).frame(maxWidth:.infinity,alignment:.leading).padding(8)
                .background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:8))
            HStack { Text(model.tr("Dot length")); Spacer(); Text(String(format:"%.2f s",model.morseUnit)).monospacedDigit() }
            tickFreeSlider(value:$model.morseUnit,in:0.60...1.50,step:0.05).accessibilityLabel(model.tr("Morse dot duration"))
            guideText(model.tr("Play uses the text currently in the field. With Repeat off, the logo returns to Steady after one transmission."))
        }
    }
    private func animatedPatternPreview(kind: PatternKind, cycle: Double, floor: Double, peak: Double) -> some View {
        VStack(spacing:5) {
            TimelineView(.periodic(from: .now, by: reduceMotion ? 1.0 : 0.125)) { context in
                let elapsed=context.date.timeIntervalSinceReferenceDate
                let level=customPatternLevel(kind:kind,elapsed:elapsed,cycle:cycle,floor:floor,peak:peak)*model.effectiveBrightness
                Image(systemName:"apple.logo").font(.system(size:32)).foregroundStyle(Color.white.opacity(0.1+0.9*level))
                    .shadow(color:.white.opacity(level*0.6),radius:9).frame(maxWidth:.infinity).frame(height:58)
                    .background(Color(white:0.14),in:RoundedRectangle(cornerRadius:9))
            }
            Text(model.tr("Animated pattern preview — simulation")).font(.caption2).foregroundStyle(.secondary)
        }.accessibilityLabel(model.tr("Animated pattern preview — simulation"))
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
        }.frame(height:68).padding(8).background(Color.secondary.opacity(0.08),in:RoundedRectangle(cornerRadius:8)).accessibilityLabel(model.tr("Lighting pattern preview"))
    }
    // A continuous native Slider has no tick marks on macOS. Quantize the binding
    // instead so existing increments, limits and accessibility labels are retained.
    private func tickFreeSlider(value: Binding<Double>, in range: ClosedRange<Double>, step: Double) -> some View {
        let snapped = Binding<Double>(get: { value.wrappedValue }, set: { newValue in
            value.wrappedValue = quantizedSliderValue(newValue, in: range, step: step)
        })
        return Slider(value: snapped, in: range)
    }
    private func levelSlider(_ title:String, value:Binding<Double>, range:ClosedRange<Double>, step:Double, suffix:String) -> some View {
        VStack(alignment:.leading,spacing:3) {
            HStack { Text(model.tr(title)); Spacer(); Text(suffix).monospacedDigit().foregroundStyle(.secondary) }
            tickFreeSlider(value:value,in:range,step:step).accessibilityLabel(model.tr(title))
        }
    }
    private var notificationOptions: some View {
        VStack(alignment:.leading,spacing:9) {
            guideText(model.tr("Choose how a local notification signal lights the logo. Preview works without script permission. This does not monitor Notification Center."))
            Picker(model.tr("Light style"),selection:$model.notificationKind) { ForEach(PatternKind.notificationChoices) { Text(model.tr($0.rawValue)).tag($0) } }
            if model.livePreviewEnabled { animatedPatternPreview(kind:model.notificationKind,cycle:model.notificationCycle,floor:model.notificationMinimum,peak:model.notificationPeak) }
            patternGraph(kind:model.notificationKind,floor:model.notificationMinimum,peak:model.notificationPeak)
            levelSlider("Cycle",value:$model.notificationCycle,range:2...15,step:0.5,suffix:String(format:"%.1f s",model.notificationCycle))
            levelSlider("Minimum of peak",value:$model.notificationMinimum,range:0.02...1,step:0.01,suffix:"\(Int(model.notificationMinimum*100))%")
            levelSlider("Peak of main brightness",value:$model.notificationPeak,range:0.05...1,step:0.05,suffix:"\(Int(model.notificationPeak*100))%")
            levelSlider("Alert duration",value:$model.notificationDuration,range:2...20,step:1,suffix:"\(Int(model.notificationDuration)) s")
            HStack {
                Button { model.previewNotification() } label: { Label(model.tr("Test light"),systemImage:"play.fill") }.buttonStyle(.borderedProminent).disabled(!model.effectsAvailable)
                Button(model.tr("Stop test")) { model.stopNotificationPreview() }.disabled(model.mode != .notifications)
            }
            Toggle(model.tr("Allow local scripts and Shortcuts"),isOn:$model.scriptControl).disabled(model.simulation)
            guideText(model.tr("For real alerts, turn on Notifications and send a local notification signal. See README for the command."))
        }
    }
    private var patternOptions: some View {
        VStack(alignment:.leading,spacing:8) {
            Picker(model.tr("Pattern"),selection:$model.patternKind) { ForEach(PatternKind.allCases.filter { $0 != .steady }) { Text(model.tr($0.rawValue)).tag($0) } }
            if model.livePreviewEnabled { animatedPatternPreview(kind:model.patternKind,cycle:model.patternDuration,floor:model.patternMinimum,peak:model.patternPeak) }
            patternGraph(kind:model.patternKind,floor:model.patternMinimum,peak:model.patternPeak)
            levelSlider("Cycle duration",value:$model.patternDuration,range:2...15,step:0.5,suffix:String(format:"%.1f s",model.patternDuration))
            levelSlider("Minimum of peak",value:$model.patternMinimum,range:0.02...1,step:0.01,suffix:"\(Int(model.patternMinimum*100))%")
            levelSlider("Peak of main brightness",value:$model.patternPeak,range:0.05...1,step:0.05,suffix:"\(Int(model.patternPeak*100))%")
            Button { model.select(.pattern) } label: { Label(model.tr("Play pattern"),systemImage:"play.fill") }.buttonStyle(.borderedProminent).disabled(!model.effectsAvailable)
            Divider()
            Text(model.tr("Presets")).font(.subheadline.weight(.medium))
            guideText(model.tr("Save this custom pattern and brightness, then apply it later."))
            HStack { TextField(model.tr("Preset name"),text:$model.presetName); Button(model.tr("Save")) { model.addPreset() } }
            ForEach(model.presets) { preset in HStack { Text(preset.name).lineLimit(1); Spacer(); Button(model.tr("Apply")) { model.usePreset(preset); closeGuide() }; Button { model.deletePreset(preset) } label: { Image(systemName:"trash") }.help(model.tr("Delete preset")) } }
            HStack { Button(model.tr("Import JSON")) { model.importPresets() }; Button(model.tr("Export JSON")) { model.exportPresets() } }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .center, spacing: 10) {
                tile(settingsPage == "Updates" ? "arrow.down.circle.fill" : ["Customize Main Menu", "Customize Compact Menu"].contains(settingsPage ?? "") ? "list.bullet" : settingsPage == "App Settings" ? "gearshape" : "lightbulb.fill", color: ["Updates", "Customize Main Menu", "Customize Compact Menu", "App Settings"].contains(settingsPage ?? "") ? .blue : .orange)
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.guideOpen ? model.tr(editor?.rawValue ?? settingsPage ?? "Mode Guide") : "LogoGlow").font(.system(size: 16, weight: .semibold))
                }.frame(maxWidth: .infinity, alignment: .leading)
                if !model.guideOpen {
                    Toggle(model.tr("Logo power"), isOn: Binding(get: { model.mode != .off && model.available }, set: { enabled in
                        if enabled != (model.mode != .off) { model.toggleLight() }
                    })).labelsHidden().toggleStyle(.switch).frame(width: 44, alignment: .trailing).disabled(!model.available)
                }
                if !model.guideOpen {
                    Button { openSettings("App Settings") } label: { Image(systemName:"gearshape").font(.system(size:15,weight:.medium)).frame(width:28,height:28).background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:8)) }.buttonStyle(.plain).overlay(alignment: .topTrailing) {
                        if model.updateAvailable { Circle().fill(Color.accentColor).frame(width: 7, height: 7).accessibilityLabel(model.tr("Update available")) }
                    }.help(model.tr("App Settings"))
                }
                Button { if model.guideOpen { if ["Updates", "Customize Main Menu", "Customize Compact Menu"].contains(settingsPage ?? "") { openSettings("App Settings") } else { closeGuide() } } else { editor=nil; settingsPage=nil; guideQuery=""; expandedGuide.insert(model.mode.rawValue); model.guideOpen=true } } label: {
                    Image(systemName: model.guideOpen ? "chevron.left" : "questionmark.circle")
                        .font(.system(size: 15, weight: .medium)).frame(width: 28, height: 28)
                        .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
                }.buttonStyle(.plain).help(model.tr(model.guideOpen ? "Back to controls" : "Mode Guide"))
            }.padding(.horizontal, 3)
            if !model.guideOpen { mainLayoutPicker }
            if !model.guideOpen && model.livePreviewEnabled {
                LiveLogoPreview(state:model.previewState,enabled:model.available && model.mode != .off,label:model.tr("Live Apple logo preview"),height:108)
            }
            if model.simulation || !model.available {
                Text(model.tr(model.simulation ? "Simulation — no hardware writes" : model.status))
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if readingGuide { guideSearchBar }
            ScrollView(showsIndicators: readingGuide || ["Customize Main Menu", "Customize Compact Menu"].contains(settingsPage ?? "")) { VStack(alignment: .leading, spacing: 8) {
            if model.tutorialOpen && !model.guideOpen {
                VStack(alignment:.leading,spacing:9) {
                    Text(model.tr("Welcome to LogoGlow")).font(.headline)
                    guideText(model.tr("Use the top switch for power, the slider for independent brightness, and the effect switches to choose one mode. Click the sliders icon for configurable modes, the gear for app preferences and the question mark for help. Right-click the menu bar icon for quick controls."))
                    guideText(model.tr("Music and Mic require permission. Closed-lid lighting keeps the Mac awake temporarily; only use on a ventilated desk."))
                    Button(model.tr("Get started")) { model.finishTutorial() }.buttonStyle(.borderedProminent)
                }.padding(12).background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:12))
            }
            if model.guideOpen {
                if let editor {
                    VStack(alignment:.leading,spacing:10) {
                        guideText(editor.detail)
                        if model.livePreviewEnabled { LiveLogoPreview(state:model.previewState,enabled:model.available && model.mode != .off,label:model.tr("Live Apple logo preview"),height:64) }
                        modeOptions(editor)
                        Button(model.tr("Back to controls")) { closeGuide() }
                    }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                        .background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:12))
                } else if let settingsPage {
                    if settingsPage == "App Settings" { appSettings }
                    else if settingsPage == "Updates" { group { updateControls.padding(12) } }
                    else if settingsPage == "Customize Main Menu" { menuCustomization(.full) }
                    else if settingsPage == "Customize Compact Menu" { menuCustomization(.compact) }
                    else { VStack(alignment:.leading,spacing:10) { specialOptions(settingsPage) }.padding(12).frame(maxWidth:.infinity,alignment:.leading).background(Color.primary.opacity(0.055),in:RoundedRectangle(cornerRadius:12)) }
                } else { modeGuide }
            } else {
                group {
                    HStack(spacing: 9) {
                        Image(systemName: "sun.min").foregroundStyle(.secondary)
                        Slider(value: Binding(get: { model.effectiveBrightness }, set: { model.brightness = $0 }), in: (model.followingScreen ? 0.0 : 0.05)...1.0)
                            .accessibilityLabel(model.tr(model.followingScreen ? "Screen-linked logo brightness" : "Logo brightness"))
                            .disabled(!model.effectsAvailable || model.mode == .off || model.mode == .nativeFallback || model.followingScreen)
                        Image(systemName: "sun.max").font(.system(size: 18)).foregroundStyle(.secondary)
                    }.padding(.horizontal, 12).padding(.vertical, 12)
                    if usesGroupedMenu {
                    rowDivider()
                    toggleRow("Follow Screen Brightness", symbol: "sun.min", color: .gray,
                        value: $model.followScreenBrightness, disabled: !model.effectsAvailable)
                        .help(model.tr("Follow the built-in screen brightness. Turn off to restore independent logo brightness."))
                    rowDivider()
                    modeRow(.battery)
                    rowDivider()
                    modeRow(.charging)

                    }
                }
                if usesGroupedMenu {
                sectionTitle("Lid lighting")
                lidControls
                sectionTitle("Lighting options")
                group {
                    toggleRow("Night Mode",symbol:"moon.stars",color:.indigo,value:$model.pro.night,editPage:"Night Mode")
                    rowDivider(); toggleRow("Welcome Light",symbol:"sunrise",color:.orange,value:$model.pro.welcome,editPage:"Welcome Light")
                    rowDivider(); toggleRow("Lock Light",symbol:"lock",color:.blue,value:$model.pro.lockLight,editPage:"Lock Light")
                }
                sectionTitle("Effects")
                modeGroup([.breathe, .heartbeat, .music, .mic, .pattern])
                HStack { sectionTitle("Morse Code"); Spacer(); settingsButton(model.tr("Morse Code")) { openEditor(.morse) }.padding(.trailing,11) }
                morsePlayer
                foldHeader("Activity", expanded: $showActivity)
                if showActivity || [.performance,.focus,.progress,.meeting,.notifications,.countdown].contains(model.mode) {
                    modeGroup([.performance, .focus, .progress, .meeting, .notifications, .countdown])
                }
                } else {
                    sectionTitle("Lighting functions")
                    group {
                        ForEach(visibleMenuItems,id:\.self) { name in
                            if name != visibleMenuItems.first { rowDivider() }
                            customFunctionRow(name)
                        }
                    }
                    if compactMain {
                        Button(model.tr("Customize Compact Menu")) { openSettings("Customize Compact Menu") }.frame(maxWidth:.infinity)
                        if compactHasHiddenActiveControls {
                            Button { model.setMenuDensity(.full) } label: {
                                Label(model.tr("Switch to Full to access hidden active controls."),systemImage:"exclamationmark.circle").font(.caption)
                            }.frame(maxWidth:.infinity)
                        }
                    } else if visibleMenuItems.isEmpty { Button(model.tr("Customize Main Menu")) { openSettings("Customize Main Menu") } }
                }




            }
            if model.guideOpen && settingsPage == nil && !model.featureStatus.isEmpty { Text(model.tr(model.featureStatus)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true) }
            if settingsPage == nil && (!model.available || model.status.contains("rejected") || model.status.contains("could not") || model.status.contains("Native lighting") || model.status.contains("unavailable") || model.status.contains("denied") || model.status.contains("not confirmed") || model.status.contains("Mic restored")) { Text(model.tr(model.status)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            }.toggleStyle(.switch).padding(.bottom, 4) }
            Divider().opacity(0.7)
            if !model.guideOpen {
                if model.paused { Button(model.tr("Resume lighting")) { model.resumeLighting() }.frame(maxWidth:.infinity) }
                toggleRow("Launch at Login", symbol: "arrow.clockwise", color: .gray,
                    value: Binding(get: { model.loginEnabled }, set: { model.setLogin($0) }), disabled: model.simulation || !model.loginInstalled)
                if !model.loginNotice.isEmpty {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(model.tr(model.loginNotice)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        if model.loginInstalled {
                            Button(model.tr("Open Login Items")) { model.openLoginSettings() }.font(.caption)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12)
                }
                Divider().opacity(0.7)
            }
            HStack {
                Button { NSApp.terminate(nil) } label: { Label(model.tr("Quit LogoGlow"), systemImage: "power").font(.system(size: 12, weight: .medium)) }.buttonStyle(.plain).keyboardShortcut("q", modifiers: .command)
                Spacer()
                if model.updateAvailable && !model.guideOpen {
                    Button { model.openUpdateRelease() } label: {
                        Label(model.tr("Update available"), systemImage: "arrow.down.circle.fill").font(.caption2).foregroundStyle(Color.accentColor)
                    }.buttonStyle(.plain)
                }
                Text("v" + model.installedUpdateVersion).font(.caption2).foregroundStyle(.secondary)
            }.padding(.horizontal, 5)
        }.padding(14).frame(width: 350, height: min(700, max(420, (NSScreen.main?.visibleFrame.height ?? 760) - 50))).onAppear { model.start(); model.refreshLoginStatus() }
            .onReceive(Timer.publish(every: 2, on: .main, in: .common).autoconnect()) { _ in model.refreshLoginStatus() }

    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item:NSStatusItem?
    private var popover:NSPopover?
    private var appearance:AnyCancellable?
    func applicationDidFinishLaunching(_ notification: Notification) {
        let model=LogoModel.shared; model.start()
        let item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength); self.item=item
        let popover=NSPopover(); popover.behavior = .transient; popover.contentViewController=NSHostingController(rootView:ControlPanel(model:model)); self.popover=popover
        if let button=item.button { button.target=self; button.action=#selector(statusClick(_:)); button.sendAction(on:[.leftMouseUp,.rightMouseUp]); button.toolTip="LogoGlow" }
        setSymbol(model.pro.menuSymbol)
        appearance=model.$pro.map(\.menuSymbol).removeDuplicates().sink { [weak self] symbol in Task { @MainActor in self?.setSymbol(symbol) } }
        resizePanel()
    }
    private func resizePanel() {
        let height=min(CGFloat(700),max(420,(NSScreen.main?.visibleFrame.height ?? 760)-50))
        popover?.contentSize=NSSize(width:350,height:height)
    }
    private func setSymbol(_ symbol:MenuSymbol) {
        let image=NSImage(systemSymbolName:symbol.symbol,accessibilityDescription:"LogoGlow") ?? NSImage(systemSymbolName:"lightbulb.fill",accessibilityDescription:"LogoGlow"); image?.isTemplate=true; item?.button?.image=image
    }
    @objc private func statusClick(_ sender:NSStatusBarButton) {
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            popover?.performClose(nil)
            let model=LogoModel.shared, menu=NSMenu()
            func add(_ title:String,_ action:Selector,_ tag:Int=0) { let entry=NSMenuItem(title:model.tr(title),action:action,keyEquivalent:""); entry.target=self; entry.tag=tag; menu.addItem(entry) }
            add(model.mode == .off ? "Turn logo on" : "Turn logo off",#selector(toggle(_:)))
            if model.paused { add("Resume lighting",#selector(resume(_:))) } else { add("Pause for 15 minutes",#selector(pause(_:)),15); add("Pause for 30 minutes",#selector(pause(_:)),30) }
            menu.addItem(.separator()); add("Open LogoGlow",#selector(showPanel(_:))); add("Quit LogoGlow",#selector(quit(_:)))
            menu.popUp(positioning:nil,at:NSPoint(x:0,y:sender.bounds.height),in:sender)
        } else if popover?.isShown == true { popover?.performClose(nil) } else { showPanel(nil) }
    }
    @objc private func toggle(_ sender:Any?) { LogoModel.shared.toggleLight() }
    @objc private func resume(_ sender:Any?) { LogoModel.shared.resumeLighting() }
    @objc private func pause(_ sender:NSMenuItem) { LogoModel.shared.pauseLighting(minutes:Double(sender.tag)) }
    @objc private func quit(_ sender:Any?) { NSApp.terminate(nil) }
    @objc private func showPanel(_ sender:Any?) { guard let button=item?.button else { return }; resizePanel(); popover?.show(relativeTo:button.bounds,of:button,preferredEdge:.minY); NSApp.activate(ignoringOtherApps:true); popover?.contentViewController?.view.window?.makeKey() }
    func application(_ application:NSApplication,open urls:[URL]) { for url in urls { LogoModel.shared.handleShortcutURL(url) } }
    func applicationDidBecomeActive(_ notification: Notification) { LogoModel.shared.refreshLoginStatus() }
    func applicationWillTerminate(_ notification: Notification) { LogoModel.shared.shutdown() }
}
#if LOGOGLOW_APPINTENTS
struct ToggleLogoIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle LogoGlow"
    static var description = IntentDescription("Turns the Apple logo light on or off.")
    @MainActor func perform() async throws -> some IntentResult {
        let model=LogoModel.shared; model.start(); guard model.scriptControl else { throw NSError(domain:"LogoGlow",code:1,userInfo:[NSLocalizedDescriptionKey:"Enable local integrations in LogoGlow first."]) }; model.toggleLight(); return .result()
    }
}
struct LogoBrightnessIntent: AppIntent {
    static var title: LocalizedStringResource = "Set LogoGlow Brightness"
    @Parameter(title:"Brightness (5-100)") var percent:Int
    @MainActor func perform() async throws -> some IntentResult {
        let model=LogoModel.shared; model.start(); guard model.scriptControl,(5...100).contains(percent) else { throw NSError(domain:"LogoGlow",code:2,userInfo:[NSLocalizedDescriptionKey:"Enable local integrations and enter 5 to 100."]) }; model.brightness=Double(percent)/100; return .result()
    }
}
struct LogoGlowShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent:ToggleLogoIntent(),phrases:["Toggle \(.applicationName)"],shortTitle:"Toggle logo",systemImageName:"lightbulb.fill")
        AppShortcut(intent:LogoBrightnessIntent(),phrases:["Set brightness in \(.applicationName)"],shortTitle:"Logo brightness",systemImageName:"sun.max")
    }
}
#endif
@main @MainActor struct LogoGlowApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    var body: some Scene { Settings { EmptyView() } }
}
