import Foundation

enum MusicStyle: String, CaseIterable, Identifiable { case adaptive="Adaptive", bass="Bass", rhythm="Rhythm", ambient="Ambient", drop="Drop"; var id: String { rawValue } }
struct MusicFeatures {
    var adaptive=0.0, bass=0.0, rhythm=0.0, ambient=0.0, drop=0.0, mid=0.0, treble=0.0, bpm=0.0
    var spectrum=[Double](repeating:0,count:16)
    func level(_ style: MusicStyle) -> Double { switch style { case .adaptive: return adaptive; case .bass: return bass; case .rhythm: return rhythm; case .ambient: return ambient; case .drop: return drop } }
}
// Local, adaptive low-frequency onset detector. Only scalar features are retained.
struct BeatDetector {
    private var fft=SpectrumFFT(), fftTime = -100.0, fluxBaseline=0.01
    private var midFilter=0.0, midBaseline=0.01, trebleBaseline=0.01, beatCount=0
    private var low = 0.0, sub = 0.0, fast = 0.0, slow = 0.0, previous = 0.0
    private var lastBeat = -100.0, lastDrop = -100.0, buildup = 0.0
    private var pulse = 0.0, drop = 0.0
    private var lastTime: Double? = nil
    private(set) var features=MusicFeatures()
    private var ambient=0.0, rmsBaseline=0.02, tempo=0.5
    mutating func process(_ samples: UnsafePointer<Float>, count: Int, rate: Double, time: Double) -> Double {
        guard count > 0, rate > 0 else { return 0 }
        fft.append(samples,count:count)
        let fresh=time-fftTime>=0.06
        if fresh { fft.analyze(rate:rate); fftTime=time }
        let fluxOnset=fresh && fft.flux>max(0.015,fluxBaseline*1.8)
        if fresh { fluxBaseline=0.93*fluxBaseline+0.07*fft.flux }
        let a = 1-exp(-2*Double.pi*150/rate), b = 1-exp(-2*Double.pi*30/rate)
        let c = 1-exp(-2*Double.pi*2500/rate)
        var energy = 0.0, total = 0.0, midEnergy=0.0, highEnergy=0.0
        for i in 0..<count {
            let x = Double(samples[i]); guard x.isFinite else { continue }
            low += a*(x-low); sub += b*(x-sub)
            midFilter += c*(x-midFilter)
            midEnergy += pow(midFilter-low,2); highEnergy += pow(x-midFilter,2)
            energy += (low-sub)*(low-sub); total += x*x
        }
        let bass = sqrt(energy/Double(count)), rms = sqrt(total/Double(count))
        let dt = min(0.2,max(0.005,lastTime.map {time-$0} ?? Double(count)/rate)); lastTime = time
        let baseline = max(0.006, slow)
        fast += (bass-fast)*(1-exp(-dt/0.08))
        slow += (bass-slow)*(1-exp(-dt/2.5))
        let onset = bass > 0.009 && bass > baseline*1.42 && (bass > previous*1.12 || fluxOnset) && time-lastBeat > 0.28
        if onset { let interval=time-lastBeat; if interval>=0.28 && interval<=1.2 { beatCount += 1; tempo=0.75*tempo+0.25*interval }; pulse = min(1,0.55+0.22*bass/baseline); lastBeat = time }
        if fast > baseline*1.12 && rms > 0.008 { buildup = min(1,buildup+dt/2.5) }
        else { buildup *= exp(-dt/2) }
        if onset && buildup > 0.28 && bass > baseline*2.1 && time-lastDrop > 2.5 { drop = 1; lastDrop = time; buildup = 0 }
        pulse *= exp(-dt/0.20); drop *= exp(-dt/0.42); previous = bass
        rmsBaseline += (rms-rmsBaseline)*(1-exp(-dt/3))
        ambient += (min(1,rms/max(0.012,rmsBaseline)*0.55)-ambient)*(1-exp(-dt/0.3))
        if rms < 0.001 { features=MusicFeatures(); return 0 }
        let body = min(0.55, 0.30*fast/baseline) + 0.20*buildup
        let result=min(1,max(body,pulse,drop))
        let rhythm = time-lastBeat < tempo*2 ? exp(-pow((time-lastBeat).truncatingRemainder(dividingBy:tempo)/0.13,2)) : 0
        let midRMS=sqrt(midEnergy/Double(count)), highRMS=sqrt(highEnergy/Double(count))
        midBaseline += (midRMS-midBaseline)*(1-exp(-dt/2)); trebleBaseline += (highRMS-trebleBaseline)*(1-exp(-dt/2))
        features=MusicFeatures(adaptive:result,bass:clamp(fast/max(0.006,baseline)*0.55),rhythm:clamp(max(pulse,rhythm*0.8)),ambient:clamp(ambient),drop:clamp(max(drop,0.12*buildup)),mid:clamp(midRMS/max(0.005,midBaseline)*0.5),treble:clamp(highRMS/max(0.005,trebleBaseline)*0.5),bpm:beatCount>=3 && time-lastBeat<3 ? 60/tempo : 0)
        features.spectrum=fft.bars
        return result
    }
}

// A successfully opened audio device is not proof of permission or signal.
struct MusicSignalHealth {
    var buffers: UInt64
    var callbackAge: Double
    var signalAge: Double
    var peak: Double
    enum State: Equatable { case waiting, noCallbacks, silent, receiving }
    func state(elapsed: Double) -> State {
        if buffers == 0 || callbackAge > 3 { return elapsed < 5 ? .waiting : .noCallbacks }
        if signalAge > 3 { return elapsed < 5 ? .waiting : .silent }
        return .receiving
    }
}
