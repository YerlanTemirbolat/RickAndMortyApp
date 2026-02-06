//
//  CachedCharacterRepository.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import SwiftData

// MARK: - Cached Character Repository
/// Network-first repository with SwiftData fallback for offline support
final class CachedCharacterRepository: CharacterRepositoryProtocol {
    private let networkRepository: CharacterRepositoryProtocol
    private let modelContext: ModelContext

    init(networkRepository: CharacterRepositoryProtocol, modelContext: ModelContext) {
        self.networkRepository = networkRepository
        self.modelContext = modelContext
    }

    func getCharacters(page: Int, name: String?) async throws -> PaginatedResponse<Character> {
        do {
            // Try network first
            let response = try await networkRepository.getCharacters(page: page, name: name)

            // Cache results on success
            Task.detached { [weak self] in
                guard let self else { return }
                try? await MainActor.run {
                    try self.modelContext.upsertCharacters(response.results)
                }
            }

            return response
        } catch {
            // Fallback to cache on network failure
            let cachedCharacters = try await MainActor.run {
                try modelContext.fetchCharacters(page: page, name: name)
            }

            guard !cachedCharacters.isEmpty else {
                throw error // Re-throw original error if no cache available
            }

            // Simulate pagination info for cached data
            let totalCount = try await MainActor.run {
                try modelContext.characterCount(name: name)
            }
            let pageSize = 20
            let totalPages = (totalCount + pageSize - 1) / pageSize
            let hasNextPage = page < totalPages

            let info = PageInfo(
                count: totalCount,
                pages: totalPages,
                next: hasNextPage ? "cached://page/\(page + 1)" : nil,
                prev: page > 1 ? "cached://page/\(page - 1)" : nil
            )

            return PaginatedResponse(info: info, results: cachedCharacters)
        }
    }

    func getCharacters(ids: [Int]) async throws -> [Character] {
        do {
            // Try network first
            let characters = try await networkRepository.getCharacters(ids: ids)

            // Cache results on success
            Task.detached { [weak self] in
                guard let self else { return }
                try? await MainActor.run {
                    try self.modelContext.upsertCharacters(characters)
                }
            }

            return characters
        } catch {
            // Fallback to cache on network failure
            let cachedCharacters = try await MainActor.run {
                try modelContext.fetchCharacters(ids: ids)
            }

            guard !cachedCharacters.isEmpty else {
                throw error // Re-throw original error if no cache available
            }

            return cachedCharacters
        }
    }
}
