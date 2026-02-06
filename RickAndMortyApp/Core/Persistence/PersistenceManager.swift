//
//  PersistenceManager.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import SwiftData

// MARK: - Persistence Manager
@MainActor
final class PersistenceManager {
    static let shared = PersistenceManager()

    let container: ModelContainer

    /// App Group identifier for sharing data with widgets
    static let appGroupIdentifier = "group.Tulip.IO.RickAndMortyApp"

    private init() {
        let schema = Schema([
            CachedCharacter.self,
            CachedEpisode.self,
            CachedLocation.self
        ])

        let modelConfiguration: ModelConfiguration

        // Try to use App Group container for widget data sharing
        if let appGroupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroupIdentifier
        ) {
            let storeURL = appGroupURL.appendingPathComponent("RickAndMorty.store")
            modelConfiguration = ModelConfiguration(
                schema: schema,
                url: storeURL,
                allowsSave: true
            )
        } else {
            // Fallback to default location if App Group is not available
            modelConfiguration = ModelConfiguration(
                schema: schema,
                allowsSave: true
            )
        }

        do {
            container = try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    /// Creates a new ModelContext for background operations
    var mainContext: ModelContext {
        container.mainContext
    }

    /// Creates a new background context for concurrent operations
    func newBackgroundContext() -> ModelContext {
        ModelContext(container)
    }
}

// MARK: - Convenience Extensions for SwiftData Operations
extension ModelContext {
    /// Upserts a character - updates if exists, inserts if not
    func upsertCharacter(_ character: Character) throws {
        let id = character.id
        let descriptor = FetchDescriptor<CachedCharacter>(
            predicate: #Predicate { $0.id == id }
        )

        if let existing = try fetch(descriptor).first {
            existing.update(from: character)
        } else {
            insert(CachedCharacter(from: character))
        }
    }

    /// Upserts multiple characters
    func upsertCharacters(_ characters: [Character]) throws {
        for character in characters {
            try upsertCharacter(character)
        }
        try save()
    }

    /// Upserts an episode - updates if exists, inserts if not
    func upsertEpisode(_ episode: Episode) throws {
        let id = episode.id
        let descriptor = FetchDescriptor<CachedEpisode>(
            predicate: #Predicate { $0.id == id }
        )

        if let existing = try fetch(descriptor).first {
            existing.update(from: episode)
        } else {
            insert(CachedEpisode(from: episode))
        }
    }

    /// Upserts multiple episodes
    func upsertEpisodes(_ episodes: [Episode]) throws {
        for episode in episodes {
            try upsertEpisode(episode)
        }
        try save()
    }

    /// Upserts a location - updates if exists, inserts if not
    func upsertLocation(_ location: Location) throws {
        let id = location.id
        let descriptor = FetchDescriptor<CachedLocation>(
            predicate: #Predicate { $0.id == id }
        )

        if let existing = try fetch(descriptor).first {
            existing.update(from: location)
        } else {
            insert(CachedLocation(from: location))
        }
    }

    /// Upserts multiple locations
    func upsertLocations(_ locations: [Location]) throws {
        for location in locations {
            try upsertLocation(location)
        }
        try save()
    }

    /// Fetches characters by IDs
    func fetchCharacters(ids: [Int]) throws -> [Character] {
        let descriptor = FetchDescriptor<CachedCharacter>(
            predicate: #Predicate { ids.contains($0.id) },
            sortBy: [SortDescriptor(\.id)]
        )
        return try fetch(descriptor).map { $0.toDomainEntity() }
    }

    /// Fetches all cached characters with pagination simulation
    func fetchCharacters(page: Int, pageSize: Int = 20, name: String? = nil) throws -> [Character] {
        var descriptor = FetchDescriptor<CachedCharacter>(
            sortBy: [SortDescriptor(\.id)]
        )

        if let name = name, !name.isEmpty {
            let lowercaseName = name.lowercased()
            descriptor.predicate = #Predicate { character in
                character.name.localizedStandardContains(lowercaseName)
            }
        }

        descriptor.fetchOffset = (page - 1) * pageSize
        descriptor.fetchLimit = pageSize

        return try fetch(descriptor).map { $0.toDomainEntity() }
    }

    /// Fetches episodes by IDs
    func fetchEpisodes(ids: [Int]) throws -> [Episode] {
        let descriptor = FetchDescriptor<CachedEpisode>(
            predicate: #Predicate { ids.contains($0.id) },
            sortBy: [SortDescriptor(\.id)]
        )
        return try fetch(descriptor).map { $0.toDomainEntity() }
    }

    /// Fetches all cached episodes with pagination simulation
    func fetchEpisodes(page: Int, pageSize: Int = 20, name: String? = nil) throws -> [Episode] {
        var descriptor = FetchDescriptor<CachedEpisode>(
            sortBy: [SortDescriptor(\.id)]
        )

        if let name = name, !name.isEmpty {
            let lowercaseName = name.lowercased()
            descriptor.predicate = #Predicate { episode in
                episode.name.localizedStandardContains(lowercaseName)
            }
        }

        descriptor.fetchOffset = (page - 1) * pageSize
        descriptor.fetchLimit = pageSize

        return try fetch(descriptor).map { $0.toDomainEntity() }
    }

    /// Fetches locations by IDs
    func fetchLocations(ids: [Int]) throws -> [Location] {
        let descriptor = FetchDescriptor<CachedLocation>(
            predicate: #Predicate { ids.contains($0.id) },
            sortBy: [SortDescriptor(\.id)]
        )
        return try fetch(descriptor).map { $0.toDomainEntity() }
    }

    /// Fetches all cached locations with pagination simulation
    func fetchLocations(page: Int, pageSize: Int = 20, name: String? = nil) throws -> [Location] {
        var descriptor = FetchDescriptor<CachedLocation>(
            sortBy: [SortDescriptor(\.id)]
        )

        if let name = name, !name.isEmpty {
            let lowercaseName = name.lowercased()
            descriptor.predicate = #Predicate { location in
                location.name.localizedStandardContains(lowercaseName)
            }
        }

        descriptor.fetchOffset = (page - 1) * pageSize
        descriptor.fetchLimit = pageSize

        return try fetch(descriptor).map { $0.toDomainEntity() }
    }

    /// Returns total count for characters
    func characterCount(name: String? = nil) throws -> Int {
        var descriptor = FetchDescriptor<CachedCharacter>()
        if let name = name, !name.isEmpty {
            let lowercaseName = name.lowercased()
            descriptor.predicate = #Predicate { character in
                character.name.localizedStandardContains(lowercaseName)
            }
        }
        return try fetchCount(descriptor)
    }

    /// Returns total count for episodes
    func episodeCount(name: String? = nil) throws -> Int {
        var descriptor = FetchDescriptor<CachedEpisode>()
        if let name = name, !name.isEmpty {
            let lowercaseName = name.lowercased()
            descriptor.predicate = #Predicate { episode in
                episode.name.localizedStandardContains(lowercaseName)
            }
        }
        return try fetchCount(descriptor)
    }

    /// Returns total count for locations
    func locationCount(name: String? = nil) throws -> Int {
        var descriptor = FetchDescriptor<CachedLocation>()
        if let name = name, !name.isEmpty {
            let lowercaseName = name.lowercased()
            descriptor.predicate = #Predicate { location in
                location.name.localizedStandardContains(lowercaseName)
            }
        }
        return try fetchCount(descriptor)
    }
}
