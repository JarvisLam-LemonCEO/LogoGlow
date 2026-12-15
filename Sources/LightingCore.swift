import Foundation

func clamp(_ x: Double, _ low: Double = 0, _ high: Double = 1) -> Double {
    x.isFinite ? min(high, max(low, x)) : low
}
// Keep the original adjustment increments without asking SwiftUI to draw slider ticks.
func quantizedSliderValue(_ value: Double, in range: ClosedRange<Double>, step: Double) -> Double {
    let bounded = clamp(value, range.lowerBound, range.upperBound)
    guard step.isFinite, step > 0 else { return bounded }
    if bounded == range.lowerBound || bounded == range.upperBound { return bounded }
    let count = ((bounded - range.lowerBound) / step).rounded()
    let snapped = range.lowerBound + count * step
    return clamp(snapped, range.lowerBound, range.upperBound)
}
enum PatternKind: String, Codable, CaseIterable, Identifiable {
    case breathe = "Breathe", heartbeat = "Heartbeat", wave = "Wave", doublePulse = "Double pulse", singlePulse = "Single pulse", ramp = "Slow rise", beacon = "Beacon", steady = "Steady", lighthouse = "Lighthouse", echo = "Echo", candlelight = "Candlelight", ripple = "Ripple", slowFade = "Slow Fade", twinWave = "Twin Wave"
    case aurora = "Aurora", firefly = "Firefly", comet = "Comet", ocean = "Ocean", tripleBeat = "Triple Beat", zen = "Zen", staircase = "Staircase", afterglow = "Afterglow", raindrop = "Raindrop", ember = "Ember", pendulum = "Pendulum", cascade = "Cascade"
    static let notificationChoices: [PatternKind] = [.breathe,.heartbeat,.wave,.doublePulse,.singlePulse,.ramp,.beacon,.steady,.lighthouse,.echo,.candlelight,.ripple,.slowFade,.twinWave]
    var id: String { rawValue }
    func sample(_ phase: Double) -> Double {
        let p = phase.isFinite ? phase - floor(phase) : 0
        switch self {
        case .breathe: return (1-cos(2*Double.pi*p))/2
        case .heartbeat: return max(exp(-pow((p-0.19)/0.07,2)),0.68*exp(-pow((p-0.39)/0.08,2)))
        case .wave: return pow((1-cos(4*Double.pi*p))/2,0.75)
        case .doublePulse: return max(exp(-pow((p-0.18)/0.09,4)),exp(-pow((p-0.48)/0.09,4)))
        case .singlePulse: return pow(max(0, sin(Double.pi*p)), 6)
        case .ramp:
            let u = p < 0.75 ? p/0.75 : (1-p)/0.25
            return u*u*(3-2*u)
        case .beacon: return min(1, 2.2*pow(max(0,sin(Double.pi*p)), 2))
        case .steady: return 1
        case .lighthouse: return pow(max(0,sin(Double.pi*p)),4)
        case .echo: return exp(-3*p)*pow(sin(4*Double.pi*p),2)
        case .candlelight: return clamp(0.60+0.17*sin(10*Double.pi*p)+0.10*cos(18*Double.pi*p))
        case .ripple: return (0.3+0.7*p)*pow(sin(3*Double.pi*p),2)
        case .slowFade: return 1-p
        case .aurora: return clamp(0.5+0.3*sin(2*Double.pi*p)+0.15*sin(4*Double.pi*p))
        case .firefly: return clamp(0.08+0.8*exp(-pow((p-0.2)/0.06,2))+0.5*exp(-pow((p-0.7)/0.09,2)))
        case .comet: return p<0.25 ? pow(p/0.25,3) : exp(-7*(p-0.25))
        case .ocean: return clamp(0.5+0.3*sin(4*Double.pi*p)+0.15*sin(2*Double.pi*p))
        case .tripleBeat: return [0.15,0.33,0.51].reduce(0.0) { max($0,exp(-pow((p-$1)/0.045,2))) }
        case .zen: return 0.2+0.6*(1-cos(2*Double.pi*p))/2
        case .staircase: return min(1,floor(p*6)/5)
        case .afterglow: return p<0.15 ? p/0.15 : exp(-4*(p-0.15))
        case .raindrop: return 0.9*exp(-5*(p*4).truncatingRemainder(dividingBy:1))
        case .ember: return clamp(0.32+0.1*sin(12*Double.pi*p)+0.08*sin(26*Double.pi*p))
        case .pendulum: return 1-abs(2*p-1)
        case .cascade: return (1-0.8*p)*pow(sin(4*Double.pi*p),2)
        case .twinWave: return pow(sin(2*Double.pi*p),2)*(p<0.5 ? 1 : 0.55)
        }
    }
}
struct LightingPreset: Codable, Identifiable {
    var id = UUID()
    var name: String
    var mode: String
    var brightness: Double
    var pattern: PatternKind
    var duration: Double
    var minimum: Double
    var period: Double
    var intensity: Double
    var patternPeak: Double? = nil
    var morseMessage: String? = nil
    var morseUnit: Double? = nil
    var morseRepeat: Bool? = nil
    var musicTuning: MusicTuning? = nil
    var musicStyle: String? = nil
    var followScreen: Bool? = nil
    var breathTiming: BreathTiming? = nil
    var valid: Bool { (breathTiming?.valid ?? true) && (musicTuning?.valid ?? true) && (musicStyle.map { MusicStyle(rawValue:$0) != nil } ?? true) && (patternPeak.map { (0.05...1).contains($0) } ?? true) && (morseMessage.map { MorseMessage($0) != nil } ?? true) && (morseUnit.map { (0.60...1.50).contains($0) } ?? true) && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.count <= 80 && (0.05...1).contains(brightness) && (2...15).contains(duration) && (0.02...1).contains(minimum) && (3...10).contains(period) && (0.1...1).contains(intensity) }
}
func migrateLightingMode(_ raw: String) -> String {
    ["Agents", "Smart", "Automatic", "Native recovery"].contains(raw) ? "Steady" : raw
}
func isSelectableLightingMode(_ raw: String) -> Bool {
    ["Steady","Off","Breathe","Battery","Mic","Music","Morse Code","Charging","Performance","Heartbeat","Pattern","Focus","Progress","Meeting","Notifications","Countdown"].contains(raw)
}
struct ExternalSignal: Codable {
    let kind: String
    let value: Double
    let updated: Double
    let ttl: Double
    func valid(at time: Double) -> Bool { ["progress","meeting","notification"].contains(kind) && (0...1).contains(value) && (1...3600).contains(ttl) && updated.isFinite && time >= updated && time-updated <= ttl }
}
struct ControlCommand: Codable {
    let id: String
    let action: String
    let mode: String?
    let value: Double?
    let updated: Double
    func valid(at time: Double) -> Bool { !id.isEmpty && time >= updated && time-updated <= 30 && ["mode","brightness","toggle","focus"].contains(action) }
}

