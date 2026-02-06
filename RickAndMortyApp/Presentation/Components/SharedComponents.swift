//
//  SharedComponents.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI

// MARK: - Error View Component
struct ErrorView: View {
    let message: String
    let retryAction: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(.orange)

            Text("Oops!")
                .font(.title)
                .fontWeight(.bold)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            Button(action: retryAction) {
                Label("Try Again", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.blue)
                    .cornerRadius(10)
            }
        }
        .padding()
    }
}

// MARK: - Cached Async Image
/// An image view that loads images from cache first, falling back to network
struct CachedAsyncImage<Placeholder: View>: View {
    let url: URL?
    let placeholder: () -> Placeholder

    @State private var image: UIImage?
    @State private var isLoading = false

    init(url: URL?, @ViewBuilder placeholder: @escaping () -> Placeholder) {
        self.url = url
        self.placeholder = placeholder
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
            } else {
                placeholder()
                    .overlay {
                        if isLoading {
                            ProgressView()
                        }
                    }
            }
        }
        .task(id: url) {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard let url else { return }

        isLoading = true
        defer { isLoading = false }

        // Try to get from cache
        if let cachedImage = await ImageCacheService.shared.cachedImage(for: url) {
            self.image = cachedImage
            return
        }

        // Download and cache
        do {
            let downloadedImage = try await ImageCacheService.shared.downloadAndCache(from: url)
            self.image = downloadedImage
        } catch {
            // Image loading failed, keep showing placeholder
            print("Failed to load image: \(error)")
        }
    }
}

// MARK: - Convenience initializer for CachedAsyncImage with default placeholder
extension CachedAsyncImage where Placeholder == Color {
    init(url: URL?) {
        self.init(url: url) {
            Color.gray.opacity(0.3)
        }
    }
}
