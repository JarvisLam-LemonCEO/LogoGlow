import Foundation

enum AgentState: String { case waiting, working, attention }
struct AgentSignal {
    static var directory: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/LogoGlow/Agents", isDirectory:true) }
    static func read() -> (AgentState, String) {
        let files = (try? FileManager.default.contentsOfDirectory(at:directory,includingPropertiesForKeys:nil)) ?? []
        var counts: [AgentState:Int] = [:]
        let now = Date().timeIntervalSince1970
        for file in files where file.pathExtension == "json" && (file.lastPathComponent.hasPrefix("claude-") || file.lastPathComponent.hasPrefix("codex-")) {
            guard let data = try? Data(contentsOf:file), let d = (try? JSONSerialization.jsonObject(with:data)) as? [String:Any],
                  let raw = d["state"] as? String, let state = AgentState(rawValue:raw), let updated = d["updated"] as? Double,
                  now-updated >= 0, now-updated < (state == .attention ? 900 : 1800) else { continue }
            counts[state,default:0] += 1
        }
        let state: AgentState = counts[.attention,default:0]>0 ? .attention : counts[.working,default:0]>0 ? .working : .waiting
        let total = counts.values.reduce(0,+)
        return (state,total == 0 ? "Waiting for agent events" : "\(total) recent session(s) · \(state.rawValue)")
    }
}
