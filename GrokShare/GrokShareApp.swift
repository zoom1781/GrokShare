import AppKit
import SwiftUI

@main
struct GrokShareApp: App {
    init() {
        QuarantineCleanup.clearIfNeeded()
        AutoUpdater.checkSoonAfterLaunch()
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let key = event.charactersIgnoringModifiers?.lowercased()
            if flags.contains(.control), !flags.contains(.command), key == "k" {
                NotificationCenter.default.post(name: .openGrokShareLink, object: nil)
                return nil
            }
            return event
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
        }
        .defaultSize(width: 1180, height: 780)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Open Share Link…") {
                    NotificationCenter.default.post(name: .openGrokShareLink, object: nil)
                }
            }
        }
    }
}

extension Notification.Name {
    static let openGrokShareLink = Notification.Name("openGrokShareLink")
}
