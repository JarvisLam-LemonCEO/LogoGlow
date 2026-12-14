import Foundation

func clamp(_ x: Double, _ low: Double = 0, _ high: Double = 1) -> Double {
    x.isFinite ? min(high, max(low, x)) : low
}
enum PatternKind: String, Codable, CaseIterable, Identifiable {
    case breathe = "Breathe", heartbeat = "Heartbeat", wave = "Wave", doublePulse = "Double pulse"
    var id: String { rawValue }
    func sample(_ phase: Double) -> Double {
        let p = phase.isFinite ? phase - floor(phase) : 0
        switch self {
        case .breathe: return (1-cos(2*Double.pi*p))/2
        case .heartbeat: return max(exp(-pow((p-0.19)/0.07,2)),0.68*exp(-pow((p-0.39)/0.08,2)))
        case .wave: return pow((1-cos(4*Double.pi*p))/2,0.75)
        case .doublePulse: return max(exp(-pow((p-0.18)/0.09,4)),exp(-pow((p-0.48)/0.09,4)))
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
    var valid: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && name.count <= 80 && (0.05...1).contains(brightness) && (2...15).contains(duration) && (0.02...1).contains(minimum) && (3...10).contains(period) && (0.1...1).contains(intensity) }
}
enum SmartRule: String { case critical = "Critical battery", quiet = "Quiet hours", low = "Low battery", agent = "Agent activity", charging = "Charging", normal = "Steady" }
func smartRule(battery: Double?, plugged: Bool, hour: Int, quiet: Bool, agents: Bool, agentActive: Bool, charging: Bool) -> SmartRule {
    if !plugged, let battery, battery <= 0.05 { return .critical }
    if quiet && (hour >= 23 || hour < 7) { return .quiet }
    if !plugged, let battery, battery < 0.20 { return .low }
    if agents && agentActive { return .agent }
    if charging && plugged { return .charging }
    return .normal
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
