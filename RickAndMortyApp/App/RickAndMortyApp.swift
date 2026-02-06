//
//  RickAndMortyApp.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import SwiftData

@main
struct RickAndMortyApp: App {
    @State private var coordinator: AppCoordinator

    init() {
        let modelContext = PersistenceManager.shared.mainContext
        _coordinator = State(initialValue: AppCoordinator(modelContext: modelContext))
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: $coordinator.selectedTab) {
                NavigationStack(path: $coordinator.charactersPath) {
                    CharactersView(
                        navigator: coordinator,
                        repository: coordinator.characterRepository
                    )
                    .navigationDestination(for: Page.self) { page in
                        coordinator.destination(for: page)
                    }
                }
                .tabItem {
                    Label("Characters", systemImage: "person.3.fill")
                }
                .tag(Tab.characters)

                NavigationStack(path: $coordinator.episodesPath) {
                    EpisodesView(
                        navigator: coordinator,
                        repository: coordinator.episodeRepository
                    )
                    .navigationDestination(for: Page.self) { page in
                        coordinator.destination(for: page)
                    }
                }
                .tabItem {
                    Label("Episodes", systemImage: "play.tv.fill")
                }
                .tag(Tab.episodes)

                NavigationStack(path: $coordinator.locationsPath) {
                    LocationsView(
                        navigator: coordinator,
                        repository: coordinator.locationRepository
                    )
                    .navigationDestination(for: Page.self) { page in
                        coordinator.destination(for: page)
                    }
                }
                .tabItem {
                    Label("Locations", systemImage: "map.fill")
                }
                .tag(Tab.locations)

                NavigationStack(path: $coordinator.timelinePath) {
                    TimelineTabView(
                        episodeRepository: coordinator.episodeRepository,
                        characterRepository: coordinator.characterRepository,
                        locationRepository: coordinator.locationRepository,
                        navigator: coordinator
                    )
                    .navigationDestination(for: Page.self) { page in
                        coordinator.destination(for: page)
                    }
                }
                .tabItem {
                    Label("Timeline", systemImage: "wand.and.stars")
                }
                .tag(Tab.timeline)
            }
            .onOpenURL { url in
                handleDeepLink(url)
            }
        }
        .modelContainer(PersistenceManager.shared.container)
    }

    // MARK: - Deep Link Handling
    private func handleDeepLink(_ url: URL) {
        // URL format: rickandmorty://character/{id} or rickandmorty://episode/{id}
        guard url.scheme == "rickandmorty" else { return }

        let pathComponents = url.pathComponents.filter { $0 != "/" }
        guard pathComponents.count >= 2,
              let idString = pathComponents.last,
              let id = Int(idString) else { return }

        let type = pathComponents.first

        Task {
            switch type {
            case "character":
                await navigateToCharacter(id: id)
            case "episode":
                await navigateToEpisode(id: id)
            default:
                break
            }
        }
    }

    @MainActor
    private func navigateToCharacter(id: Int) async {
        do {
            let characters = try await coordinator.characterRepository.getCharacters(ids: [id])
            if let character = characters.first {
                coordinator.selectedTab = .characters
                coordinator.charactersPath = NavigationPath()
                coordinator.showCharacterDetail(character)
            }
        } catch {
            print("Failed to navigate to character: \(error)")
        }
    }

    @MainActor
    private func navigateToEpisode(id: Int) async {
        do {
            let episodes = try await coordinator.episodeRepository.getEpisodes(ids: [id])
            if let episode = episodes.first {
                coordinator.selectedTab = .episodes
                coordinator.episodesPath = NavigationPath()
                coordinator.showEpisodeDetail(episode)
            }
        } catch {
            print("Failed to navigate to episode: \(error)")
        }
    }
}
