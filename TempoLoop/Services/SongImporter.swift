//
//  SongImporter.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import AVFoundation

nonisolated struct ImportedAudio: Sendable {
    let id: UUID
    let title: String
    let artist: String
    let fileName: String
    let duration: TimeInterval
}

nonisolated enum SongImportError: LocalizedError {
    case cannotCopyFile
    case protectedContent
    case notPlayable

    var errorDescription: String? {
        switch self {
        case .cannotCopyFile:
            "We couldn't read that file. Please try again."
        case .protectedContent:
            "This song is copy-protected (for example, an Apple Music download) and can't be imported. Use a DRM-free audio file."
        case .notPlayable:
            "This file couldn't be played. Choose a different audio file."
        }
    }
}

nonisolated struct SongImporter: Sendable {
    let store: SongFileStore

    @concurrent
    func importSong(from sourceURL: URL) async throws -> ImportedAudio {
        let didStartAccess = sourceURL.startAccessingSecurityScopedResource()
        defer { if didStartAccess { sourceURL.stopAccessingSecurityScopedResource() } }

        let id = UUID()
        let ext = sourceURL.pathExtension
        let fileName = ext.isEmpty ? id.uuidString : "\(id.uuidString).\(ext)"
        let destination = store.url(for: fileName)

        do {
            try FileManager.default.copyItem(at: sourceURL, to: destination)
        } catch {
            throw SongImportError.cannotCopyFile
        }

        do {
            let asset = AVURLAsset(url: destination)

            guard try await asset.load(.isPlayable) else { throw SongImportError.notPlayable }
            if try await asset.load(.hasProtectedContent) { throw SongImportError.protectedContent }

            let duration = try await asset.load(.duration).seconds
            guard duration.isFinite, duration > 0 else { throw SongImportError.notPlayable }

            let title = await metadataString(in: asset, for: .commonIdentifierTitle)
                ?? sourceURL.deletingPathExtension().lastPathComponent
            let artist = await metadataString(in: asset, for: .commonIdentifierArtist)
                ?? "Unknown Artist"

            return ImportedAudio(id: id, title: title, artist: artist, fileName: fileName, duration: duration)
        } catch {
            // Don't leave a half-imported file behind.
            try? FileManager.default.removeItem(at: destination)
            throw error
        }
    }

    private func metadataString(in asset: AVURLAsset, for identifier: AVMetadataIdentifier) async -> String? {
        guard let metadata = try? await asset.load(.metadata) else { return nil }
        let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: identifier)
        guard let item = items.first else { return nil }
        return try? await item.load(.stringValue)
    }
}
