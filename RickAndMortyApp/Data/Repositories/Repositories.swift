//
//  Repositories.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import Foundation

// MARK: - Character Repository Protocol
protocol CharacterRepositoryProtocol {
    func getCharacters(page: Int, name: String?) async throws -> PaginatedResponse<Character>
    func getCharacters(ids: [Int]) async throws -> [Character]
}

// MARK: - Character Repository
final class CharacterRepository: CharacterRepositoryProtocol {
    private let networkService: NetworkServiceProtocol

    init(networkService: NetworkServiceProtocol) {
        self.networkService = networkService
    }

    func getCharacters(page: Int, name: String? = nil) async throws -> PaginatedResponse<Character> {
        var queryItems = [URLQueryItem(name: "page", value: "\(page)")]
        if let name = name, !name.isEmpty {
            queryItems.append(URLQueryItem(name: "name", value: name))
        }

        let endpoint = Endpoint(path: "/character", queryItems: queryItems)
        return try await networkService.request(endpoint)
    }

    func getCharacters(ids: [Int]) async throws -> [Character] {
        guard !ids.isEmpty else { return [] }

        let idsString = ids.map { "\($0)" }.joined(separator: ",")
        let endpoint = Endpoint(path: "/character/\(idsString)")

        if ids.count == 1 {
            let character: Character = try await networkService.request(endpoint)
            return [character]
        } else {
            return try await networkService.request(endpoint)
        }
    }
}

// MARK: - Episode Repository Protocol
protocol EpisodeRepositoryProtocol {
    func getEpisodes(page: Int, name: String?) async throws -> PaginatedResponse<Episode>
    func getEpisodes(ids: [Int]) async throws -> [Episode]
}

// MARK: - Episode Repository
final class EpisodeRepository: EpisodeRepositoryProtocol {
    private let networkService: NetworkServiceProtocol

    init(networkService: NetworkServiceProtocol) {
        self.networkService = networkService
    }

    func getEpisodes(page: Int, name: String? = nil) async throws -> PaginatedResponse<Episode> {
        var queryItems = [URLQueryItem(name: "page", value: "\(page)")]
        if let name = name, !name.isEmpty {
            queryItems.append(URLQueryItem(name: "name", value: name))
        }

        let endpoint = Endpoint(path: "/episode", queryItems: queryItems)
        return try await networkService.request(endpoint)
    }

    func getEpisodes(ids: [Int]) async throws -> [Episode] {
        guard !ids.isEmpty else { return [] }

        let idsString = ids.map { "\($0)" }.joined(separator: ",")
        let endpoint = Endpoint(path: "/episode/\(idsString)")

        if ids.count == 1 {
            let episode: Episode = try await networkService.request(endpoint)
            return [episode]
        } else {
            return try await networkService.request(endpoint)
        }
    }
}

// MARK: - Location Repository Protocol
protocol LocationRepositoryProtocol {
    func getLocations(page: Int, name: String?) async throws -> PaginatedResponse<Location>
}

// MARK: - Location Repository
final class LocationRepository: LocationRepositoryProtocol {
    private let networkService: NetworkServiceProtocol

    init(networkService: NetworkServiceProtocol) {
        self.networkService = networkService
    }

    func getLocations(page: Int, name: String? = nil) async throws -> PaginatedResponse<Location> {
        var queryItems = [URLQueryItem(name: "page", value: "\(page)")]
        if let name = name, !name.isEmpty {
            queryItems.append(URLQueryItem(name: "name", value: name))
        }

        let endpoint = Endpoint(path: "/location", queryItems: queryItems)
        return try await networkService.request(endpoint)
    }
}