// Both known power sources are eligible, with the same safety limits.
func lidPowerEligible(sourceKnown: Bool, battery: Double?, thermalSafe: Bool) -> Bool {
    sourceKnown && (battery.map { $0.isFinite && $0 >= 0.20 && $0 <= 1 } ?? false) && thermalSafe
}
func closedLidEligible(requested: Bool, logoOn: Bool, lidClosed: Bool, systemAwake: Bool,
    displayAwake: Bool, battery: Double?, thermalSafe: Bool, expired: Bool, supported: Bool, sourceKnown: Bool) -> Bool {
    requested && logoOn && lidClosed && systemAwake && displayAwake &&
    lidPowerEligible(sourceKnown: sourceKnown, battery: battery, thermalSafe: thermalSafe) && !expired && supported
}
// One automatic helper attempt per explicit enable or newly opened lid.
// Never silently extend an expired lease or restart a failed helper in a loop.
struct LidArmGate {
    private(set) var attempted = false
    mutating func reset() { attempted = false }
    mutating func claim(eligible: Bool, helperIdle: Bool) -> Bool {
        guard !attempted, eligible, helperIdle else { return false }
        attempted = true
        return true
    }
}

// All levels are relative to the global brightness ceiling. A floor is a fraction of the chosen peak.
func customPatternLevel(kind: PatternKind, elapsed: Double, cycle: Double, floor: Double, peak: Double) -> Double {
    let period = clamp(cycle,2,15), low = clamp(floor,0.02,1), high = clamp(peak,0.05,1)
    return high*(low+(1-low)*kind.sample(elapsed/period))
}
func notificationAge(now: Double, updated: Double, duration: Double, ttl: Double) -> Double? {
    let age = now-updated
    guard age.isFinite, age >= 0, age < min(clamp(duration,2,20),ttl) else { return nil }
    return age
}
// A request may occur once per process. Failure blocks automatic stream restarts;
// an explicit retry checks current access but never prompts again in that process.
struct MusicAccessGate {
    private(set) var blocked = false
    mutating func failed() { blocked=true }
    mutating func retry() { blocked=false }
}

