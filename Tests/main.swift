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
let s=ExternalSignal(kind:"progress",value:0.5,updated:10,ttl:30)
precondition(s.valid(at:20) && !s.valid(at:41) && !s.valid(at:9))
let c=ControlCommand(id:"x",action:"mode",mode:"Steady",value:nil,updated:10)
precondition(c.valid(at:15) && !c.valid(at:41))
let p=LightingPreset(name:"Desk",mode:"Steady",brightness:0.5,pattern:.breathe,duration:3,minimum:0.1,period:5,intensity:0.75)
precondition(p.valid); var bad=p; bad.brightness=2; precondition(!bad.valid)
let saved=try! JSONEncoder().encode(p); precondition((try! JSONDecoder().decode(LightingPreset.self,from:saved)).id == p.id)
for style in MusicStyle.allCases { precondition(detector.features.level(style) == 0) }
print("Patterns, signal expiry, preset round-trip, and music silence: PASS")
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

for old in ["Agents", "Smart", "Automatic", "Native recovery"] {
    precondition(migrateLightingMode(old) == "Steady")
    precondition(!isSelectableLightingMode(old))
}
precondition(migrateLightingMode("Off") == "Off")
precondition(migrateLightingMode("Music") == "Music")
precondition(isSelectableLightingMode("Music"))
print("Removed-mode migration and selection: PASS")
precondition(ReleaseVersion("v2.10.0")! > ReleaseVersion("2.9.9")!)
precondition(ReleaseVersion("v2.0.0")! == ReleaseVersion("2.0.0")!)
precondition(ReleaseVersion("2.0.0-rc.1") == nil)
precondition(ReleaseVersion("2.0") == nil)
precondition(ReleaseVersion("2.-1.0") == nil)
precondition(GitHubRepository("owner/LogoGlow")?.latestURL.absoluteString == "https://api.github.com/repos/owner/LogoGlow/releases/latest")
for bad in ["", "https://github.com/owner/repo", "owner/../repo", "owner/repo?x=y", "owner/..", "owner/repo#test"] { precondition(GitHubRepository(bad) == nil) }
precondition(PublicRelease(tag_name:"v2.1.0",draft:false,prerelease:false).isNewer(than:"2.0.0") == true)
precondition(PublicRelease(tag_name:"v2.0.0",draft:false,prerelease:false).isNewer(than:"2.0.0") == false)
precondition(PublicRelease(tag_name:"v3.0.0",draft:false,prerelease:true).isNewer(than:"2.0.0") == nil)
print("GitHub repository validation and release version comparison: PASS")

// v2.1.0: new lighting and preference features.
precondition(isNightHour(23,start:23,end:7) && isNightHour(3,start:23,end:7) && !isNightHour(7,start:23,end:7))
precondition(isNightHour(12,start:9,end:18) && !isNightHour(18,start:9,end:18) && !isNightHour(12,start:12,end:12))
precondition(countdownLevel(remaining:60,length:60)==1 && countdownLevel(remaining:0,length:60)==0.05)
for kind in [PatternKind.lighthouse,.echo,.candlelight,.ripple,.slowFade,.twinWave] { for i in 0...100 { precondition((0...1).contains(kind.sample(Double(i)/100))) } }
var tune=MusicTuning(); tune.band = .mid; tune.mid = 2
let bands=MusicFeatures(adaptive:0.1,bass:0.2,mid:0.3,treble:0.4)
precondition(abs(tune.response(bands,style:.ambient)-0.6)<0.0001)
var delay=MusicDelayBuffer(); precondition(delay.sample(time:0,value:0.8,delay:0.25)==0); precondition(delay.sample(time:0.3,value:0.2,delay:0.25)==0.8)
let prefs210=PreferenceArchive(numbers:["brightness":0.5],strings:["mode":"Countdown"],switches:["followScreenBrightness":true],pro:ProPreferences(),presets:[])
precondition(prefs210.valid)
let restored210=try! JSONDecoder().decode(PreferenceArchive.self,from:JSONEncoder().encode(prefs210)); precondition(restored210.valid)
var invalid210=prefs210; invalid210.numbers["brightness"]=2; precondition(!invalid210.valid); invalid210=prefs210; invalid210.strings["mode"]="Smart"; precondition(!invalid210.valid)
print("v2.1.0 night scheduling, countdown, patterns, band tuning, delay, and preferences: PASS")

