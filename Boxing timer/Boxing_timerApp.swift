//
//  Boxing_timerApp.swift
//  Boxing timer
//

import SwiftUI
import CoreData
import StoreKit
import UserNotifications
import UIKit

@main
struct Boxing_timerApp: App {
    @StateObject private var userSettings = UserSettings()
    @StateObject private var languageManager = LanguageManager()
    @StateObject private var todoManager = TodoManager.shared
    @StateObject private var promptManager = AppPromptManager()
    @State private var showOnboarding = !UserDefaults.standard.bool(forKey: "onboardingCompleted")
    @Environment(\.scenePhase) private var scenePhase
    let persistenceController = PersistenceController.shared

    init() {
        Analytics.start()
    }

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(userSettings)
                .environmentObject(languageManager)
                .environmentObject(todoManager)
                .environmentObject(promptManager)
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environment(\.layoutDirection, languageManager.current.layoutDirection)
                .id(languageManager.current)
                .fullScreenCover(isPresented: $showOnboarding) {
                    OnboardingView(isPresented: $showOnboarding)
                        .environmentObject(languageManager)
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .active {
                        todoManager.recordAppOpen()
                        todoManager.scheduleNotificationIfNeeded()
                    }
                }
        }
    }
}

// MARK: - MainTabView
struct MainTabView: View {
    @EnvironmentObject var lang: LanguageManager
    @EnvironmentObject var promptManager: AppPromptManager
    @Environment(\.requestReview) private var requestReview
    @StateObject private var screenLock = ScreenLock()

    init() {
        // Tab-Bar: opakes Dunkel + Orange-Akzent (kein System-Blau / keine Transluzenz)
        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = UIColor(DS.bg)
        tab.shadowColor = UIColor(DS.divider)
        let item = tab.stackedLayoutAppearance
        item.selected.iconColor = UIColor(DS.accent)
        item.selected.titleTextAttributes = [.foregroundColor: UIColor(DS.accent)]
        item.normal.iconColor = UIColor(DS.textTertiary)
        item.normal.titleTextAttributes = [.foregroundColor: UIColor(DS.textTertiary)]
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }

    var body: some View {
        TabView {
            FightTimerView()
                .tabItem { Label(lang.t.tabFightTimer, systemImage: "timer") }

            IntervalTimerView()
                .tabItem { Label(lang.t.tabIntervals, systemImage: "figure.run") }

            TodoView()
                .tabItem { Label(lang.t.tabTodos, systemImage: "checkmark.circle") }

            StatsView()
                .tabItem { Label(lang.t.tabStats, systemImage: "chart.bar.fill") }

            StopwatchView()
                .tabItem { Label(lang.t.tabStopwatch, systemImage: "stopwatch") }

            HistoryView()
                .tabItem { Label(lang.t.tabHistory, systemImage: "clock.arrow.circlepath") }
        }
        .environmentObject(screenLock)
        // Gesperrt: eine Schicht über allem (auch der Tab-Leiste) schluckt jeden Tipp
        .overlay {
            if screenLock.isLocked {
                ScreenLockOverlay(lock: screenLock)
                    .transition(.opacity)
            }
        }
        // Gesperrt: Home-Balken weg, Wischen vom Rand braucht zwei Anläufe
        .persistentSystemOverlays(screenLock.isLocked ? .hidden : .automatic)
        .defersSystemGestures(on: screenLock.isLocked ? .all : [])
        .onAppear {
            promptManager.checkDonationPrompt()
        }
        .sheet(isPresented: $promptManager.showDonationPrompt) {
            DonationPromptView()
        }
        .onChange(of: promptManager.completedWorkoutsCount) { _ in
            if promptManager.shouldRequestReview() {
                requestReview()
            }
        }
        .tint(DS.accent)
        .preferredColorScheme(.dark)
    }
}
