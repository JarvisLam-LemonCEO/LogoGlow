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
precondition(smartRule(battery:0.04,plugged:false,hour:1,quiet:true,charging:true) == .critical)
precondition(smartRule(battery:0.9,plugged:true,hour:1,quiet:true,charging:true) == .quiet)
precondition(smartRule(battery:0.19,plugged:false,hour:12,quiet:true,charging:true) == .low)
precondition(smartRule(battery:0.9,plugged:true,hour:12,quiet:true,charging:true) == .charging)
precondition(smartRule(battery:nil,plugged:false,hour:12,quiet:true,charging:true) == .normal)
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

// Exact International Morse units and message validation.
let sos=MorseMessage("  sos  ")!
precondition(sos.text == "SOS" && sos.notation == "... --- ...")
precondition(sos.totalUnits == 34)
let e=MorseMessage("E E")!
precondition(e.segments == [.init(lit:true,units:1),.init(lit:false,units:7),.init(lit:true,units:1),.init(lit:false,units:7)])
let a=MorseMessage("A")!
precondition(a.segments == [.init(lit:true,units:1),.init(lit:false,units:1),.init(lit:true,units:3),.init(lit:false,units:7)])
precondition(a.mark(at:0,unit:1,repeating:true))
precondition(!a.mark(at:1,unit:1,repeating:true))
precondition(a.mark(at:2,unit:1,repeating:true))
precondition(!a.mark(at:5,unit:1,repeating:true))
precondition(a.mark(at:12,unit:1,repeating:true))
precondition(!a.mark(at:12,unit:1,repeating:false))
precondition(!a.mark(at:0,unit:0.1,repeating:true))
precondition(!a.mark(at:Double.nan,unit:1,repeating:true))
precondition(MorseMessage("   ")==nil && MorseMessage("🙂")==nil && MorseMessage(String(repeating:"A",count:81))==nil)
precondition(MorseMessage("Hello 123!")?.notation == ".... . .-.. .-.. --- / .---- ..--- ...-- -.-.--")
var mp=p; mp.mode="Morse Code"; mp.morseMessage="SOS"; mp.morseUnit=0.75; mp.morseRepeat=false
precondition(mp.valid); let md=try! JSONDecoder().decode(LightingPreset.self,from:JSONEncoder().encode(mp)); precondition(md.morseMessage == "SOS" && md.morseUnit == 0.75 && md.morseRepeat == false)
mp.morseUnit=0.01; precondition(!mp.valid)
print("Morse code encoding, letter/word gaps, repeat and speed limits, and presets: PASS")

// Pattern controls: all styles stay within the chosen floor and peak.
for kind in PatternKind.allCases {
    for i in -100...200 {
        let v=customPatternLevel(kind:kind,elapsed:Double(i)/10,cycle:4,floor:0.2,peak:0.7)
        precondition(v >= 0.14-1e-10 && v <= 0.7+1e-10)
    }
}
precondition(abs(customPatternLevel(kind:.breathe,elapsed:2,cycle:4,floor:0.1,peak:0.8)-0.8)<1e-10)
precondition(abs(customPatternLevel(kind:.breathe,elapsed:0,cycle:4,floor:0.1,peak:0.8)-0.08)<1e-10)
precondition(customPatternLevel(kind:.steady,elapsed:5,cycle:3,floor:0.1,peak:0.6)==0.6)
var custom=p; custom.pattern = .beacon; custom.patternPeak=0.65
precondition(custom.valid)
let decodedCustom=try! JSONDecoder().decode(LightingPreset.self,from:JSONEncoder().encode(custom))
precondition(decodedCustom.pattern == .beacon && decodedCustom.patternPeak == 0.65)
custom.patternPeak=2; precondition(!custom.valid)
precondition(notificationAge(now:10,updated:10,duration:8,ttl:20)==0)
precondition(notificationAge(now:17.9,updated:10,duration:8,ttl:20) != nil)
precondition(notificationAge(now:18,updated:10,duration:8,ttl:20)==nil)
precondition(notificationAge(now:15,updated:10,duration:20,ttl:5)==nil)
precondition(notificationAge(now:9,updated:10,duration:8,ttl:20)==nil)
print("Custom pattern floor/peak, presets, notification onset and expiration: PASS")
var access=MusicAccessGate()
precondition(!access.blocked)
access.failed()
for _ in 0..<20 { precondition(access.blocked) }
access.retry(); precondition(!access.blocked)
print("Music startup failure gate and explicit retry: PASS")
let noAudio = MusicSignalHealth(buffers: 0, callbackAge: .infinity, signalAge: .infinity, peak: 0)
precondition(noAudio.state(elapsed: 1) == .waiting && noAudio.state(elapsed: 6) == .noCallbacks)
precondition(MusicSignalHealth(buffers: 15, callbackAge: 0.1, signalAge: .infinity, peak: 0).state(elapsed: 8) == .silent)
precondition(MusicSignalHealth(buffers: 15, callbackAge: 0.1, signalAge: 0.1, peak: 0.4).state(elapsed: 8) == .receiving)
precondition(MusicSignalHealth(buffers: 15, callbackAge: 4, signalAge: 4, peak: 0.4).state(elapsed: 8) == .noCallbacks)
print("Music signal health: PASS")

