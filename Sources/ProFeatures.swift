import Foundation

enum SilenceBehavior: String, Codable, CaseIterable { case off = "Off", dim = "Dim", steady = "Steady" }
enum FrequencyBand: String, Codable, CaseIterable { case full = "Full spectrum", bass = "Bass", mid = "Midrange", treble = "Treble" }
enum MenuSymbol: String, Codable, CaseIterable { case bulb = "Lightbulb", led = "LED", apple = "Apple", sun = "Sun", moon = "Moon"
    var symbol: String { switch self { case .bulb: return "lightbulb.fill"; case .led: return "lightbulb.led.fill"; case .apple: return "apple.logo"; case .sun: return "sun.max.fill"; case .moon: return "moon.fill" } }
}
enum AppLanguage: String, Codable, CaseIterable { case system = "System", english = "English", traditional = "繁體中文", simplified = "简体中文" }
enum ShortcutKey: String, Codable, CaseIterable { case l = "L", g = "G", b = "B", p = "P", k = "K"
    var code: UInt32 { switch self { case .l: return 37; case .g: return 5; case .b: return 11; case .p: return 35; case .k: return 40 } }
}
struct MusicTuning: Codable, Equatable {
    var bass = 1.0, mid = 1.0, treble = 1.0, sensitivity = 1.0, delay = 0.0
    var band = FrequencyBand.full, silence = SilenceBehavior.dim
    var beatSync = true
    var valid: Bool { [bass,mid,treble,sensitivity].allSatisfy { (0...2).contains($0) } && (0...0.5).contains(delay) }
    func response(_ f: MusicFeatures, style: MusicStyle) -> Double {
        let b=clamp(f.bass*bass), m=clamp(f.mid*mid), h=clamp(f.treble*treble)
        let bandLevel: Double
        switch band { case .bass: bandLevel=b; case .mid: bandLevel=m; case .treble: bandLevel=h; case .full: bandLevel=max(b,m,h) }
        let gain=(bass+mid+treble)/3
        let effect=band == .full ? (beatSync ? max(clamp(f.level(style)*gain),bandLevel*0.65) : bandLevel) : bandLevel
        return clamp(effect*sensitivity)
    }
}
struct MusicPreset: Codable, Identifiable { var id=UUID(); var name: String; var tuning: MusicTuning; var style: String; var intensity: Double
    var valid: Bool { !name.isEmpty && name.count<=80 && tuning.valid && MusicStyle(rawValue:style) != nil && (0.1...1).contains(intensity) }
}
// Stable untranslated identifiers; optional storage keeps older preference files decodable.
enum MenuMoveDirection: Equatable { case up, down }
struct MainMenuLayout: Codable, Equatable {
    static let standard = ["Follow Screen Brightness", "Battery", "Charging", "Lit with Lid Closed", "Sleep Light", "Night Mode", "Welcome Light", "Lock Light", "Breathe", "Heartbeat", "Music", "Mic", "Pattern", "Morse Code", "Performance", "Focus", "Progress", "Meeting", "Notifications", "Countdown"]
    static let compactLimit = 6
    static var compactDefault: MainMenuLayout {
        let selected = ["Follow Screen Brightness", "Battery", "Charging", "Breathe", "Music", "Pattern"]
        return MainMenuLayout(order: selected + standard.filter { !selected.contains($0) }, hidden: standard.filter { !selected.contains($0) })
    }
    var order = Self.standard
    var hidden: [String] = []
    var normalized: MainMenuLayout {
        var seen = Set<String>()
        let list = (order + Self.standard).filter { Self.standard.contains($0) && seen.insert($0).inserted }
        return MainMenuLayout(order:list, hidden:list.filter { hidden.contains($0) })
    }
    var visible: [String] { let safe=normalized; return safe.order.filter { !safe.hidden.contains($0) } }
    mutating func move(_ name: String, by delta: Int) {
        self = normalized
        guard let i=order.firstIndex(of:name), delta == -1 || delta == 1 else { return }
        let j=i+delta; guard order.indices.contains(j) else { return }; order.swapAt(i,j)
    }
    // Resolve destination after removal so moving in either direction is correct.
    @discardableResult mutating func move(_ name: String, relativeTo target: String, after: Bool) -> Bool {
        self = normalized
        guard name != target, let source=order.firstIndex(of:name), order.contains(target) else { return false }
        order.remove(at:source)
        guard let destination=order.firstIndex(of:target) else { return false }
        order.insert(name,at:destination+(after ? 1 : 0))
        return true
    }
    // Entering a target row shifts the dragged item into that row's previous slot.
    @discardableResult mutating func moveAcross(_ name: String, target: String) -> MenuMoveDirection? {
        self = normalized
        guard let source = order.firstIndex(of: name), let destination = order.firstIndex(of: target), source != destination else { return nil }
        let direction: MenuMoveDirection = source < destination ? .down : .up
        guard move(name, relativeTo: target, after: direction == .down) else { return nil }
        return direction
    }
    mutating func setVisible(_ name: String, _ visible: Bool) {
        self = normalized; guard Self.standard.contains(name) else { return }
        hidden.removeAll { $0 == name }; if !visible { hidden.append(name) }
    }
    // Normalize legacy/imported data before rendering; never expose more than the limit.
    func limited(to limit: Int) -> MainMenuLayout {
        var result = normalized
        let selected = Set(result.visible.prefix(max(0, limit)))
        result.hidden = result.order.filter { !selected.contains($0) }
        return result
    }
    @discardableResult mutating func setCompactVisible(_ name: String, _ visible: Bool) -> Bool {
        self = limited(to: Self.compactLimit)
        guard Self.standard.contains(name) else { return false }
        if visible && hidden.contains(name) && self.visible.count >= Self.compactLimit { return false }
        setVisible(name, visible)
        self = limited(to: Self.compactLimit)
        return true
    }
    var valid: Bool { order.count <= 100 && hidden.count <= 100 }
}
// A drag uses fixed list coordinates, not the moving row's coordinate system.
// The original order remains stable until mouse-up; only the preview moves.
struct MenuDragSession: Equatable {
    static let rowPitch = 52.0 // 42pt card + 10pt gap
    let source: String
    let originalOrder: [String]
    let originIndex: Int
    private(set) var targetIndex: Int
    private(set) var offset = 0.0
    private(set) var direction: MenuMoveDirection? = nil
    init?(source: String, order: [String]) {
        guard let index = order.firstIndex(of: source), Set(order).count == order.count else { return nil }
        self.source=source; originalOrder=order; originIndex=index; targetIndex=index
    }
    mutating func update(delta: Double) {
        guard delta.isFinite else { return }
        let position = min(Double(originalOrder.count-1), max(0, Double(originIndex) + delta/Self.rowPitch))
        offset = (position-Double(originIndex))*Self.rowPitch
        let next = Int(position.rounded())
        if next != targetIndex { direction = next > targetIndex ? .down : .up; targetIndex=next }
    }
    var previewOrder: [String] {
        var result=originalOrder; result.remove(at:originIndex); result.insert(source,at:targetIndex); return result
    }
    var sourceY: Double { Double(originIndex)*Self.rowPitch+offset }
    func y(for name: String) -> Double {
        if name == source { return sourceY }
        return Double(previewOrder.firstIndex(of:name) ?? 0)*Self.rowPitch
    }
    func committed(to layout: MainMenuLayout) -> MainMenuLayout? {
        let current=layout.normalized
        guard current.order == originalOrder, targetIndex != originIndex else { return nil }
        return MainMenuLayout(order:previewOrder,hidden:current.hidden).normalized
    }
}
// A one-shot transmission is never replayed on login. Timers restore idle.
func restoredLightingMode(_ raw: String?, repeatingMorse: Bool) -> String {
    guard let raw else { return "Steady" }
    let mode=migrateLightingMode(raw)
    guard isSelectableLightingMode(mode) else { return "Steady" }
    return mode == "Morse Code" && !repeatingMorse ? "Steady" : mode
}

