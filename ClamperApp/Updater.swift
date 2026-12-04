//
//  Updater.swift
//  ClamperApp
//
//  In-app updates through Sparkle. Clamper reads appcast.xml from its GitHub repo (SUFeedURL in
//  Info.plist) and only installs a download whose EdDSA signature matches SUPublicEDKey.
//

import Sparkle

@MainActor
final class AppUpdater {
    private let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    /// False while a check is already running (Sparkle's own rule for enabling the menu item).
    var canCheck: Bool { controller.updater.canCheckForUpdates }

    /// Whether Clamper asks the feed about once a day on its own. Sparkle remembers the choice.
    var checksAutomatically: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }

    func checkForUpdates() {
        controller.checkForUpdates(nil)
    }
}
