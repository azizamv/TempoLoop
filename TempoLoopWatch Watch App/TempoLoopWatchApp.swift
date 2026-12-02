//
//  TempoLoopWatchApp.swift
//  TempoLoopWatch Watch App
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import SwiftUI

@main
struct TempoLoopWatchApp: App {
    @State private var remote = WatchRemote()

    var body: some Scene {
        WindowGroup {
            ContentView(remote: remote)
                .task { remote.start() }
        }
    }
}