// Use the built-in screen's normalized brightness as the logo ceiling.
// Keep the last valid sample across transient read failures. The saved manual
// brightness is never changed. Lid closure and disabling the rule clear it.
struct ScreenFollowGate {
    private(set) var level: Double? = nil
    private(set) var dark = false
    mutating func update(enabled: Bool, lidClosed: Bool, brightness: Double?) {
        guard enabled, !lidClosed else { level = nil; dark = false; return }
        guard let brightness, brightness.isFinite, (0...1).contains(brightness) else { return }
        level = brightness
        if dark { if brightness >= 0.02 { dark = false } }
        else if brightness <= 0.005 { dark = true }
    }
    func effective(manual: Double) -> Double { dark ? 0 : (level ?? clamp(manual)) }
}


// Require a stable installed app location before changing a login registration.
// Standardizing and resolving the paths prevents a symlink into a DMG/build
// directory from looking like an installed copy.
func loginInstallLocationAllowed(bundle: URL, home: URL) -> Bool {
    let actual = bundle.standardizedFileURL.resolvingSymlinksInPath()
    guard actual.pathExtension.lowercased() == "app" else { return false }
    let parent = actual.deletingLastPathComponent().path
    let system = URL(fileURLWithPath: "/Applications", isDirectory: true).resolvingSymlinksInPath().path
    let personal = home.appendingPathComponent("Applications", isDirectory: true).standardizedFileURL.resolvingSymlinksInPath().path
    return parent == system || parent == personal
}

enum LoginRegistrationState: String {
    case enabled, requiresApproval, notRegistered, notFound, unknown
    var registered: Bool { self == .enabled || self == .requiresApproval }
    var approved: Bool { self == .enabled }
    func needsChange(to enabled: Bool) -> Bool { enabled ? !registered : registered || self == .unknown }
}

// Default registration is a one-time attempt, not a persistent enforcement rule.
enum DefaultLoginAction { case deferUntilInstalled, keepExisting, register }
func defaultLoginAction(installed: Bool, handled: Bool, state: LoginRegistrationState) -> DefaultLoginAction {
    guard installed else { return .deferUntilInstalled }
    guard !handled else { return .keepExisting }
    switch state {
    case .notRegistered, .notFound: return .register
    case .enabled, .requiresApproval: return .keepExisting
    case .unknown: return .deferUntilInstalled
    }
}

// Only modes with actual editable parameters get a customization button.
func hasLightingEditor(_ mode: String) -> Bool {
    ["Breathe", "Music", "Pattern", "Focus", "Notifications", "Countdown", "Morse Code", "Battery", "Charging", "Heartbeat", "Mic"].contains(mode)
}
