import AppKit
import Foundation

/// Checks GitHub Releases and replaces this app when a newer build is out.
enum AutoUpdater {
    private static let repoAPI = URL(string: "https://api.github.com/repos/zoom1781/GrokShare/releases/latest")!
    private static let userAgent = "GrokShare-Updater"

    static func checkSoonAfterLaunch() {
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 4) {
            checkAndOfferUpdate()
        }
    }

    private static func checkAndOfferUpdate() {
        guard let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String else {
            return
        }

        var request = URLRequest(url: repoAPI)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20

        let task = URLSession.shared.dataTask(with: request) { data, response, _ in
            guard
                let data,
                let http = response as? HTTPURLResponse,
                http.statusCode == 200,
                let release = try? JSONDecoder().decode(GitHubRelease.self, from: data)
            else { return }

            let remote = release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            guard isNewer(remote, than: current) else { return }

            let zip = release.assets.first { $0.name == "GrokShare.app.zip" }
            let dmg = release.assets.first { $0.name == "GrokShare-macOS.dmg" }
            guard let asset = zip ?? dmg else { return }

            DispatchQueue.main.async {
                offer(remoteVersion: remote, asset: asset)
            }
        }
        task.resume()
    }

    private static func offer(remoteVersion: String, asset: GitHubAsset) {
        let alert = NSAlert()
        alert.messageText = "Update GrokShare?"
        alert.informativeText = "Version \(remoteVersion) is ready. GrokShare will close, update, and reopen."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "Update")
        alert.addButton(withTitle: "Later")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try downloadAndInstall(asset: asset)
            } catch {
                DispatchQueue.main.async {
                    let fail = NSAlert()
                    fail.messageText = "Update failed"
                    fail.informativeText = error.localizedDescription
                    fail.alertStyle = .warning
                    fail.addButton(withTitle: "OK")
                    fail.runModal()
                }
            }
        }
    }

    private static func downloadAndInstall(asset: GitHubAsset) throws {
        let downloads = FileManager.default.temporaryDirectory.appendingPathComponent("GrokShareUpdate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: true)
        let archiveURL = downloads.appendingPathComponent(asset.name)

        var request = URLRequest(url: asset.browserDownloadURL)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        let sema = DispatchSemaphore(value: 0)
        var downloadError: Error?
        let task = URLSession.shared.downloadTask(with: request) { temp, _, error in
            defer { sema.signal() }
            if let error {
                downloadError = error
                return
            }
            guard let temp else {
                downloadError = UpdateError.message("Download did not finish.")
                return
            }
            do {
                try? FileManager.default.removeItem(at: archiveURL)
                try FileManager.default.moveItem(at: temp, to: archiveURL)
            } catch {
                downloadError = error
            }
        }
        task.resume()
        sema.wait()
        if let downloadError { throw downloadError }

        let installedApp = Bundle.main.bundleURL
        let helper = downloads.appendingPathComponent("apply-update.sh")
        let script: String

        if asset.name.hasSuffix(".zip") {
            let unzipDir = downloads.appendingPathComponent("unzipped", isDirectory: true)
            try FileManager.default.createDirectory(at: unzipDir, withIntermediateDirectories: true)
            try run("/usr/bin/ditto", args: ["-x", "-k", archiveURL.path, unzipDir.path])
            guard let newApp = findApp(in: unzipDir) else {
                throw UpdateError.message("The update zip did not contain GrokShare.app.")
            }
            script = applyScript(replacing: installedApp.path, with: newApp.path)
        } else {
            // DMG path: mount, find Install script or App, then replace.
            script = dmgScript(dmgPath: archiveURL.path, installedApp: installedApp.path)
        }

        try script.write(to: helper, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: helper.path)

        // Start the helper, then quit so it can replace this .app.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [helper.path]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        DispatchQueue.main.async {
            NSApp.terminate(nil)
        }
    }

    private static func applyScript(replacing oldPath: String, with newPath: String) -> String {
        """
        #!/bin/bash
        set -euo pipefail
        OLD=\(shellQuote(oldPath))
        NEW=\(shellQuote(newPath))
        LOG="$HOME/Library/Logs/GrokShare-update.log"
        echo "---- $(date) ----" >>"$LOG"
        # Wait until this build of GrokShare has quit.
        while pgrep -x GrokShare >/dev/null 2>&1; do sleep 0.4; done
        sleep 0.6
        rm -rf "$OLD"
        /usr/bin/ditto "$NEW" "$OLD"
        /usr/bin/xattr -cr "$OLD" || true
        /usr/bin/codesign --force --deep --sign - "$OLD" || true
        /usr/bin/open "$OLD"
        exit 0
        """
    }

    private static func dmgScript(dmgPath: String, installedApp: String) -> String {
        """
        #!/bin/bash
        set -euo pipefail
        DMG=\(shellQuote(dmgPath))
        OLD=\(shellQuote(installedApp))
        LOG="$HOME/Library/Logs/GrokShare-update.log"
        echo "---- $(date) dmg ----" >>"$LOG"
        while pgrep -x GrokShare >/dev/null 2>&1; do sleep 0.4; done
        sleep 0.6
        ATTACH=$(hdiutil attach -nobrowse -readonly "$DMG" | tail -n 1 | awk '{$1=$2=""; print substr($0,3)}' | sed 's/[[:space:]]*$//')
        SRC=""
        if [[ -d "$ATTACH/App/GrokShare.app" ]]; then SRC="$ATTACH/App/GrokShare.app"; fi
        if [[ -z "$SRC" && -d "$ATTACH/GrokShare.app" ]]; then SRC="$ATTACH/GrokShare.app"; fi
        if [[ -z "$SRC" ]]; then
          hdiutil detach "$ATTACH" >/dev/null 2>&1 || true
          osascript -e 'display alert "Update failed" message "Could not find GrokShare.app in the download." as critical'
          exit 1
        fi
        rm -rf "$OLD"
        /usr/bin/ditto "$SRC" "$OLD"
        /usr/bin/xattr -cr "$OLD" || true
        /usr/bin/codesign --force --deep --sign - "$OLD" || true
        hdiutil detach "$ATTACH" >/dev/null 2>&1 || true
        /usr/bin/open "$OLD"
        exit 0
        """
    }

    private static func findApp(in directory: URL) -> URL? {
        let fm = FileManager.default
        if let kids = try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) {
            if let direct = kids.first(where: { $0.lastPathComponent == "GrokShare.app" }) {
                return direct
            }
            for kid in kids where kid.hasDirectoryPath {
                if let nested = findApp(in: kid) { return nested }
            }
        }
        return nil
    }

    private static func run(_ launchPath: String, args: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: launchPath)
        process.arguments = args
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            throw UpdateError.message("Command failed: \(launchPath)")
        }
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    /// Compare dotted versions like 1.0.9 vs 1.0.10.
    static func isNewer(_ remote: String, than local: String) -> Bool {
        let r = remote.split(separator: ".").compactMap { Int($0) }
        let l = local.split(separator: ".").compactMap { Int($0) }
        let count = max(r.count, l.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv { return rv > lv }
        }
        return false
    }
}

private struct GitHubRelease: Decodable {
    let tagName: String
    let assets: [GitHubAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case assets
    }
}

private struct GitHubAsset: Decodable {
    let name: String
    let browserDownloadURL: URL

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}

private enum UpdateError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self {
        case .message(let text): return text
        }
    }
}
