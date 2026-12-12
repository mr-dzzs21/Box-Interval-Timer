//
//  Analytics.swift
//  Boxing timer
//
//  Anonyme Nutzungsstatistik über TelemetryDeck.
//  - Kein Name, keine E-Mail, kein Standort: TelemetryDeck bekommt nur eine
//    zufällige, gehashte Geräte-Kennung.
//  - Namen eigener Profile werden nie gesendet (nur "custom").
//  - Debug-Builds senden im Test-Modus und zählen nicht in den echten Zahlen.
//  - In den Einstellungen abschaltbar (UserDefaults "analyticsEnabled").
//

import Foundation
import StoreKit
import TelemetryDeck

enum Analytics {
    static let enabledKey = "analyticsEnabled"

    private static let config = TelemetryDeck.Config(appID: "B2B10F5D-09CC-42D9-B0EE-6020A8132680")

    /// Einmal beim App-Start aufrufen.
    static func start() {
        config.analyticsDisabled = !isEnabled
        TelemetryDeck.initialize(config: config)
    }

    /// Standard: an. Der Nutzer kann es in den Einstellungen abschalten.
    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    static func setEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: enabledKey)
        config.analyticsDisabled = !enabled
    }

    enum Mode: String {
        case fight, interval, stopwatch
    }

    static func workoutStarted(_ mode: Mode, preset: String) {
        TelemetryDeck.signal("Workout.started", parameters: [
            "mode": mode.rawValue,
            "preset": preset,
        ])
    }

    /// `floatValue` = trainierte Minuten; die Summe ergibt die Trainingsstunden.
    static func workoutEnded(_ mode: Mode, preset: String, seconds: Int, completed: Bool) {
        guard seconds > 0 else { return }
        TelemetryDeck.signal(
            "Workout.ended",
            parameters: [
                "mode": mode.rawValue,
                "preset": preset,
                "completed": completed ? "true" : "false",
            ],
            floatValue: Double(seconds) / 60
        )
    }

    static func screenLocked() {
        TelemetryDeck.signal("ScreenLock.locked")
    }

    static func customPresetCreated() {
        TelemetryDeck.signal("Preset.customCreated")
    }

    static func tipJarOpened() {
        TelemetryDeck.signal("TipJar.opened")
    }

    static func tipPurchased(_ transaction: StoreKit.Transaction) {
        TelemetryDeck.purchaseCompleted(transaction: transaction)
    }

    /// Profilname für die Statistik: eigene Profile nur als "custom",
    /// damit keine selbst eingegebenen Namen das Gerät verlassen.
    static func presetName(_ preset: FightPreset) -> String {
        preset.isCustom ? "custom" : preset.name
    }
}