// v2.1.1: exact release navigation and uploaded DMG detection.
let updateRepo = GitHubRepository("owner/LogoGlow")!
precondition(updateRepo.releaseURL(tag:"v2.1.2")?.absoluteString == "https://github.com/owner/LogoGlow/releases/tag/v2.1.2")
precondition(updateRepo.releaseURL(tag:"../other") == nil)
let sampleRelease = try! JSONDecoder().decode(PublicRelease.self, from: Data("""
{"tag_name":"v2.1.2","draft":false,"prerelease":false,"assets":[{"name":"LogoGlow-2.1.2-arm64.dmg","state":"uploaded","size":1234}]}
""".utf8))
precondition(sampleRelease.hasDMG && sampleRelease.isNewer(than:"2.1.1") == true)
precondition(!PublicRelease(tag_name:"v2.1.2",draft:false,prerelease:false).hasDMG)
for asset in [ReleaseAsset(name:"file.dmg.sha256",state:"uploaded",size:10),ReleaseAsset(name:"file.dmg",state:"new",size:10),ReleaseAsset(name:"file.dmg",state:"uploaded",size:0)] { precondition(!asset.isDMG) }
print("DMG asset and exact release URL: PASS")

// v2.1.2: second-accurate durations with backwards-compatible storage.
let oldCountdown = CountdownDuration(savedMinutes:120)
precondition(oldCountdown.hours == 2 && oldCountdown.minutes == 0 && oldCountdown.seconds == 0)
var duration212 = CountdownDuration(savedMinutes:0)
precondition(duration212.totalSeconds == 0)
duration212.hours=1; duration212.minutes=2; duration212.seconds=3
precondition(duration212.totalSeconds == 3723)
precondition(CountdownDuration(savedMinutes:Double(duration212.totalSeconds)/60) == duration212)
precondition(CountdownDuration(savedMinutes:1.0/60).totalSeconds == 1)
precondition(CountdownDuration(savedMinutes:Double.infinity).totalSeconds == 0)
precondition(CountdownDuration(savedMinutes:99999).totalSeconds == 86399)
precondition(CountdownDuration.clock(remaining:3722.01) == "01:02:03")
precondition(CountdownDuration.clock(remaining:0) == "00:00:00")
var durationPreferences=ProPreferences()
durationPreferences.countdownMinutes=Double(duration212.totalSeconds)/60
precondition(durationPreferences.valid)
let durationJSON=try! JSONEncoder().encode(durationPreferences)
precondition((try! JSONDecoder().decode(ProPreferences.self,from:durationJSON)).countdownDuration == duration212)
durationPreferences.countdownMinutes=0
precondition(durationPreferences.valid)
durationPreferences.countdownMinutes=1440
precondition(!durationPreferences.valid)
print("v2.1.2 countdown units, limits, clock and preference compatibility: PASS")

