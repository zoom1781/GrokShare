import Foundation

/// Best-effort cleanup after the app is already allowed to run.
/// Gatekeeper blocks *launch*, so this cannot unblock a first download by itself;
/// ship `Scripts/Open-GrokShare.command` (or "Open GrokShare.command") for that.
enum QuarantineCleanup {
    static func clearIfNeeded() {
        let path = Bundle.main.bundlePath
        DispatchQueue.global(qos: .utility).async {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
            process.arguments = ["-cr", path]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
                process.waitUntilExit()
            } catch {
                // Sandbox or missing tool — ignore; the opener script handles first launch.
            }
        }
    }
}
