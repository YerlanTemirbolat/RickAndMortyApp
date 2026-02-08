//
//  EpisodesView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import Observation

// MARK: - Episodes View Model
@Observable
final class EpisodesViewModel {
    var episodes: [Episode] = []
    var isLoading = false
    var errorMessage: String?
    var searchText = ""

    private let navigator: EpisodesNavigating
    private let repository: EpisodeRepositoryProtocol
    private var currentPage = 1
    private var hasMorePages = true
    private var searchTask: Task<Void, Never>?

    init(navigator: EpisodesNavigating, repository: EpisodeRepositoryProtocol) {
        self.navigator = navigator
        self.repository = repository
    }

    func loadEpisodes() async {
        guard !isLoading && hasMorePages else { return }

        isLoading = true
        errorMessage = nil

        let searchQuery = searchText.isEmpty ? nil : searchText

        do {
            let response = try await repository.getEpisodes(page: currentPage, name: searchQuery)
            episodes.append(contentsOf: response.results)
            hasMorePages = response.info.next != nil
            currentPage += 1
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func resetAndLoad() async {
        currentPage = 1
        hasMorePages = true
        episodes.removeAll()
        await loadEpisodes()
    }

    func onSearchTextChanged() {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            await resetAndLoad()
        }
    }

    func selectEpisode(_ episode: Episode) {
        navigator.showEpisodeDetail(episode)
    }
}

// MARK: - Episodes View
struct EpisodesView: View {
    @State private var viewModel: EpisodesViewModel

    init(navigator: EpisodesNavigating, repository: EpisodeRepositoryProtocol) {
        _viewModel = State(initialValue: EpisodesViewModel(
            navigator: navigator,
            repository: repository
        ))
    }

    var body: some View {
        ZStack {
            if viewModel.episodes.isEmpty && viewModel.isLoading {
                ProgressView("Loading episodes...")
            } else if let errorMessage = viewModel.errorMessage, viewModel.episodes.isEmpty {
                ErrorView(message: errorMessage) {
                    Task { await viewModel.resetAndLoad() }
                }
            } else {
                episodesList
            }
        }
        .navigationTitle("Episodes")
        .searchable(text: $viewModel.searchText, prompt: "Search episodes")
        .onChange(of: viewModel.searchText) { _, _ in
            viewModel.onSearchTextChanged()
        }
        .task {
            await viewModel.loadEpisodes()
        }
    }

    private var episodesList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.episodes) { episode in
                    EpisodeRow(episode: episode)
                        .onTapGesture {
                            viewModel.selectEpisode(episode)
                        }
                        .onAppear {
                            if episode == viewModel.episodes.last {
                                Task { await viewModel.loadEpisodes() }
                            }
                        }
                }

                if viewModel.isLoading {
                    ProgressView()
                        .padding()
                }
            }
            .padding()
        }
    }
}

// MARK: - Episode Row
struct EpisodeRow: View {
    let episode: Episode

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue.opacity(0.8), .purple.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)

                if let seasonEpisode = episode.seasonEpisode {
                    VStack(spacing: 2) {
                        Text("S\(seasonEpisode.season)")
                            .font(.caption2)
                            .fontWeight(.bold)
                        Text("E\(seasonEpisode.episode)")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                } else {
                    Text(episode.episode)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(episode.name)
                    .font(.headline)
                    .lineLimit(2)

                Text(episode.airDate)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("\(episode.characters.count) characters")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}
