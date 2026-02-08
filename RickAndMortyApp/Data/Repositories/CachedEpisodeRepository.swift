//
//  CachedEpisodeRepository.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import SwiftData

// MARK: - Cached Episode Repository
/// Network-first repository with SwiftData fallback for offline support
final class CachedEpisodeRepository: EpisodeRepositoryProtocol {
    private let networkRepository: EpisodeRepositoryProtocol
    private let modelContext: ModelContext

    init(networkRepository: EpisodeRepositoryProtocol, modelContext: ModelContext) {
        self.networkRepository = networkRepository
        self.modelContext = modelContext
    }

    func getEpisodes(page: Int, name: String?) async throws -> PaginatedResponse<Episode> {
        do {
            // Try network first
            let response = try await networkRepository.getEpisodes(page: page, name: name)

            // Cache results on success
            Task.detached { [weak self] in
                guard let self else { return }
                try? await MainActor.run {
                    try self.modelContext.upsertEpisodes(response.results)
                }
            }

            return response
        } catch {
            // Fallback to cache on network failure
            let cachedEpisodes = try await MainActor.run {
                try modelContext.fetchEpisodes(page: page, name: name)
            }

            guard !cachedEpisodes.isEmpty else {
                throw error // Re-throw original error if no cache available
            }

            // Simulate pagination info for cached data
            let totalCount = try await MainActor.run {
                try modelContext.episodeCount(name: name)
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

            return PaginatedResponse(info: info, results: cachedEpisodes)
        }
    }

    func getEpisodes(ids: [Int]) async throws -> [Episode] {
        do {
            // Try network first
            let episodes = try await networkRepository.getEpisodes(ids: ids)

            // Cache results on success
            Task.detached { [weak self] in
                guard let self else { return }
                try? await MainActor.run {
                    try self.modelContext.upsertEpisodes(episodes)
                }
            }

            return episodes
        } catch {
            // Fallback to cache on network failure
            let cachedEpisodes = try await MainActor.run {
                try modelContext.fetchEpisodes(ids: ids)
            }

            guard !cachedEpisodes.isEmpty else {
                throw error // Re-throw original error if no cache available
            }

            return cachedEpisodes
        }
    }
}
