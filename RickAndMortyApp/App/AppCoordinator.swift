//
//  AppCoordinator.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import SwiftData
import Observation

// MARK: - Tab Definition
enum Tab {
    case characters
    case episodes
    case locations
    case timeline
}

// MARK: - Page Definition
enum Page: Hashable {
    case characterDetail(Character)
    case episodeDetail(Episode)
    case locationDetail(Location)
}

// MARK: - Navigation Protocols
protocol CharactersNavigating: AnyObject {
    func showCharacterDetail(_ character: Character)
}

protocol EpisodesNavigating: AnyObject {
    func showEpisodeDetail(_ episode: Episode)
}

protocol LocationsNavigating: AnyObject {
    func showLocationDetail(_ location: Location)
}

// MARK: - App Coordinator
@Observable
final class AppCoordinator: CharactersNavigating, EpisodesNavigating, LocationsNavigating {
    var selectedTab: Tab = .characters
    var charactersPath = NavigationPath()
    var episodesPath = NavigationPath()
    var locationsPath = NavigationPath()
    var timelinePath = NavigationPath()

    let characterRepository: CharacterRepositoryProtocol
    let episodeRepository: EpisodeRepositoryProtocol
    let locationRepository: LocationRepositoryProtocol

    init(modelContext: ModelContext) {
        let networkService = NetworkService()

        // Create network-only repositories
        let networkCharacterRepository = CharacterRepository(networkService: networkService)
        let networkEpisodeRepository = EpisodeRepository(networkService: networkService)
        let networkLocationRepository = LocationRepository(networkService: networkService)

        // Wrap with caching repositories
        self.characterRepository = CachedCharacterRepository(
            networkRepository: networkCharacterRepository,
            modelContext: modelContext
        )
        self.episodeRepository = CachedEpisodeRepository(
            networkRepository: networkEpisodeRepository,
            modelContext: modelContext
        )
        self.locationRepository = CachedLocationRepository(
            networkRepository: networkLocationRepository,
            modelContext: modelContext
        )
    }

    /// Convenience initializer for testing or preview
    init(
        characterRepository: CharacterRepositoryProtocol,
        episodeRepository: EpisodeRepositoryProtocol,
        locationRepository: LocationRepositoryProtocol
    ) {
        self.characterRepository = characterRepository
        self.episodeRepository = episodeRepository
        self.locationRepository = locationRepository
    }

    // MARK: - CharactersNavigating
    func showCharacterDetail(_ character: Character) {
        switch selectedTab {
        case .characters:
            charactersPath.append(Page.characterDetail(character))
        case .episodes:
            episodesPath.append(Page.characterDetail(character))
        case .locations:
            locationsPath.append(Page.characterDetail(character))
        case .timeline:
            timelinePath.append(Page.characterDetail(character))
        }
    }

    // MARK: - EpisodesNavigating
    func showEpisodeDetail(_ episode: Episode) {
        switch selectedTab {
        case .characters:
            charactersPath.append(Page.episodeDetail(episode))
        case .episodes:
            episodesPath.append(Page.episodeDetail(episode))
        case .locations:
            locationsPath.append(Page.episodeDetail(episode))
        case .timeline:
            timelinePath.append(Page.episodeDetail(episode))
        }
    }

    // MARK: - LocationsNavigating
    func showLocationDetail(_ location: Location) {
        switch selectedTab {
        case .characters:
            charactersPath.append(Page.locationDetail(location))
        case .episodes:
            episodesPath.append(Page.locationDetail(location))
        case .locations:
            locationsPath.append(Page.locationDetail(location))
        case .timeline:
            timelinePath.append(Page.locationDetail(location))
        }
    }

    // MARK: - Navigation Destination
    @ViewBuilder
    func destination(for page: Page) -> some View {
        switch page {
        case .characterDetail(let character):
            CharacterDetailView(
                character: character,
                navigator: self,
                episodeRepository: episodeRepository
            )

        case .episodeDetail(let episode):
            EpisodeDetailView(
                episode: episode,
                navigator: self,
                characterRepository: characterRepository
            )

        case .locationDetail(let location):
            LocationDetailView(
                location: location,
                navigator: self,
                characterRepository: characterRepository
            )
        }
    }
}
