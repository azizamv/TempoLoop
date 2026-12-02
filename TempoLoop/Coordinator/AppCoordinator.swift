//
//  AppCoordinator.swift
//  TempoLoop
//
//  Created by Putri Aziza Mufva on 02/12/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class AppCoordinator {
    enum Route: Hashable {
        case player(songID: UUID)
    }

    var path: [Route] = []

    func showPlayer(for songID: UUID) {
        path.append(.player(songID: songID))
    }

    func popToLibrary() {
        path.removeAll()
    }
}