// v2.1.3: select the highest eligible uploaded DMG independently of API ordering.
let goodDMG213 = ReleaseAsset(name:"LogoGlow-arm64.dmg", state:"uploaded", size:123)
let older213 = PublicRelease(tag_name:"v2.1.2",draft:false,prerelease:false,assets:[goodDMG213])
let newer213 = PublicRelease(tag_name:"v2.1.4",draft:false,prerelease:false,assets:[goodDMG213])
let missing213 = PublicRelease(tag_name:"v2.1.5",draft:false,prerelease:false)
let pre213 = PublicRelease(tag_name:"v2.2.0",draft:false,prerelease:true,assets:[goodDMG213])
let draft213 = PublicRelease(tag_name:"v9.0.0",draft:true,prerelease:false,assets:[goodDMG213])
let bad213 = PublicRelease(tag_name:"nightly",draft:false,prerelease:false,assets:[goodDMG213])
let all213 = [missing213,older213,draft213,pre213,bad213,newer213]
precondition(ReleaseSelection(releases:all213,current:"2.1.3").available?.tag_name == "v2.1.4")
precondition(ReleaseSelection(releases:all213,current:"2.1.4").available == nil)
precondition(ReleaseSelection(releases:[pre213],current:"2.1.3").status.contains("stable releases"))
precondition(ReleaseSelection(releases:[missing213],current:"2.1.3").status.contains("no uploaded DMG"))
precondition(ReleaseSelection(releases:[newer213],current:"2.1.4").available == nil)
precondition(ReleaseSelection(releases:[],current:"2.1.3").status.contains("No published"))
precondition(updateHTTPError(403,rateRemaining:"0").contains("rate limit"))
precondition(updateHTTPError(404,rateRemaining:nil).contains("public"))
precondition(updateRepo.listURL.absoluteString == "https://api.github.com/repos/owner/LogoGlow/releases?per_page=100")
print("v2.1.3 release selection and diagnostics: PASS")

for mode in ["Breathe","Music","Pattern","Focus","Countdown","Notifications","Morse Code","Battery","Charging","Heartbeat","Mic"] { precondition(hasLightingEditor(mode)) }
for mode in ["Performance","Progress","Meeting","Steady","Off"] { precondition(!hasLightingEditor(mode)) }
precondition(ReleaseSelection(releases:[pre213,draft213],current:"2.1.3").available == nil)
print("v2.1.5 stable-only updates and editor eligibility: PASS")

// v2.2.0 menu order, persistence, legacy prefs and restart policy.
var customMenu=MainMenuLayout()
customMenu.move("Music",by:-1)
precondition(customMenu.order.firstIndex(of:"Music")! < customMenu.order.firstIndex(of:"Heartbeat")!)
customMenu.setVisible("Performance",false)
precondition(!customMenu.visible.contains("Performance"))
let malformedMenu=MainMenuLayout(order:["Music","Music","Unrecognized"],hidden:["Music","Unrecognized"])
precondition(malformedMenu.normalized.order.count==MainMenuLayout.standard.count)
precondition(malformedMenu.normalized.order.first=="Music" && malformedMenu.normalized.hidden==["Music"])
var menuPrefs=ProPreferences(); menuPrefs.mainMenu=customMenu; menuPrefs.livePreview=false
let menuData=try! JSONEncoder().encode(menuPrefs)
let decodedMenu=try! JSONDecoder().decode(ProPreferences.self,from:menuData)
precondition(decodedMenu.mainMenu==customMenu && decodedMenu.livePreview==false && decodedMenu.valid)
var oldPrefs=try! JSONSerialization.jsonObject(with:menuData) as! [String:Any]
oldPrefs.removeValue(forKey:"mainMenu"); oldPrefs.removeValue(forKey:"livePreview")
let decodedOld=try! JSONDecoder().decode(ProPreferences.self,from:JSONSerialization.data(withJSONObject:oldPrefs))
precondition(decodedOld.mainMenu==nil && decodedOld.livePreview==nil && decodedOld.valid)
for mode in ["Off","Steady","Music","Mic","Breathe","Pattern","Countdown","Focus"] { precondition(restoredLightingMode(mode,repeatingMorse:false)==mode) }
precondition(restoredLightingMode("Morse Code",repeatingMorse:false)=="Steady")
precondition(restoredLightingMode("Morse Code",repeatingMorse:true)=="Morse Code")
precondition(restoredLightingMode("Smart",repeatingMorse:false)=="Steady")
precondition(restoredLightingMode("Unknown",repeatingMorse:false)=="Steady")
let release220=PublicRelease(tag_name:"v2.2.0",draft:false,prerelease:false,assets:[goodDMG213],body:"## Changes\n- New feature")
precondition(ReleaseSelection(releases:[release220],current:"2.1.5").available?.notes=="## Changes\n- New feature")
precondition(ReleaseSelection(releases:[release220],current:"2.2.0").available==nil)
let noNotes220=try! JSONDecoder().decode(PublicRelease.self,from:Data("{\"tag_name\":\"v2.2.0\",\"draft\":false,\"prerelease\":false,\"assets\":[]}".utf8))
precondition(noNotes220.notes.isEmpty)
let tooLongNotes=PublicRelease(tag_name:"v2.2.0",draft:false,prerelease:false,body:String(repeating:"a",count:13000))
precondition(tooLongNotes.notes.count==12000)
print("v2.2.0 menu, backwards compatibility, restoration and release notes: PASS")

