//
//  SongListView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI
import TempoLoopShared

struct SongListView: View {
    let viewModel: WatchVM
    let onSongChosen: () -> Void

    var body: some View {
        List {
            if viewModel.songs.isEmpty {
                ContentUnavailableView(
                    "No song",
                    systemImage: "music.note",
                    description: Text(viewModel.isReachable
                        ? "Add songs in TempoLoop on your iPhone"
                        : "Open TempoLoop on your iPhone")
                )
            } else {
                ForEach(viewModel.songs) { song in
                    Button {
                        viewModel.select(song)
                        onSongChosen()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(song.title).font(.headline).lineLimit(1)
                            Text(song.artist).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }

                if let message = viewModel.statusMessage {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("TempoLoop")
        .onAppear { viewModel.refresh() }
    }
}
