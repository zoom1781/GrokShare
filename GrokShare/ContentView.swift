import AppKit
import SwiftUI

struct ContentView: View {
    @StateObject private var store = WebViewStore()
    @State private var showShareSheet = false
    @State private var shareLinkText = ""

    var body: some View {
        WebView(store: store)
            .ignoresSafeArea()
            .navigationTitle(store.pageTitle)
            .toolbar {
                ToolbarItemGroup(placement: .navigation) {
                    Button {
                        store.goBack()
                    } label: {
                        Label("Back", systemImage: "chevron.backward")
                    }
                    .disabled(!store.canGoBack)
                    .help("Back")

                    Button {
                        store.goForward()
                    } label: {
                        Label("Forward", systemImage: "chevron.forward")
                    }
                    .disabled(!store.canGoForward)
                    .help("Forward")

                    Button {
                        store.reload()
                    } label: {
                        Label("Reload", systemImage: "arrow.clockwise")
                    }
                    .help("Reload")
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        openShareSheet()
                    } label: {
                        Label("Paste Share Link", systemImage: "link.badge.plus")
                    }
                    .help("Paste a Grok share link (Control+K)")
                }
            }
            .overlay(alignment: .top) {
                if store.isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .padding(8)
                }
            }
            .sheet(isPresented: $showShareSheet) {
                ShareLinkSheet(
                    text: $shareLinkText,
                    onOpen: { url in
                        showShareSheet = false
                        store.load(url)
                    },
                    onCancel: {
                        showShareSheet = false
                    }
                )
            }
            .onAppear {
                if store.webView.url == nil {
                    store.load(GrokShareURL.home)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .openGrokShareLink)) { _ in
                openShareSheet()
            }
    }

    private func openShareSheet() {
        let clip = NSPasteboard.general.string(forType: .string) ?? ""
        if GrokShareURL.parse(clip) != nil {
            shareLinkText = clip.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            shareLinkText = ""
        }
        showShareSheet = true
    }
}
