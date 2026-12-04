import SwiftUI
import AppKit
import ServiceManagement

// MARK: - App Configuration
/// Clamper: A macOS menu bar app for calculating linear font scaling
/// Customizable parameters:
/// - MENU_BAR_ICON: The SF Symbol used for the menu bar icon
/// - POPOVER_WIDTH: The width of the calculator popover
/// - ABOUT_WINDOW_SIZE: The size of the About window

// MARK: - Style Constants
private enum Style {
    static let menuBarIcon = "textformat.size"
    static let popoverWidth: CGFloat = 200
    static let aboutWindowSize = CGSize(width: 320, height: 380)

    // Add more style constants here (fonts, colors, etc.)
}

// MARK: - UserDefaults Keys
private enum DefaultsKeys {
    static let showInDock = "showInDock"
    static let startAtLogin = "startAtLogin"
}

private enum MenuTitle {
    static let autoUpdate = "Check for Updates Automatically"
}

// MARK: - Models
final class AppState {
    var startAtLogin: Bool {
        didSet {
            UserDefaults.standard.set(startAtLogin, forKey: DefaultsKeys.startAtLogin)
        }
    }
    var showInDock: Bool {
        didSet {
            UserDefaults.standard.set(showInDock, forKey: DefaultsKeys.showInDock)
        }
    }

    init() {
        self.startAtLogin = UserDefaults.standard.bool(forKey: DefaultsKeys.startAtLogin)
        self.showInDock = UserDefaults.standard.bool(forKey: DefaultsKeys.showInDock)
    }
}

// MARK: - Main App Structure
@main
struct ClamperApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Remove the WindowGroup to prevent a main window from appearing
        Settings {
            EmptyView() // Use an empty view to satisfy the App protocol
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Clamper") {
                    NSApp.sendAction(#selector(AppDelegate.showAboutWindow), to: nil, from: nil)
                }
                Button("Check for Updates…") {
                    NSApp.sendAction(#selector(AppDelegate.checkForUpdates), to: nil, from: nil)
                }
            }
        }
    }
}

