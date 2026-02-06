//
//  CachedLocationRepository.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import SwiftData

// MARK: - Cached Location Repository
/// Network-first repository with SwiftData fallback for offline support
final class CachedLocationRepository: LocationRepositoryProtocol {
    private let networkRepository: LocationRepositoryProtocol
    private let modelContext: ModelContext

    init(networkRepository: LocationRepositoryProtocol, modelContext: ModelContext) {
        self.networkRepository = networkRepository
        self.modelContext = modelContext
    }

    func getLocations(page: Int, name: String?) async throws -> PaginatedResponse<Location> {
        do {
            // Try network first
            let response = try await networkRepository.getLocations(page: page, name: name)

            // Cache results on success
            Task.detached { [weak self] in
                guard let self else { return }
                try? await MainActor.run {
                    try self.modelContext.upsertLocations(response.results)
                }
            }

            return response
        } catch {
            // Fallback to cache on network failure
            let cachedLocations = try await MainActor.run {
                try modelContext.fetchLocations(page: page, name: name)
            }

            guard !cachedLocations.isEmpty else {
                throw error // Re-throw original error if no cache available
            }

            // Simulate pagination info for cached data
            let totalCount = try await MainActor.run {
                try modelContext.locationCount(name: name)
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

            return PaginatedResponse(info: info, results: cachedLocations)
        }
    }
}
