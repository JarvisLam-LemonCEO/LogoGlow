import Foundation
var detector = BeatDetector()
let rate = 48000.0, n = 960
var peak = 0.0, silence = 0.0
for frame in 0..<350 {
    let t = Double(frame)*Double(n)/rate
    let amplitude = frame < 50 || frame >= 300 ? 0.0 : (frame % 25 < 4 ? 0.65 : 0.02)
    let samples = (0..<n).map { i in Float(amplitude*sin(2*Double.pi*65*(t+Double(i)/rate))) }
    let level = samples.withUnsafeBufferPointer { detector.process($0.baseAddress!, count:n,rate:rate,time:t) }
    precondition(level.isFinite && (0...1).contains(level))
    if frame >= 50 && frame < 300 { peak=max(peak,level) }
    if frame >= 340 { silence=max(silence,level) }
}
precondition(peak>0.65 && silence<0.01)
print("Beat detector: peak=\(peak), silence=\(silence)")
for kind in PatternKind.allCases {
    for i in -100...200 { let v=kind.sample(Double(i)/100); precondition(v.isFinite && (0...1).contains(v)) }
}
precondition(smartRule(battery:0.04,plugged:false,hour:1,quiet:true,agents:true,agentActive:true,charging:true) == .critical)
precondition(smartRule(battery:0.9,plugged:true,hour:1,quiet:true,agents:true,agentActive:true,charging:true) == .quiet)
precondition(smartRule(battery:0.19,plugged:false,hour:12,quiet:true,agents:true,agentActive:true,charging:true) == .low)
precondition(smartRule(battery:0.9,plugged:true,hour:12,quiet:true,agents:true,agentActive:true,charging:true) == .agent)
precondition(smartRule(battery:0.9,plugged:true,hour:12,quiet:true,agents:true,agentActive:false,charging:true) == .charging)
precondition(smartRule(battery:nil,plugged:false,hour:12,quiet:true,agents:true,agentActive:false,charging:true) == .normal)
let s=ExternalSignal(kind:"progress",value:0.5,updated:10,ttl:30)
precondition(s.valid(at:20) && !s.valid(at:41) && !s.valid(at:9))
let c=ControlCommand(id:"x",action:"mode",mode:"Steady",value:nil,updated:10)
precondition(c.valid(at:15) && !c.valid(at:41))
let p=LightingPreset(name:"Desk",mode:"Steady",brightness:0.5,pattern:.breathe,duration:3,minimum:0.1,period:5,intensity:0.75)
precondition(p.valid); var bad=p; bad.brightness=2; precondition(!bad.valid)
let saved=try! JSONEncoder().encode(p); precondition((try! JSONDecoder().decode(LightingPreset.self,from:saved)).id == p.id)
for style in MusicStyle.allCases { precondition(detector.features.level(style) == 0) }
print("Patterns, Smart rules, signal expiry, preset round-trip, and music silence: PASS")
func lidEligible(requested: Bool = true, logoOn: Bool = true, lidClosed: Bool = true,
    systemAwake: Bool = true, displayAwake: Bool = true, battery: Double? = 0.75,
    thermalSafe: Bool = true, expired: Bool = false, supported: Bool = true, sourceKnown: Bool = true) -> Bool {
    closedLidEligible(requested: requested, logoOn: logoOn, lidClosed: lidClosed,
        systemAwake: systemAwake, displayAwake: displayAwake, battery: battery,
        thermalSafe: thermalSafe, expired: expired, supported: supported, sourceKnown: sourceKnown)
}
precondition(lidEligible())
precondition(lidEligible(battery:0.20))
precondition(!lidEligible(sourceKnown:false))
precondition(!lidEligible(battery:Double.nan))
precondition(!lidEligible(battery:0.199))
precondition(!lidEligible(battery:nil))
precondition(!lidEligible(battery:1.01))
precondition(!lidEligible(requested:false))
precondition(!lidEligible(logoOn:false))
precondition(!lidEligible(lidClosed:false))
precondition(!lidEligible(systemAwake:false))
precondition(!lidEligible(displayAwake:false))
precondition(!lidEligible(thermalSafe:false))
precondition(!lidEligible(expired:true))
precondition(!lidEligible(supported:false))
precondition(lidPowerEligible(sourceKnown:true,battery:0.75,thermalSafe:true))
precondition(!lidPowerEligible(sourceKnown:false,battery:0.75,thermalSafe:true))
precondition(!lidPowerEligible(sourceKnown:true,battery:0.75,thermalSafe:false))
print("Closed-lid safety for either known power source: PASS")
var gate = LidArmGate()
precondition(!gate.claim(eligible:false,helperIdle:true))
precondition(!gate.attempted)
precondition(!gate.claim(eligible:true,helperIdle:false))
precondition(gate.claim(eligible:true,helperIdle:true))
precondition(gate.attempted)
// Even after helper exit or expiry, do not immediately arm again.
precondition(!gate.claim(eligible:true,helperIdle:true))
precondition(!gate.claim(eligible:false,helperIdle:true))
gate.reset() // toggle off/on or actual reopen
precondition(!gate.claim(eligible:true,helperIdle:false))
precondition(gate.claim(eligible:true,helperIdle:true))
print("Automatic lid arm gate and no silent lease renewal: PASS")
