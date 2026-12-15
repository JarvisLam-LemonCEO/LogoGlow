import Foundation

struct BreathTiming: Codable {
    var inhale: Double, hold: Double, exhale: Double
    var valid: Bool { (1...10).contains(inhale) && (0...10).contains(hold) && (1...10).contains(exhale) }
}
struct TimerPreset: Codable, Identifiable {
    var id = UUID()
    var name: String
    var seconds: Int
    var kind: PatternKind
    var valid: Bool { !name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty && name.count <= 80 && (1...86399).contains(seconds) }
}
enum HeartRhythm: String, Codable, CaseIterable { case double = "Double pulse", single = "Single pulse", triple = "Triple Beat" }
enum WelcomeEvent: String, Codable, CaseIterable { case startup = "Startup", unlock = "Unlock", lid = "Lid opening" }
enum FocusStage: String, CaseIterable { case work = "Work session", short = "Short break", long = "Long break" }
struct ModeUpgrades: Codable {
    var micGate = 0.03, micGain = 1.0, micResponse = 0.25
    var heartBPM = 60.0, heartIntensity = 0.9, heartRhythm = HeartRhythm.double
    var inhale = 2.5, hold = 0.0, exhale = 2.5
    var batteryEmpty = 0.0, batteryHalf = 0.5, batteryFull = 1.0
    var chargingPattern = PatternKind.breathe, chargedPattern = PatternKind.steady
    var sleepLevel = 0.45, sleepCycle = 5.0
    var pomodoro = false, shortBreak = 5.0, longBreak = 15.0, workCount = 4.0
    var countdownPresets: [TimerPreset] = []
    var unlockPattern: PatternKind? = nil, lidPattern: PatternKind? = nil
    var valid: Bool {
        (0...0.5).contains(micGate) && (0.1...3).contains(micGain) && (0.1...1).contains(micResponse) && (30...120).contains(heartBPM) && (0...1).contains(heartIntensity) && [inhale,exhale].allSatisfy { (1...10).contains($0) } && (0...10).contains(hold) && [batteryEmpty,batteryHalf,batteryFull].allSatisfy { (0...1).contains($0) } && (0.05...0.45).contains(sleepLevel) && (3...15).contains(sleepCycle) && [shortBreak,longBreak].allSatisfy { (1...60).contains($0) } && (2...8).contains(workCount) && countdownPresets.count <= 50 && countdownPresets.allSatisfy(\.valid)
    }
    func batteryLevel(_ fraction: Double) -> Double {
        let f=clamp(fraction); return f <= 0.5 ? batteryEmpty+(batteryHalf-batteryEmpty)*f*2 : batteryHalf+(batteryFull-batteryHalf)*(f-0.5)*2
    }
    func micLevel(_ input: Double) -> Double { clamp(max(0,clamp(input)-micGate)/max(0.01,1-micGate)*micGain) }
    func heartLevel(_ time: Double) -> Double {
        let kind: PatternKind = heartRhythm == .double ? .heartbeat : heartRhythm == .single ? .singlePulse : .tripleBeat
        let pulses = heartRhythm == .single ? 1.0 : heartRhythm == .double ? 2.0 : 3.0
        return 1-heartIntensity+heartIntensity*kind.sample(time*heartBPM/(60*pulses))
    }
    func breathLevel(_ elapsed: Double) -> Double {
        let cycle=inhale+hold+exhale; let p=max(0,elapsed).truncatingRemainder(dividingBy:cycle)
        if p < inhale { return (1-cos(.pi*max(0,p)/inhale))/2 }
        if p < inhale+hold { return 1 }
        return (1+cos(.pi*(p-inhale-hold)/exhale))/2
    }
    func chargeKind(charging: Bool, fullyCharged: Bool) -> PatternKind { charging ? chargingPattern : fullyCharged ? chargedPattern : .steady }
    func nextFocusStage(_ stage: FocusStage, completed: Int) -> FocusStage { stage == .work ? (completed % max(2,Int(workCount)) == 0 ? .long : .short) : .work }
    func welcomeKind(_ event: WelcomeEvent, fallback: PatternKind) -> PatternKind { switch event { case .startup: return fallback; case .unlock: return unlockPattern ?? fallback; case .lid: return lidPattern ?? fallback } }
}
// Radix-2 FFT with Hann window; keep only normalized frequency-bin magnitudes.
struct SpectrumFFT {
    static let size=512
    private var samples=[Double](repeating:0,count:size)
    private var cursor=0, filled=0
    private var previous=[Double](repeating:0,count:size/2)
    private(set) var bars=[Double](repeating:0,count:16)
    private(set) var flux=0.0
    mutating func append(_ input: UnsafePointer<Float>, count: Int) {
        for i in 0..<count { let x=Double(input[i]); samples[cursor]=x.isFinite ? x : 0; cursor=(cursor+1)%Self.size; filled=min(Self.size,filled+1) }
    }
    mutating func analyze(rate: Double) {
        let n=Self.size; guard filled==n,rate.isFinite,rate>0 else { return }
        var re=[Double](repeating:0,count:n), im=re
        for i in 0..<n { re[i]=samples[(cursor+i)%n]*(0.5-0.5*cos(2 * .pi * Double(i)/Double(n-1))) }
        var j=0
        for i in 1..<n { var bit=n>>1; while j & bit != 0 { j ^= bit; bit >>= 1 }; j ^= bit; if i<j { re.swapAt(i,j) } }
        var length=2
        while length<=n { let angle = -2 * Double.pi / Double(length); for start in stride(from:0,to:n,by:length) { for k in 0..<(length/2) { let a=start+k,b=a+length/2; let c=cos(angle*Double(k)),s=sin(angle*Double(k)); let r=re[b]*c-im[b]*s, q=re[b]*s+im[b]*c; re[b]=re[a]-r; im[b]=im[a]-q; re[a]+=r; im[a]+=q } }; length *= 2 }
        var bands=[Double](repeating:0,count:16); var positive=0.0
        for k in 1..<(n/2) { let magnitude=hypot(re[k],im[k])*4/Double(n); positive += max(0,magnitude-previous[k]); previous[k]=magnitude; let hz=Double(k)*rate/Double(n); let index=min(15,max(0,Int(log2(max(1,hz/80))*2))); bands[index]=max(bands[index],clamp(log1p(magnitude*30)/log(31))) }
        bars=zip(bars,bands).map { max($0*0.7,$1) }; flux=positive
    }
}
