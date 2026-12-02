//
//  SongFileStore.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 01/12/26.
//

import Foundation

/// Knows where imported audio lives and rebuilds full URLs from file names.
nonisolated struct SongFileStore: Sendable {
    let directory: URL

    init(fileManager: FileManager = .default) throws {
        let base = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        directory = base.appending(path: "Songs", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func url(for fileName: String) -> URL {
        directory.appending(path: fileName, directoryHint: .notDirectory)
    }
}