// v2.2.1 drag insertion in either direction, preferences and multilingual guide search.
var draggedMenu=MainMenuLayout()
draggedMenu.setVisible("Music",false)
precondition(draggedMenu.move("Music",relativeTo:"Follow Screen Brightness",after:false))
precondition(draggedMenu.order.first=="Music" && draggedMenu.hidden.contains("Music"))
precondition(draggedMenu.move("Music",relativeTo:"Countdown",after:true))
precondition(draggedMenu.order.last=="Music")
precondition(draggedMenu.move("Music",relativeTo:"Battery",after:true))
precondition(draggedMenu.order[draggedMenu.order.firstIndex(of:"Battery")!+1]=="Music")
let unchangedDrag=draggedMenu
precondition(!draggedMenu.move("Music",relativeTo:"Music",after:false))
precondition(!draggedMenu.move("Unknown",relativeTo:"Battery",after:true))
precondition(!draggedMenu.move("Battery",relativeTo:"Unknown",after:false))
precondition(draggedMenu==unchangedDrag && Set(draggedMenu.order)==Set(MainMenuLayout.standard))
var compactPrefs=ProPreferences(); compactPrefs.mainMenu=draggedMenu; compactPrefs.menuDensity = .compact
let compactData=try! JSONEncoder().encode(compactPrefs)
let compactDecoded=try! JSONDecoder().decode(ProPreferences.self,from:compactData)
precondition(compactDecoded.menuDensity == .compact && compactDecoded.mainMenu==draggedMenu && compactDecoded.valid)
var oldDensity=try! JSONSerialization.jsonObject(with:compactData) as! [String:Any]
oldDensity.removeValue(forKey:"menuDensity")
let decodedDensity=try! JSONDecoder().decode(ProPreferences.self,from:JSONSerialization.data(withJSONObject:oldDensity))
precondition(decodedDensity.menuDensity==nil && (decodedDensity.menuDensity ?? .full) == .full && decodedDensity.mainMenu==draggedMenu)
let searchFields=["Countdown","Activity","Select hours, minutes and seconds.","倒數計時","選擇小時、分鐘和秒。","倒计时","选择小时、分钟和秒。"]
for query in ["COUNTDOWN","hours seconds","activity countdown","倒數","倒计时","分鐘","分钟","ＣＯＵＮＴＤＯＷＮ","   "] { precondition(guideSearchMatches(query,fields:searchFields),query) }
precondition(!guideSearchMatches("Music",fields:searchFields))
precondition(!guideSearchMatches("countdown battery",fields:searchFields))
print("v2.2.1 drag insertion, layout persistence and multilingual search: PASS")

