//
//  PlayerView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import SwiftUI
import SwiftData
import TempoLoopShared

struct PlayerView: View {
    @Environment(PlaybackController.self) private var controller
    @Query private var songs: [Song]

    init(songID: UUID) {
        _songs = Query(filter: #Predicate<Song> { $0.id == songID })
    }

    var body: some View {
        if let song = songs.first {
            PlayerContentView(song: song, controller: controller)
        } else {
            ContentUnavailableView("Song not found", systemImage: "questionmark.circle")
        }
    }
}

private struct PlayerContentView: View {
    @State private var viewModel: PlayerVM

    init(song: Song, controller: PlaybackController) {
        _viewModel = State(initialValue: PlayerVM(song: song, controller: controller))
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrubberView(viewModel: viewModel)
                .padding(.horizontal)
                .padding(.top, 8)

            TransportControls(viewModel: viewModel)
                .padding(.vertical, 16)

            Divider()

            if viewModel.isAddingLoop {
                AddLoopForm(viewModel: viewModel)
            } else {
                LoopListSection(viewModel: viewModel)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(viewModel.isAddingLoop)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(viewModel.song.title).font(.headline)
                    Text(viewModel.song.artist).font(.caption).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
            ToolbarItem(placement: .cancellationAction) {
                if viewModel.isAddingLoop {
                    Button("Cancel", systemImage: "chevron.left") { viewModel.cancelAddingLoop() }
                }
            }
            ToolbarItem(placement: .primaryAction) {
                if viewModel.isAddingLoop {
                    Button("Save loop", systemImage: "checkmark") { viewModel.saveDraft() }
                        .disabled(viewModel.draftRegion == nil)
                } else {
                    speedMenu
                }
            }
        }
        .task {
            viewModel.prepare()
            await viewModel.loadWaveform()
        }
        .onDisappear { viewModel.didLeaveScreen() }
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("OK", role: .cancel) {} },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    private var speedMenu: some View {
        Menu {
            Picker("Speed", selection: Binding(
                get: { viewModel.playback.speed },
                set: { viewModel.playback.setSpeed($0) }
            )) {
                ForEach(PlaybackSpeed.options, id: \.self) { value in
                    Text("\(value, format: .number)x").tag(value)
                }
            }
        } label: {
            Text("\(viewModel.playback.speed, format: .number)x")
        }
        .accessibilityLabel("Playback speed")
    }
}
