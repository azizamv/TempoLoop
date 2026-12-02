//
//  NowPlayingView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI
import TempoLoopShared

struct NowPlayingView: View {
    let viewModel: WatchVM

    var body: some View {
        Group {
            if let song = viewModel.snapshot.currentSong {
                VStack(spacing: 8) {
                    VStack(spacing: 0) {
                        Text(song.title).font(.headline).lineLimit(1)
                        Text(song.artist).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                    .accessibilityElement(children: .combine)

                    HStack(spacing: 12) {
                        Button("Back 5 seconds", systemImage: "gobackward.5") {
                            viewModel.skipBackward()
                        }
                        .labelStyle(.iconOnly)

                        Button {
                            viewModel.togglePlayPause()
                        } label: {
                            Image(systemName: viewModel.snapshot.isPlaying ? "pause.fill" : "play.fill")
                                .font(.title3)
                        }
                        .buttonStyle(.borderedProminent)
                        .clipShape(Circle())
                        .accessibilityLabel(viewModel.snapshot.isPlaying ? "Pause" : "Play")

                        Button("Forward 5 seconds", systemImage: "goforward.5") {
                            viewModel.skipForward()
                        }
                        .labelStyle(.iconOnly)
                    }

                    HStack(spacing: 4) {
                        ForEach(viewModel.speedOptions, id: \.self) { speed in
                            Button(WatchVM.speedLabel(speed)) {
                                viewModel.setSpeed(speed)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(speed == viewModel.snapshot.speed ? .purple : .gray.opacity(0.4))
                            .font(.caption2)
                            .accessibilityLabel("Speed \(WatchVM.speedLabel(speed))")
                            .accessibilityAddTraits(speed == viewModel.snapshot.speed ? .isSelected : [])
                        }
                    }

                    if let message = viewModel.statusMessage {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            } else {
                ContentUnavailableView(
                    "Nothing playing",
                    systemImage: "music.note",
                    description: Text("Choose a song from the list")
                )
            }
        }
        .navigationTitle("Now Playing")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: WatchRoute.loops) {
                    Image(systemName: "repeat")
                }
                .accessibilityLabel("A-B Loop")
            }
        }
    }
}