let updateRepo222 = GitHubRepository("JarvisLam-LemonCEO/LogoGlow")!
precondition(updateRepo222.manifestURL.absoluteString == "https://github.com/JarvisLam-LemonCEO/LogoGlow/releases/latest/download/LogoGlow-update.json")
let manifest222 = Data(#"{"schema":1,"tag":"v2.2.3","prerelease":false,"dmg":"LogoGlow-2.2.3-arm64.dmg","size":120,"notes":"New version"}"#.utf8)
let decoded222 = ReleaseManifest.decode(manifest222)!
precondition(ReleaseSelection(releases:[decoded222], current:"2.2.2").available?.notes == "New version")
precondition(ReleaseSelection(releases:[decoded222], current:"2.2.3").available == nil)
let text222 = String(data:manifest222,encoding:.utf8)!
for invalid in [text222.replacingOccurrences(of:"false",with:"true"), text222.replacingOccurrences(of:"120",with:"0"), text222.replacingOccurrences(of:"2.2.3-arm64",with:"2.2.2-arm64"), text222.replacingOccurrences(of:".dmg",with:".dmg.sha256"), "{}"] {
    precondition(ReleaseManifest.decode(Data(invalid.utf8)) == nil)
}
let now222 = Date(timeIntervalSince1970:1000)
precondition(updateRetryDeadline(code:403,remaining:"0",reset:"4600",retryAfter:nil,now:now222)?.timeIntervalSince1970 == 4600)
precondition(updateRetryDeadline(code:429,remaining:nil,reset:nil,retryAfter:"120",now:now222)?.timeIntervalSince1970 == 1120)
precondition(updateRetryDeadline(code:403,remaining:nil,reset:nil,retryAfter:nil,now:now222)?.timeIntervalSince1970 == 1060)
precondition(updateRetryDeadline(code:404,remaining:nil,reset:nil,retryAfter:nil,now:now222) == nil)
print("Release manifest and API retry deadline tests passed.")

// v2.2.4 separate compact settings and strict slot limit.
let defaultCompact = MainMenuLayout.compactDefault
precondition(defaultCompact.visible == ["Follow Screen Brightness", "Battery", "Charging", "Breathe", "Music", "Pattern"])
var six = defaultCompact
precondition(!six.setCompactVisible("Countdown", true) && six == defaultCompact)
precondition(six.setCompactVisible("Battery", false) && six.visible.count == 5)
precondition(six.setCompactVisible("Countdown", true) && six.visible.count == 6)
precondition(six.move("Countdown", relativeTo: "Music", after: false))
precondition(six.visible.firstIndex(of: "Countdown")! + 1 == six.visible.firstIndex(of: "Music")!)
precondition(six.visible.count == 6 && !six.visible.contains("Battery"))
precondition(!six.setCompactVisible("Unknown", true))
var separate = ProPreferences(); separate.mainMenu = draggedMenu; separate.compactMenu = six; separate.menuDensity = .compact
let roundTrip224 = try! JSONDecoder().decode(ProPreferences.self, from: JSONEncoder().encode(separate))
precondition(roundTrip224.valid && roundTrip224.mainMenu == draggedMenu && roundTrip224.compactMenu == six)
precondition(decodedDensity.compactMenu == nil && defaultCompact.visible.count == 6)
precondition(MainMenuLayout().limited(to: 6).visible.count == 6)
precondition(malformedMenu.limited(to: 6).visible.count == 6)
for name in six.visible { precondition(six.setCompactVisible(name, false)) }
precondition(six.visible.isEmpty && six.order.count == MainMenuLayout.standard.count)
precondition(six.setCompactVisible("Sleep Light", true) && six.visible == ["Sleep Light"])
print("v2.2.4 independent compact menu, six-slot limit, drag and persistence: PASS")

// v2.2.5 live hover movement: cross the target's prior slot in either direction.
var liveFull = MainMenuLayout()
liveFull.setVisible("Music", false)
precondition(liveFull.moveAcross("Music", target: "Heartbeat") == .up)
precondition(liveFull.order.firstIndex(of: "Music")! + 1 == liveFull.order.firstIndex(of: "Heartbeat")!)
precondition(liveFull.moveAcross("Music", target: "Countdown") == .down)
precondition(liveFull.order.last == "Music")
precondition(liveFull.moveAcross("Music", target: "Follow Screen Brightness") == .up)
precondition(liveFull.order.first == "Music" && liveFull.hidden.contains("Music"))
let beforeSelf = liveFull
precondition(liveFull.moveAcross("Music", target: "Music") == nil && liveFull == beforeSelf)
precondition(liveFull.moveAcross("Music", target: "Unknown") == nil && liveFull == beforeSelf)
var liveCompact = MainMenuLayout.compactDefault
let originalCompactVisibility = Set(liveCompact.visible)
precondition(liveCompact.moveAcross("Pattern", target: "Battery") == .up)
precondition(liveCompact.visible[1] == "Pattern")
precondition(liveCompact.moveAcross("Pattern", target: "Music") == .down)
precondition(liveCompact.visible.last == "Pattern")
precondition(Set(liveCompact.visible) == originalCompactVisibility && liveCompact.visible.count == 6)
precondition(liveFull == beforeSelf)
print("v2.2.5 live drag direction, first/last, visibility and layout independence: PASS")

// v2.2.6 direct pointer tracking: stable origin, slot thresholds, reversal and commit.
let initial226 = MainMenuLayout.compactDefault
var mouse226 = MenuDragSession(source:"Music",order:initial226.order)!
let pitch226 = MenuDragSession.rowPitch
precondition(mouse226.targetIndex == 4 && mouse226.committed(to:initial226) == nil)
mouse226.update(delta:-pitch226*0.49)
precondition(mouse226.targetIndex == 4 && mouse226.sourceY < 4*pitch226)
mouse226.update(delta:-pitch226*0.51)
precondition(mouse226.targetIndex == 3 && mouse226.direction == .up && mouse226.previewOrder[3] == "Music")
precondition(mouse226.y(for:"Breathe") == 4*pitch226)
mouse226.update(delta:pitch226*0.8)
precondition(mouse226.targetIndex == 5 && mouse226.direction == .down && mouse226.previewOrder[5] == "Music")
mouse226.update(delta:-10000)
precondition(mouse226.previewOrder.first == "Music" && mouse226.sourceY == 0)
mouse226.update(delta:10000)
precondition(mouse226.previewOrder.last == "Music" && mouse226.sourceY == Double(initial226.order.count-1)*pitch226)
let end226=mouse226
mouse226.update(delta:.nan)
precondition(mouse226 == end226)
let saved226=mouse226.committed(to:initial226)!
precondition(saved226.order.last == "Music" && Set(saved226.visible) == Set(initial226.visible) && saved226.visible.count == 6)
precondition(initial226.order[4] == "Music")
var changed226=initial226; changed226.move("Music",by:-1)
precondition(mouse226.committed(to:changed226) == nil)
mouse226.update(delta:0)
precondition(mouse226.previewOrder == initial226.order && mouse226.committed(to:initial226) == nil)
var full226=MainMenuLayout(); full226.setVisible("Music",false)
var fullMouse226=MenuDragSession(source:"Music",order:full226.order)!
fullMouse226.update(delta:-pitch226*2)
precondition(fullMouse226.committed(to:full226)!.hidden.contains("Music"))
precondition(MenuDragSession(source:"Unknown",order:full226.order)==nil)
precondition(MenuDragSession(source:"Music",order:["Music","Music"])==nil)
print("v2.2.6 fixed-coordinate pointer tracking, reversal, commit and visibility: PASS")

// v2.2.7: preserve every original slider's increments and bounds without native tick marks.
for (range, step) in [(3.0...10.0, 0.5), (0.1...1.0, 0.05), (0.60...1.50, 0.05), (0.0...2.0, 0.05), (0.0...0.5, 0.025), (0.02...1.0, 0.01), (2.0...10.0, 0.5), (2.0...15.0, 0.5), (0.05...1.0, 0.05), (2.0...20.0, 1.0)] {
    precondition(quantizedSliderValue(range.lowerBound - 1, in: range, step: step) == range.lowerBound)
    precondition(quantizedSliderValue(range.upperBound + 1, in: range, step: step) == range.upperBound)
    precondition(quantizedSliderValue(.nan, in: range, step: step) == range.lowerBound)
    for i in 0...1000 {
        let raw = range.lowerBound + (range.upperBound - range.lowerBound) * Double(i) / 1000
        let result = quantizedSliderValue(raw, in: range, step: step)
        precondition(range.contains(result))
        precondition(abs(result - raw) <= step / 2 + 1e-9)
        precondition(abs(quantizedSliderValue(result, in: range, step: step) - result) < 1e-9)
    }
}
print("v2.2.7 tick-free slider increments and bounds: PASS")

// v2.3.0 effect upgrades and backward-compatible preferences.
precondition(PatternKind.allCases.filter { $0 != .steady }.count == 25)
for kind in PatternKind.allCases { for i in -100...1000 { precondition((0...1).contains(kind.sample(Double(i)/200))) } }
var upgrades = ModeUpgrades()
precondition(upgrades.valid)
upgrades.batteryEmpty=0.1; upgrades.batteryHalf=0.3; upgrades.batteryFull=0.9
precondition(abs(upgrades.batteryLevel(0.25)-0.2)<1e-9 && abs(upgrades.batteryLevel(0.75)-0.6)<1e-9)
upgrades.micGate=0.1; upgrades.micGain=2
precondition(upgrades.micLevel(0.05)==0 && upgrades.micLevel(1)==1)
upgrades.inhale=2; upgrades.hold=1; upgrades.exhale=3
precondition(upgrades.breathLevel(0)==0 && abs(upgrades.breathLevel(1)-0.5)<1e-9 && upgrades.breathLevel(2.5)==1 && upgrades.breathLevel(6)==0)
for rhythm in HeartRhythm.allCases { upgrades.heartRhythm=rhythm; for i in 0...500 { precondition((0...1).contains(upgrades.heartLevel(Double(i)/100))) } }
upgrades.chargingPattern = .ocean; upgrades.chargedPattern = .aurora
precondition(upgrades.chargeKind(charging:true,fullyCharged:false) == .ocean && upgrades.chargeKind(charging:false,fullyCharged:true) == .aurora && upgrades.chargeKind(charging:false,fullyCharged:false) == .steady)
precondition(upgrades.nextFocusStage(.work,completed:1) == .short && upgrades.nextFocusStage(.work,completed:4) == .long && upgrades.nextFocusStage(.long,completed:4) == .work)
upgrades.unlockPattern = .firefly
precondition(upgrades.welcomeKind(.unlock,fallback:.breathe) == .firefly && upgrades.welcomeKind(.lid,fallback:.breathe) == .breathe)
upgrades.countdownPresets=[TimerPreset(name:"Tea",seconds:180,kind:.zen)]
var upgradedPrefs=ProPreferences(); upgradedPrefs.upgrades=upgrades
let upgradedRoundTrip=try! JSONDecoder().decode(ProPreferences.self,from:JSONEncoder().encode(upgradedPrefs))
precondition(upgradedRoundTrip.valid && upgradedRoundTrip.upgrades.countdownPresets[0].seconds==180)
let legacyUpgradePrefs=try! JSONDecoder().decode(ProPreferences.self,from:JSONEncoder().encode(ProPreferences()))
precondition(legacyUpgradePrefs.modeUpgrades==nil && legacyUpgradePrefs.upgrades.valid)
var unsafeUpgrade=upgrades; unsafeUpgrade.sleepLevel=0.46; precondition(!unsafeUpgrade.valid)
let tone=(0..<512).map { Float(0.5*sin(2 * Double.pi * 1000 * Double($0)/48000)) }
var fft=SpectrumFFT(); tone.withUnsafeBufferPointer { fft.append($0.baseAddress!,count:$0.count) }; fft.analyze(rate:48000)
precondition(fft.bars.count==16 && fft.bars.allSatisfy { (0...1).contains($0) })
let strongest=fft.bars.enumerated().max { $0.element<$1.element }!.offset
precondition((6...8).contains(strongest) && fft.bars[strongest]>0.5)
print("v2.3.0 patterns, FFT, mode settings, safety and legacy preferences: PASS")
precondition(PatternKind.notificationChoices.count == 14 && !PatternKind.notificationChoices.contains(.aurora))
