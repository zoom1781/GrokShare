import Foundation

enum GrokShareURL {
    /// Hosts accepted for Grok conversation share links.
    private static let allowedHosts: Set<String> = [
        "grok.com",
        "www.grok.com",
        "grok.x.ai",
        "www.grok.x.ai",
        "share.x.ai"
    ]

    /// Parses and normalizes user input into a loadable Grok share URL.
    /// Accepts bare hosts (adds https://) and returns nil when the link is not a share URL.
    static func parse(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let withScheme: String
        if let scheme = URL(string: trimmed)?.scheme,
           scheme.lowercased() == "http" || scheme.lowercased() == "https" {
            withScheme = trimmed
        } else if trimmed.contains("://") {
            return nil
        } else {
            withScheme = "https://\(trimmed)"
        }

        guard var components = URLComponents(string: withScheme),
              let host = components.host?.lowercased(),
              allowedHosts.contains(host) else {
            return nil
        }

        components.scheme = "https"
        components.host = host
        components.fragment = nil

        let path = components.path
        if host == "share.x.ai" {
            // Legacy share.x.ai links are accepted as-is once host matches.
            guard !path.isEmpty, path != "/" else { return nil }
            return components.url
        }

        // Modern share pages live under /share/...
        let normalizedPath = path.lowercased()
        guard normalizedPath.hasPrefix("/share/") else { return nil }
        let rest = String(normalizedPath.dropFirst("/share/".count))
        guard !rest.isEmpty, !rest.contains("/") || rest.split(separator: "/").count >= 1 else { return nil }
        // Reject empty slug after /share/
        if rest.trimmingCharacters(in: CharacterSet(charactersIn: "/")).isEmpty {
            return nil
        }

        return components.url
    }

    static let home = URL(string: "https://grok.com")!
}
