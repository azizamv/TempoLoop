//
//  ContentView.swift
//  TempoLoopWatch Watch App
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import SwiftUI

enum WatchRoute: Hashable {
    case nowPlaying
    case loops
}

struct ContentView: View {
    @State private var viewModel: WatchVM
    @State private var path: [WatchRoute] = []

    init(remote: WatchRemote) {
        _viewModel = State(initialValue: WatchVM(remote: remote))
    }

    var body: some View {
        NavigationStack(path: $path) {
            SongListView(viewModel: viewModel) {
                path.append(.nowPlaying)
            }
            .navigationDestination(for: WatchRoute.self) { route in
                switch route {
                case .nowPlaying: NowPlayingView(viewModel: viewModel)
                case .loops: LoopView(viewModel: viewModel)
                }
            }
        }
        .tint(.purple)
    }
}
