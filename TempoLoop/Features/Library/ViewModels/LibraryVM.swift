//
//  LibraryVM.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class LibraryVM {
    var isImporterPresented = false
    var isImporting = false
    var errorMessage: String?

    private let importer: SongImporter?

    init(importer: SongImporter? = nil) {
        self.importer = importer ?? (try? SongFileStore()).map { SongImporter(store: $0) }
    }

    func handleImport(_ result: Result<[URL], Error>, into context: ModelContext) async {
        switch result {
        case .failure(let error):
            if (error as? CocoaError)?.code == .userCancelled { return }
            errorMessage = error.localizedDescription

        case .success(let urls):
            guard let importer else {
                errorMessage = "couldn't prepare its storage folder."
                return
            }
            isImporting = true
            defer { isImporting = false }

            for url in urls {
                do {
                    let audio = try await importer.importSong(from: url)
                    context.insert(Song(
                        id: audio.id,
                        title: audio.title,
                        artist: audio.artist,
                        fileName: audio.fileName,
                        duration: audio.duration
                    ))
                } catch {
                    errorMessage = error.localizedDescription
                }
            }

            do {
                try context.save()
            } catch {
                errorMessage = "The songs were imported but couldn't be saved: \(error.localizedDescription)"
            }
        }
    }
}
