//
//  PlaybackTestView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import SwiftUI
import SwiftData
import TempoLoopShared

/// temporary
struct PlaybackTestView: View {
    @Query private var songs: [Song]
    @State private var playback = PlaybackService()
    @State private var errorMessage: String?
    @State private var pointA: TimeInterval? // temporary

    init(songID: UUID) {
        _songs = Query(filter: #Predicate<Song> { $0.id == songID })
    }

    var body: some View {
        VStack(spacing: 24) {
            Text(songs.first?.title ?? "Song not found")
                .font(.title2.bold())

            TimelineView(.periodic(from: .now, by: 0.1)) { _ in
                Text("\(format(playback.currentTime)) / \(format(playback.duration))")
                    .monospacedDigit()
            }

            HStack(spacing: 32) {
                Button("Back 5 seconds", systemImage: "gobackward.5") {
                    playback.skip(by: -5)
                }
                Button(
                    playback.isPlaying ? "Pause" : "Play",
                    systemImage: playback.isPlaying ? "pause.circle.fill" : "play.circle.fill"
                ) {
                    do { try playback.togglePlayPause() } catch { errorMessage = error.localizedDescription }
                }
                Button("Forward 5 seconds", systemImage: "goforward.5") {
                    playback.skip(by: 5)
                }
            }
            .labelStyle(.iconOnly)
            .font(.largeTitle)

            Button("Restart") { playback.seek(to: 0) }
            
            Picker("Speed", selection: Binding(
                get: { playback.speed },
                set: { playback.setSpeed($0) }
            )) {
                ForEach(PlaybackSpeed.options, id: \.self) { value in
                    Text("\(value, format: .number)x").tag(value)
                }
            }
            .pickerStyle(.segmented)
            
            VStack(spacing: 12) {
                HStack {
                    Button("Mark A") { pointA = playback.currentTime }
                    Button("Mark B and loop") {
                        guard let a = pointA else { errorMessage = "Mark A first."; return }
                        do {
                            try playback.setLoop(start: a, end: playback.currentTime)
                            errorMessage = nil
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                    Button("Clear loop") { playback.clearLoop() }
                }
                .buttonStyle(.bordered)

                if let loop = playback.loop {
                    Text("Loop: \(format(loop.start)) – \(format(loop.end))")
                        .foregroundStyle(.purple)
                } else if let pointA {
                    Text("A marked at \(format(pointA))")
                }
            }

            if let errorMessage {
                Text(errorMessage).foregroundStyle(.red)
            }
        }
        .padding()
        .task { loadSong() }
        .onDisappear { playback.stop() }
    }

    private func loadSong() {
        guard let song = songs.first else { return }
        do {
            let store = try SongFileStore()
            try playback.load(url: store.url(for: song.fileName))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func format(_ time: TimeInterval) -> String {
        let seconds = Int(time)
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
