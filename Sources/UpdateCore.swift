import Foundation

struct GitHubRepository {
    let slug: String
    init?(_ value: String) {
        let parts = value.split(separator: "/", omittingEmptySubsequences: false)
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.")
        guard parts.count == 2, parts.allSatisfy({ !$0.isEmpty && $0.count <= 100 && $0 != "." && $0 != ".." && $0.unicodeScalars.allSatisfy(allowed.contains) }) else { return nil }
        slug = value
    }
    var latestURL: URL { URL(string: "https://api.github.com/repos/\(slug)/releases/latest")! }
    var listURL: URL { URL(string: "https://api.github.com/repos/\(slug)/releases?per_page=100")! }
    var manifestURL: URL { URL(string: "https://github.com/\(slug)/releases/latest/download/LogoGlow-update.json")! }
    var releasesURL: URL { URL(string: "https://github.com/\(slug)/releases")! }
    func releaseURL(tag: String) -> URL? {
        guard ReleaseVersion(tag) != nil else { return nil }
        return releasesURL.appendingPathComponent("tag").appendingPathComponent(tag)
    }
}
struct ReleaseVersion: Comparable {
    let components: [Int]
    init?(_ value: String) {
        let raw = value.hasPrefix("v") ? String(value.dropFirst()) : value
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3 else { return nil }
        let numbers = parts.compactMap { part -> Int? in
            guard !part.isEmpty, part.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
            return Int(part)
        }
        guard numbers.count == 3 else { return nil }
        components = numbers
    }
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.components.lexicographicallyPrecedes(rhs.components) }
}
struct ReleaseAsset: Decodable {
    let name: String
    let state: String
    let size: Int
    var isDMG: Bool { state == "uploaded" && size > 0 && name.lowercased().hasSuffix(".dmg") }
}
struct PublicRelease: Decodable {
    let tag_name: String
    let draft: Bool
    let prerelease: Bool
    let assets: [ReleaseAsset]?
    let body: String?
    var notes: String { String((body ?? "").prefix(12000)).trimmingCharacters(in: .whitespacesAndNewlines) }
    var hasDMG: Bool { assets?.contains(where: { $0.isDMG }) ?? false }
    init(tag_name: String, draft: Bool, prerelease: Bool, assets: [ReleaseAsset]? = nil, body: String? = nil) {
        self.tag_name = tag_name; self.draft = draft; self.prerelease = prerelease; self.assets = assets; self.body = body
    }
    func isNewer(than current: String) -> Bool? {
        guard !draft, !prerelease, let remote = ReleaseVersion(tag_name), let local = ReleaseVersion(current) else { return nil }
        return local < remote
    }
}

// Compare actual versions, not GitHub's designated latest release or list order.
struct ReleaseSelection {
    let available: PublicRelease?
    let status: String
    init(releases: [PublicRelease], current: String) {
        guard let installed = ReleaseVersion(current) else {
            available = nil; status = "Installed version is invalid: \(current)."; return
        }
        let published = releases.filter { !$0.draft }
        let allowed = published.filter { !$0.prerelease }
        let numeric = allowed.compactMap { release -> (PublicRelease, ReleaseVersion)? in
            guard let version = ReleaseVersion(release.tag_name) else { return nil }
            return (release, version)
        }.sorted { $0.1 > $1.1 }
        if let next = numeric.first(where: { $0.1 > installed && $0.0.hasDMG }) {
            available = next.0
            status = "Version \(next.0.tag_name) is available."
        } else {
            available = nil
            if let next = numeric.first(where: { $0.1 > installed }) {
                status = "Newer release \(next.0.tag_name) has no uploaded DMG."
            } else if allowed.isEmpty {
                status = "No published stable releases found."
            } else if numeric.isEmpty {
                status = "No eligible releases with vMAJOR.MINOR.PATCH tags found."
            } else if let latest = numeric.first(where: { $0.0.hasDMG }) {
                status = "Up to date. Latest eligible DMG: \(latest.0.tag_name)."
            } else {
                status = "No uploaded DMG found in eligible releases."
            }
        }
    }
}
func updateHTTPError(_ code: Int, rateRemaining: String?) -> String {
    switch code {
    case 404: return "GitHub returned 404. Check that the repository exists and is public."
    case 429: return "GitHub rate limit reached (HTTP 429). Try again later."
    case 403 where rateRemaining == "0": return "GitHub rate limit reached (HTTP 403). Try again later."
    case 403: return "GitHub denied the request (HTTP 403)."
    default: return "GitHub returned HTTP \(code). Try again later."
    }
}

// Published alongside the DMG on the designated latest stable release.
// This is publisher metadata, not a cryptographic verification of the installer.
struct ReleaseManifest: Decodable {
    let schema: Int
    let tag: String
    let prerelease: Bool
    let dmg: String
    let size: Int
    let notes: String
    func release() -> PublicRelease? {
        guard schema == 1, !prerelease, let version = ReleaseVersion(tag), size > 0,
              !dmg.contains("/"), !dmg.contains("\\"),
              dmg.hasPrefix("LogoGlow-" + version.components.map(String.init).joined(separator: ".") + "-"),
              dmg.lowercased().hasSuffix(".dmg") else { return nil }
        return PublicRelease(tag_name: tag, draft: false, prerelease: false,
            assets: [ReleaseAsset(name: dmg, state: "uploaded", size: size)], body: notes)
    }
    static func decode(_ data: Data) -> PublicRelease? {
        guard data.count <= 128_000, let manifest = try? JSONDecoder().decode(Self.self, from: data) else { return nil }
        return manifest.release()
    }
}

// Respect GitHub's primary and secondary rate-limit headers, even across restarts.
func updateRetryDeadline(code: Int, remaining: String?, reset: String?, retryAfter: String?, now: Date) -> Date? {
    guard code == 403 || code == 429 else { return nil }
    var deadline = now.addingTimeInterval(60)
    if let retryAfter, let seconds = Double(retryAfter), seconds.isFinite, seconds >= 0 {
        deadline = max(deadline, now.addingTimeInterval(seconds))
    }
    if remaining == "0", let reset, let epoch = Double(reset), epoch.isFinite {
        deadline = max(deadline, Date(timeIntervalSince1970: epoch))
    }
    return deadline
}