enum MainMenuDensity: String, Codable, CaseIterable { case full = "Full", compact = "Compact" }

// Search titles and instructions in both the active language and English.
func guideSearchMatches(_ query: String, fields: [String]) -> Bool {
    let terms=query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    let haystack=fields.joined(separator:" ")
    return terms.allSatisfy { haystack.range(of:$0,options:[.caseInsensitive,.diacriticInsensitive,.widthInsensitive]) != nil }
}

struct ProPreferences: Codable {
    var modeUpgrades: ModeUpgrades? = nil
    var upgrades: ModeUpgrades { get { modeUpgrades ?? ModeUpgrades() } set { modeUpgrades=newValue } }
    var menuDensity: MainMenuDensity? = nil
    var mainMenu: MainMenuLayout? = nil
    var compactMenu: MainMenuLayout? = nil
    var livePreview: Bool? = nil
    var night = false, nightStart = 23, nightEnd = 7, nightLevel = 0.15
    var welcome = false, welcomeKind = PatternKind.lighthouse, welcomeSeconds = 4.0
    var lockLight = false, lockKind = PatternKind.breathe, lockLevel = 0.25
    var countdownMinutes = 5.0, countdownKind = PatternKind.doublePulse
    var countdownDuration: CountdownDuration { CountdownDuration(savedMinutes:countdownMinutes) }
    var language = AppLanguage.system, menuSymbol = MenuSymbol.led, shortcut = ShortcutKey.l
    var tuning = MusicTuning(), musicPresets: [MusicPreset] = []
    var valid: Bool { (modeUpgrades?.valid ?? true) && (mainMenu?.valid ?? true) && (compactMenu?.valid ?? true) && (0...23).contains(nightStart) && (0...23).contains(nightEnd) && (0.02...1).contains(nightLevel) && (2...10).contains(welcomeSeconds) && (0.02...1).contains(lockLevel) && (0...Double(CountdownDuration.maximumSeconds)/60).contains(countdownMinutes) && tuning.valid && musicPresets.count<=50 && musicPresets.allSatisfy(\.valid) }
}
func isNightHour(_ hour: Int, start: Int, end: Int) -> Bool {
    guard start != end else { return false }; return start < end ? hour >= start && hour < end : hour >= start || hour < end
}
// Keep the original Codable minutes field for existing users and JSON backups.
// Whole seconds are used for calculation and display; zero is an editable draft only.
struct CountdownDuration: Equatable {
    static let maximumSeconds = 23*3600+59*60+59
    var hours: Int, minutes: Int, seconds: Int
    init(savedMinutes: Double) {
        let safe = savedMinutes.isFinite ? min(max(0,savedMinutes),Double(Self.maximumSeconds)/60) : 0
        let total = Int((safe*60).rounded())
        hours=total/3600; minutes=(total/60)%60; seconds=total%60
    }
    var totalSeconds: Int { min(23,max(0,hours))*3600+min(59,max(0,minutes))*60+min(59,max(0,seconds)) }
    static func clock(remaining: Double) -> String {
        let safe = remaining.isFinite ? min(max(0,remaining),Double(maximumSeconds)) : 0
        let total = Int(ceil(safe))
        return String(format:"%02d:%02d:%02d",total/3600,(total/60)%60,total%60)
    }
}
func countdownLevel(remaining: Double, length: Double) -> Double { 0.05+0.95*clamp(remaining/max(1,length)) }
// Delay only; no prediction or negative latency. Bounded scalar history, no audio storage.
struct MusicDelayBuffer {
    private var values: [(Double,Double)] = []
    mutating func reset() { values.removeAll(keepingCapacity:true) }
    mutating func sample(time: Double, value: Double, delay: Double) -> Double {
        values.append((time,clamp(value))); let cutoff=time-clamp(delay,0,0.5)
        while values.count>1 && values[1].0<=cutoff { values.removeFirst() }
        if values.count>32 { values.removeFirst(values.count-32) }
        return values.first.map { $0.0<=cutoff ? $0.1 : 0 } ?? 0
    }
}