// MARK: - About View
struct AboutView: View {
    // Get version from bundle
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1"
    }
    
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
    
    var body: some View {
        VStack(spacing: 16) {
            // App Icon (if available)
            if let appIcon = NSImage(named: "AppIcon") {
                Image(nsImage: appIcon)
                    .resizable()
                    .frame(width: 64, height: 64)
            }
            
            VStack(spacing: 4) {
                Text("Clamper")
                    .font(.title)
                    .fontWeight(.semibold)
                
                Text("Version \(appVersion) (\(buildNumber))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                
                Text("Copyright © 2026 Devin Fountain")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }

            Text("A menu bar utility for calculating linear font scaling with precision and ease.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 8) {
                Button("Contact Support") {
                    if let url = URL(string: "mailto:hello@devinfountain.com?subject=Clamper%20Support") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                
                Button("Check for Updates…") {
                    NSApp.sendAction(#selector(AppDelegate.checkForUpdates), to: nil, from: nil)
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(width: Style.aboutWindowSize.width, height: Style.aboutWindowSize.height)
        .padding()
    }
}

#Preview("About") {
    AboutView()
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    var statusItem: NSStatusItem?
    var popover: NSPopover?
    /// Shown on right-click / control-click only. Never assigned to `statusItem.menu`,
    /// because a status item with a menu opens it on every click, left or right.
    private var contextMenu: NSMenu?
    private let appState = AppState()
    private var updater: AppUpdater?
    var aboutWindow: NSWindow?
    private var aboutWindowController: NSWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // CRITICAL: Set activation policy FIRST, before any UI setup
        // This ensures app doesn't appear in dock when showInDock is false
        let showInDock = UserDefaults.standard.bool(forKey: DefaultsKeys.showInDock)
        NSApp.setActivationPolicy(showInDock ? .regular : .accessory)

        // Sync login item state with actual system state
        syncLoginItemState()

        // Start Sparkle; it checks the feed about once a day unless turned off in the menu
        updater = AppUpdater()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            // Use your custom MenuBarIcon
            if let image = NSImage(named: "MenuBarIcon") {
                image.isTemplate = true // This allows the icon to adapt to light/dark mode
                button.image = image
            }
            // One action for both buttons; statusItemClicked decides popover vs. menu
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 400)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: CalculatorView())

        // Set up the context menu
        setupContextMenu()
    }

    func setupContextMenu() {
        let menu = NSMenu()

        let startAtLoginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleStartAtLogin), keyEquivalent: "")
        startAtLoginItem.target = self
        menu.addItem(startAtLoginItem)

        let showInDockItem = NSMenuItem(title: "Show in Dock", action: #selector(toggleShowInDock), keyEquivalent: "")
        showInDockItem.target = self
        menu.addItem(showInDockItem)

        menu.addItem(NSMenuItem.separator())

        let checkForUpdatesItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        checkForUpdatesItem.target = self
        menu.addItem(checkForUpdatesItem)

        let autoUpdateItem = NSMenuItem(title: MenuTitle.autoUpdate, action: #selector(toggleAutomaticUpdateChecks), keyEquivalent: "")
        autoUpdateItem.target = self
        menu.addItem(autoUpdateItem)

        menu.addItem(NSMenuItem.separator())

        let aboutItem = NSMenuItem(title: "About Clamper", action: #selector(showAboutWindowFromMenu), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        contextMenu = menu

        // Update menu item states
        updateMenuItemStates()
    }

    /// Left-click toggles the calculator; right-click or control-click opens the menu.
    @objc func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp
            || event?.modifierFlags.contains(.control) == true
        if wantsMenu {
            showContextMenu()
        } else {
            togglePopover(sender)
        }
    }

    private func showContextMenu() {
        guard let statusItem, let button = statusItem.button, let contextMenu else { return }
        popover?.performClose(nil)
        updateMenuItemStates()
        // Attach the menu just for this click so it drops down in the standard
        // menu bar position, then detach it so left-clicks go back to the popover.
        statusItem.menu = contextMenu
        button.performClick(nil)
        statusItem.menu = nil
    }

    func togglePopover(_ sender: NSStatusBarButton) {
        if let button = statusItem?.button {
            if popover?.isShown == true {
                popover?.performClose(sender)
            } else {
                popover?.show(relativeTo: button.bounds, of: button, preferredEdge: NSRectEdge.minY)
            }
        }
    }

    @objc func showAboutWindow() {
        if aboutWindowController == nil {
            let contentView = NSHostingView(rootView: AboutView())
            let window = NSWindow(
                contentRect: NSRect(x: 100, y: 100, width: Style.aboutWindowSize.width, height: Style.aboutWindowSize.height),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "About Clamper"
            window.contentView = contentView
            window.center()
            
            aboutWindowController = NSWindowController(window: window)
        }
        
        aboutWindowController?.showWindow(nil)
    }

    @objc func showAboutWindowFromMenu() {
        showAboutWindow()
    }

    @objc func checkForUpdates() {
        // Clamper usually has no Dock icon, so bring it forward or Sparkle's window opens behind other apps
        NSApp.activate()
        updater?.checkForUpdates()
    }

    @objc func toggleAutomaticUpdateChecks() {
        updater?.checksAutomatically.toggle()
        updateMenuItemStates()
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(checkForUpdates) {
            return updater?.canCheck ?? false
        }
        return true
    }

    @objc func toggleStartAtLogin() {
        appState.startAtLogin.toggle()

        do {
            if appState.startAtLogin {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // Revert state on failure
            appState.startAtLogin.toggle()
            print("Failed to update login item: \(error.localizedDescription)")
        }

        updateMenuItemStates()
    }

    @objc func toggleShowInDock() {
        appState.showInDock.toggle()
        if appState.showInDock {
            NSApp.setActivationPolicy(.regular)
        } else {
            NSApp.setActivationPolicy(.accessory)
        }
        updateMenuItemStates()
    }

    func updateMenuItemStates() {
        if let menu = contextMenu {
            if let startAtLoginItem = menu.item(withTitle: "Start at Login") {
                startAtLoginItem.state = appState.startAtLogin ? .on : .off
            }
            if let showInDockItem = menu.item(withTitle: "Show in Dock") {
                showInDockItem.state = appState.showInDock ? .on : .off
            }
            if let autoUpdateItem = menu.item(withTitle: MenuTitle.autoUpdate) {
                autoUpdateItem.state = updater?.checksAutomatically == true ? .on : .off
            }
        }
    }

    private func syncLoginItemState() {
        // Check actual system state and sync with UserDefaults
        let isRegistered = SMAppService.mainApp.status == .enabled
        if appState.startAtLogin != isRegistered {
            appState.startAtLogin = isRegistered
        }
    }
}
