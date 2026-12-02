//
//  ContentView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var coordinator = AppCoordinator()

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            LibraryView { songID in
                coordinator.showPlayer(for: songID)
            }
            .navigationDestination(for: AppCoordinator.Route.self) { route in
                switch route {
                case .player(let songID):
                    PlayerView(songID: songID)
                }
            }
        }
        .tint(.purple)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Song.self, Loop.self], inMemory: true)
}