// Versioned preference file: only explicitly enumerated user preferences, no runtime state,
// permissions, helper leases, or macOS login-item registration records.
struct PreferenceArchive: Codable {
    var schema=1
    var numbers: [String:Double]
    var strings: [String:String]
    var switches: [String:Bool]
    var pro: ProPreferences
    var presets: [LightingPreset]
    static let numericRanges: [String:ClosedRange<Double>] = ["brightness":0.05...1,"period":3...10,"musicIntensity":0.1...1,"patternDuration":2...15,"patternMinimum":0.02...1,"patternPeak":0.05...1,"notificationCycle":2...15,"notificationMinimum":0.02...1,"notificationPeak":0.05...1,"notificationDuration":2...20,"morseUnit":0.6...1.5,"focusMinutes":1...120]
    static let stringKeys: Set<String> = ["mode","previousMode","patternKind","notificationKind","morseMessage","musicStyle"]
    static let switchKeys: Set<String> = ["followScreenBrightness","morseRepeat","autoCheckUpdates","hotkeyEnabled","litWithLidClosed","sleepLight","scriptControl","launchAtLogin"]
    var valid: Bool {
        guard schema==1,pro.valid,presets.count<=50,presets.allSatisfy({$0.valid && isSelectableLightingMode($0.mode)}),numbers.allSatisfy({Self.numericRanges[$0.key]?.contains($0.value) == true}),Set(strings.keys).isSubset(of:Self.stringKeys),Set(switches.keys).isSubset(of:Self.switchKeys) else { return false }
        for (key,value) in strings { switch key { case "mode","previousMode": if !isSelectableLightingMode(value) { return false }; case "patternKind","notificationKind": if PatternKind(rawValue:value)==nil { return false }; case "musicStyle": if MusicStyle(rawValue:value)==nil { return false }; case "morseMessage": if MorseMessage(value)==nil { return false }; default: return false } }
        return true
    }
}
