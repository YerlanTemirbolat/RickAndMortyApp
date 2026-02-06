//
//  WidgetDataProvider.swift
//  RickAndMortyWidgets
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import SwiftData

// MARK: - Widget Data Provider
/// Provides data access for widgets using shared SwiftData container
actor WidgetDataProvider {
    static let shared = WidgetDataProvider()

    private let container: ModelContainer?
    private let appGroupIdentifier = "group.Tulip.IO.RickAndMortyApp"

    private init() {
        let schema = Schema([
            CachedCharacter.self,
            CachedEpisode.self,
            CachedLocation.self
        ])

        if let appGroupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            let storeURL = appGroupURL.appendingPathComponent("RickAndMorty.store")
            let config = ModelConfiguration(schema: schema, url: storeURL, allowsSave: false)

            do {
                container = try ModelContainer(for: schema, configurations: [config])
            } catch {
                print("Failed to create ModelContainer for widget: \(error)")
                container = nil
            }
        } else {
            container = nil
        }
    }

    // MARK: - Character Data

    /// Fetches a random character from the cache
    @MainActor
    func getRandomCharacter() -> WidgetCharacter? {
        guard let container else { return nil }

        let context = container.mainContext
        let descriptor = FetchDescriptor<CachedCharacter>()

        do {
            let characters = try context.fetch(descriptor)
            guard !characters.isEmpty else { return nil }

            let randomIndex = Int.random(in: 0..<characters.count)
            let cached = characters[randomIndex]

            return WidgetCharacter(
                id: cached.id,
                name: cached.name,
                status: cached.statusRaw,
                species: cached.species,
                imageURL: cached.image
            )
        } catch {
            print("Failed to fetch random character: \(error)")
            return nil
        }
    }

    /// Fetches the character of the day (deterministic based on day)
    @MainActor
    func getCharacterOfDay() -> WidgetCharacter? {
        guard let container else { return nil }

        let context = container.mainContext
        let descriptor = FetchDescriptor<CachedCharacter>(sortBy: [SortDescriptor(\.id)])

        do {
            let characters = try context.fetch(descriptor)
            guard !characters.isEmpty else { return nil }

            // Use day of year as seed for deterministic selection
            let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
            let index = (dayOfYear - 1) % characters.count
            let cached = characters[index]

            return WidgetCharacter(
                id: cached.id,
                name: cached.name,
                status: cached.statusRaw,
                species: cached.species,
                imageURL: cached.image
            )
        } catch {
            print("Failed to fetch character of day: \(error)")
            return nil
        }
    }

    // MARK: - Episode Data

    /// Fetches the latest episode from the cache
    @MainActor
    func getLatestEpisode() -> WidgetEpisode? {
        guard let container else { return nil }

        let context = container.mainContext
        var descriptor = FetchDescriptor<CachedEpisode>(
            sortBy: [SortDescriptor(\.id, order: .reverse)]
        )
        descriptor.fetchLimit = 1

        do {
            let episodes = try context.fetch(descriptor)
            guard let cached = episodes.first else { return nil }

            return WidgetEpisode(
                id: cached.id,
                name: cached.name,
                episode: cached.episode,
                airDate: cached.airDate,
                characterCount: cached.characterURLs.count
            )
        } catch {
            print("Failed to fetch latest episode: \(error)")
            return nil
        }
    }

    // MARK: - Network Fallback

    /// Fetches a random character from API if cache is empty
    func fetchRandomCharacterFromAPI() async -> WidgetCharacter? {
        let randomId = Int.random(in: 1...826) // Rick and Morty has 826 characters
        let urlString = "https://rickandmortyapi.com/api/character/\(randomId)"

        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let character = try JSONDecoder().decode(APICharacter.self, from: data)

            return WidgetCharacter(
                id: character.id,
                name: character.name,
                status: character.status,
                species: character.species,
                imageURL: character.image
            )
        } catch {
            print("Failed to fetch character from API: \(error)")
            return nil
        }
    }

    /// Fetches the latest episode from API if cache is empty
    func fetchLatestEpisodeFromAPI() async -> WidgetEpisode? {
        let urlString = "https://rickandmortyapi.com/api/episode"

        guard let url = URL(string: urlString) else { return nil }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(APIEpisodeResponse.self, from: data)

            guard let latest = response.results.last else { return nil }

            return WidgetEpisode(
                id: latest.id,
                name: latest.name,
                episode: latest.episode,
                airDate: latest.airDate,
                characterCount: latest.characters.count
            )
        } catch {
            print("Failed to fetch episode from API: \(error)")
            return nil
        }
    }
}

// MARK: - Widget Data Models
struct WidgetCharacter: Codable {
    let id: Int
    let name: String
    let status: String
    let species: String
    let imageURL: String

    var statusColor: String {
        switch status.lowercased() {
        case "alive": return "green"
        case "dead": return "red"
        default: return "gray"
        }
    }

    var deepLinkURL: URL {
        URL(string: "rickandmorty://character/\(id)")!
    }
}

struct WidgetEpisode: Codable {
    let id: Int
    let name: String
    let episode: String
    let airDate: String
    let characterCount: Int

    var seasonEpisode: String {
        episode
    }

    var deepLinkURL: URL {
        URL(string: "rickandmorty://episode/\(id)")!
    }
}

// MARK: - API Response Models (for network fallback)
private struct APICharacter: Codable {
    let id: Int
    let name: String
    let status: String
    let species: String
    let image: String
}

private struct APIEpisodeResponse: Codable {
    let results: [APIEpisode]
}

private struct APIEpisode: Codable {
    let id: Int
    let name: String
    let episode: String
    let airDate: String
    let characters: [String]

    enum CodingKeys: String, CodingKey {
        case id, name, episode, characters
        case airDate = "air_date"
    }
}

// MARK: - Placeholder Data
extension WidgetCharacter {
    static let placeholder = WidgetCharacter(
        id: 1,
        name: "Rick Sanchez",
        status: "Alive",
        species: "Human",
        imageURL: "https://rickandmortyapi.com/api/character/avatar/1.jpeg"
    )
}

extension WidgetEpisode {
    static let placeholder = WidgetEpisode(
        id: 1,
        name: "Pilot",
        episode: "S01E01",
        airDate: "December 2, 2013",
        characterCount: 19
    )
}
