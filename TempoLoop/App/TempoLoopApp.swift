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
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [Song.self, Loop.self])
    }
}
