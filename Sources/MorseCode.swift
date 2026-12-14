import Foundation

// International Morse spacing: dot 1, dash 3, intra-character 1,
// between letters 3, between words 7. A final 7-unit pause separates repeats.
struct MorseMessage {
    struct Segment: Equatable { let lit: Bool; let units: Int }
    static let alphabet: [Character: String] = [
        "A":".-", "B":"-...", "C":"-.-.", "D":"-..", "E":".", "F":"..-.",
        "G":"--.", "H":"....", "I":"..", "J":".---", "K":"-.-", "L":".-..",
        "M":"--", "N":"-.", "O":"---", "P":".--.", "Q":"--.-", "R":".-.",
        "S":"...", "T":"-", "U":"..-", "V":"...-", "W":".--", "X":"-..-",
        "Y":"-.--", "Z":"--..", "0":"-----", "1":".----", "2":"..---", "3":"...--",
        "4":"....-", "5":".....", "6":"-....", "7":"--...", "8":"---..", "9":"----.",
        ".":".-.-.-", ",":"--..--", "?":"..--..", "!":"-.-.--", "/":"-..-.",
        "-":"-....-", "(":"-.--.", ")":"-.--.-", "@":".--.-.", "'":".----."
    ]
    let text: String
    let notation: String
    let segments: [Segment]
    let totalUnits: Int
    private let ends: [Int]
    init?(_ raw: String) {
        guard raw.utf8.count <= 1024 else { return nil }
        let words=raw.uppercased().split(whereSeparator: { $0.isWhitespace })
        let normalized=words.joined(separator:" ")
        guard !normalized.isEmpty, normalized.count <= 80 else { return nil }
        var parts: [Segment]=[], codes: [String]=[]
        for (wi,word) in words.enumerated() {
            if wi>0 { parts.append(.init(lit:false,units:7)) }
            var letters: [String]=[]
            for (ci,ch) in word.enumerated() {
                guard let code=Self.alphabet[ch] else { return nil }
                if ci>0 { parts.append(.init(lit:false,units:3)) }
                letters.append(code)
                for (si,symbol) in code.enumerated() {
                    if si>0 { parts.append(.init(lit:false,units:1)) }
                    parts.append(.init(lit:true,units:symbol == "." ? 1 : 3))
                }
            }
            codes.append(letters.joined(separator:" "))
        }
        parts.append(.init(lit:false,units:7))
        var cumulative=0
        let boundaries=parts.map { segment in cumulative += segment.units; return cumulative }
        text=normalized; notation=codes.joined(separator:" / "); segments=parts; ends=boundaries; totalUnits=cumulative
    }
    func mark(at elapsed: Double, unit: Double, repeating: Bool) -> Bool {
        guard elapsed.isFinite, elapsed>=0, unit.isFinite, unit>=0.60, unit<=1.50 else { return false }
        let cycle=Double(totalUnits)*unit
        if !repeating && elapsed>=cycle { return false }
        let position=elapsed.truncatingRemainder(dividingBy:cycle)/unit
        var lo=0, hi=ends.count
        while lo<hi { let mid=(lo+hi)/2; if Double(ends[mid])<=position { lo=mid+1 } else { hi=mid } }
        return lo<segments.count && segments[lo].lit
    }
}