var screen = ScreenFollowGate()
let manual = 0.65
screen.update(enabled:true,lidClosed:false,brightness:nil); precondition(screen.effective(manual:manual)==manual)
for n in 1...16 {
    let value=Double(n)/16
    screen.update(enabled:true,lidClosed:false,brightness:value)
    precondition(!screen.dark && screen.effective(manual:manual)==value)
}
for n in (1...16).reversed() {
    let value=Double(n)/16
    screen.update(enabled:true,lidClosed:false,brightness:value)
    precondition(!screen.dark && screen.effective(manual:manual)==value)
}
screen.update(enabled:true,lidClosed:false,brightness:nil); precondition(screen.effective(manual:manual)==1.0/16)
screen.update(enabled:true,lidClosed:false,brightness:0); precondition(screen.dark && screen.effective(manual:manual)==0)
screen.update(enabled:true,lidClosed:false,brightness:0.01); precondition(screen.dark)
screen.update(enabled:true,lidClosed:false,brightness:0.0625); precondition(!screen.dark && screen.effective(manual:manual)==0.0625)
screen.update(enabled:true,lidClosed:true,brightness:0); precondition(!screen.dark && screen.effective(manual:manual)==manual)
screen.update(enabled:true,lidClosed:false,brightness:0.8); precondition(screen.effective(manual:manual)==0.8)
screen.update(enabled:false,lidClosed:false,brightness:0.8); precondition(screen.level==nil && screen.effective(manual:manual)==manual)
screen.update(enabled:true,lidClosed:false,brightness:.nan); precondition(screen.level==nil && !screen.dark)
print("Screen follow up/down, manual restore, zero, missing data and lid bypass: PASS")


let loginHome = URL(fileURLWithPath: "/Users/example", isDirectory: true)
for path in ["/Applications/LogoGlow.app", "/Users/example/Applications/LogoGlow.app"] {
    precondition(loginInstallLocationAllowed(bundle: URL(fileURLWithPath:path),home:loginHome))
}
for path in ["/Volumes/LogoGlow/LogoGlow.app", "/Users/example/Downloads/LogoGlow.app", "/Users/example/build/LogoGlow.app", "/Applications-other/LogoGlow.app", "/Applications/LogoGlow"] {
    precondition(!loginInstallLocationAllowed(bundle:URL(fileURLWithPath:path),home:loginHome))
}
precondition(LoginRegistrationState.enabled.registered && LoginRegistrationState.enabled.approved)
precondition(LoginRegistrationState.requiresApproval.registered && !LoginRegistrationState.requiresApproval.approved)
precondition(!LoginRegistrationState.requiresApproval.needsChange(to:true) && LoginRegistrationState.requiresApproval.needsChange(to:false))
precondition(LoginRegistrationState.notRegistered.needsChange(to:true) && !LoginRegistrationState.notRegistered.needsChange(to:false))
precondition(LoginRegistrationState.notFound.needsChange(to:true) && !LoginRegistrationState.notFound.registered)
print("Login install location, registration state and approval policy: PASS")

precondition(defaultLoginAction(installed:false, handled:false, state:.notRegistered) == .deferUntilInstalled)
precondition(defaultLoginAction(installed:true, handled:false, state:.notRegistered) == .register)
precondition(defaultLoginAction(installed:true, handled:false, state:.notFound) == .register)
precondition(defaultLoginAction(installed:true, handled:false, state:.enabled) == .keepExisting)
precondition(defaultLoginAction(installed:true, handled:false, state:.requiresApproval) == .keepExisting)
precondition(defaultLoginAction(installed:true, handled:false, state:.unknown) == .deferUntilInstalled)
for state in [LoginRegistrationState.notRegistered, .notFound, .requiresApproval, .enabled, .unknown] {
    precondition(defaultLoginAction(installed:true, handled:true, state:state) == .keepExisting)
}
print("Default login one-time registration and opt-out policy: PASS")
