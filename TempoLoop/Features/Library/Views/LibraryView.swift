//
//  LibraryView.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct LibraryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Song.dateAdded, order: .reverse) private var songs: [Song]
    @State private var viewModel = LibraryVM()

    var body: some View {
        NavigationStack {
            Group {
                if songs.isEmpty {
                    ContentUnavailableView(
                        "No song",
                        systemImage: "music.note.square.stack.fill",
                        description: Text("Tap the “+” button to add your first song")
                    )
                } else {
                    List(songs) { song in
                        SongRow(song: song)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("My Song")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add song", systemImage: "plus") {
                        viewModel.isImporterPresented = true
                    }
                    .disabled(viewModel.isImporting)
                }
            }
            .fileImporter(
                isPresented: $viewModel.isImporterPresented,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: true
            ) { result in
                Task { await viewModel.handleImport(result, into: modelContext) }
            }
            .alert(
                "Import failed",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { if !$0 { viewModel.errorMessage = nil } }
                ),
                actions: { Button("OK", role: .cancel) {} },
                message: { Text(viewModel.errorMessage ?? "") }
            )
        }
        .tint(.purple)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    LibraryView()
}
