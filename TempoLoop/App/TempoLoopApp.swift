//
//  TempoLoopApp.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import SwiftUI
import SwiftData

@main
struct TempoLoopApp: App {
    private let container: ModelContainer
    @State private var controller: PlaybackController
    @State private var bridge: WatchBridge

    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(for: Song.self, Loop.self)
        } catch {
            // Without a database nothing in the app can work, so stopping here is deliberate.
            fatalError("TempoLoop couldn't open its database: \(error)")
        }

        let controller = PlaybackController(context: container.mainContext)
        let bridge = WatchBridge(controller: controller)
        bridge.start()

        self.container = container
        _controller = State(initialValue: controller)
        _bridge = State(initialValue: bridge)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(controller)
        }
        .modelContainer(container)
    }
}
