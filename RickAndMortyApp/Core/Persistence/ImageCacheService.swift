//
//  ImageCacheService.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import UIKit
import CryptoKit

// MARK: - Image Cache Constants
enum ImageCacheConstants {
    /// App Group identifier for sharing data with widgets
    static let appGroupIdentifier = "group.Tulip.IO.RickAndMortyApp"
}

// MARK: - Image Cache Service
actor ImageCacheService {
    static let shared = ImageCacheService()

    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let memoryCache = NSCache<NSString, UIImage>()

    /// Maximum memory cache size (50 images)
    private let memoryCacheLimit = 50

    private init() {
        // Use App Group container if available, otherwise use standard caches directory
        if let appGroupURL = fileManager.containerURL(
            forSecurityApplicationGroupIdentifier: ImageCacheConstants.appGroupIdentifier
        ) {
            cacheDirectory = appGroupURL.appendingPathComponent("ImageCache", isDirectory: true)
        } else {
            let cachesURL = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
            cacheDirectory = cachesURL.appendingPathComponent("ImageCache", isDirectory: true)
        }

        // Create cache directory if needed
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)

        // Configure memory cache
        memoryCache.countLimit = memoryCacheLimit
    }

    // MARK: - Public Interface

    /// Returns cached image for URL if available
    func cachedImage(for url: URL) -> UIImage? {
        let key = cacheKey(for: url)

        // Check memory cache first
        if let memoryImage = memoryCache.object(forKey: key as NSString) {
            return memoryImage
        }

        // Check disk cache
        let fileURL = cacheFileURL(for: key)
        guard fileManager.fileExists(atPath: fileURL.path),
              let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }

        // Store in memory cache for faster subsequent access
        memoryCache.setObject(image, forKey: key as NSString)

        return image
    }

    /// Caches image data for URL
    func cacheImage(_ data: Data, for url: URL) {
        let key = cacheKey(for: url)
        let fileURL = cacheFileURL(for: key)

        // Write to disk
        try? data.write(to: fileURL)

        // Store in memory cache
        if let image = UIImage(data: data) {
            memoryCache.setObject(image, forKey: key as NSString)
        }
    }

    /// Downloads and caches an image from URL
    func downloadAndCache(from url: URL) async throws -> UIImage {
        // Check cache first
        if let cached = cachedImage(for: url) {
            return cached
        }

        // Download image
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw ImageCacheError.downloadFailed
        }

        guard let image = UIImage(data: data) else {
            throw ImageCacheError.invalidImageData
        }

        // Cache the image
        cacheImage(data, for: url)

        return image
    }

    /// Removes cached image for URL
    func removeImage(for url: URL) {
        let key = cacheKey(for: url)
        let fileURL = cacheFileURL(for: key)

        // Remove from memory cache
        memoryCache.removeObject(forKey: key as NSString)

        // Remove from disk
        try? fileManager.removeItem(at: fileURL)
    }

    /// Clears all cached images
    func clearCache() {
        // Clear memory cache
        memoryCache.removeAllObjects()

        // Clear disk cache
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    /// Returns the total size of the disk cache in bytes
    func diskCacheSize() -> Int64 {
        guard let files = try? fileManager.contentsOfDirectory(
            at: cacheDirectory,
            includingPropertiesForKeys: [.fileSizeKey]
        ) else {
            return 0
        }

        return files.reduce(0) { total, fileURL in
            let fileSize = (try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            return total + Int64(fileSize)
        }
    }

    // MARK: - Private Helpers

    private func cacheKey(for url: URL) -> String {
        // Use SHA256 hash of URL string as cache key
        let data = Data(url.absoluteString.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    private func cacheFileURL(for key: String) -> URL {
        cacheDirectory.appendingPathComponent(key)
    }
}

// MARK: - Image Cache Errors
enum ImageCacheError: LocalizedError {
    case downloadFailed
    case invalidImageData

    var errorDescription: String? {
        switch self {
        case .downloadFailed:
            return "Failed to download image"
        case .invalidImageData:
            return "Invalid image data"
        }
    }
}
