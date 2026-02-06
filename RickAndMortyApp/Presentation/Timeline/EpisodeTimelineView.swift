//
//  EpisodeTimelineView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import SwiftUI
import Observation

// MARK: - Episode Timeline View Model
@Observable
final class EpisodeTimelineViewModel {
    var episodesBySeason: [Int: [Episode]] = [:]
    var isLoading = false
    var errorMessage: String?

    private let repository: EpisodeRepositoryProtocol
    private let navigator: EpisodesNavigating

    var sortedSeasons: [Int] {
        episodesBySeason.keys.sorted()
    }

    var totalEpisodeCount: Int {
        episodesBySeason.values.reduce(0) { $0 + $1.count }
    }

    init(repository: EpisodeRepositoryProtocol, navigator: EpisodesNavigating) {
        self.repository = repository
        self.navigator = navigator
    }

    func loadAllEpisodes() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil
        episodesBySeason = [:]

        var currentPage = 1
        var hasMorePages = true

        do {
            while hasMorePages {
                let response = try await repository.getEpisodes(page: currentPage, name: nil)

                // Group episodes by season
                for episode in response.results {
                    if let seasonEpisode = episode.seasonEpisode {
                        episodesBySeason[seasonEpisode.season, default: []].append(episode)
                    } else {
                        // Fallback for episodes without season info
                        episodesBySeason[0, default: []].append(episode)
                    }
                }

                hasMorePages = response.info.next != nil
                currentPage += 1
            }

            // Sort episodes within each season
            for (season, episodes) in episodesBySeason {
                episodesBySeason[season] = episodes.sorted { $0.id < $1.id }
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func selectEpisode(_ episode: Episode) {
        navigator.showEpisodeDetail(episode)
    }
}

// MARK: - Episode Timeline View
struct EpisodeTimelineView: View {
    @State private var viewModel: EpisodeTimelineViewModel

    init(repository: EpisodeRepositoryProtocol, navigator: EpisodesNavigating) {
        _viewModel = State(initialValue: EpisodeTimelineViewModel(
            repository: repository,
            navigator: navigator
        ))
    }

    var body: some View {
        ZStack {
            if viewModel.isLoading && viewModel.episodesBySeason.isEmpty {
                TimelineLoadingOverlay(message: "Loading all episodes...")
            } else if let errorMessage = viewModel.errorMessage, viewModel.episodesBySeason.isEmpty {
                TimelineEmptyView(
                    title: "Failed to Load",
                    message: errorMessage,
                    systemImage: "exclamationmark.triangle",
                    action: { Task { await viewModel.loadAllEpisodes() } },
                    actionTitle: "Try Again"
                )
            } else if viewModel.episodesBySeason.isEmpty {
                TimelineEmptyView(
                    title: "No Episodes",
                    message: "No episodes found in the multiverse",
                    systemImage: "play.tv"
                )
            } else {
                timelineContent
            }
        }
        .task {
            if viewModel.episodesBySeason.isEmpty {
                await viewModel.loadAllEpisodes()
            }
        }
    }

    private var timelineContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with episode count
            HStack {
                Text("\(viewModel.totalEpisodeCount) Episodes")
                    .font(.headline)

                Spacer()

                Text("\(viewModel.sortedSeasons.count) Seasons")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding()

            // Horizontal scrolling timeline
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 24) {
                    ForEach(viewModel.sortedSeasons, id: \.self) { season in
                        seasonColumn(for: season)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
        }
    }

    private func seasonColumn(for season: Int) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            // Season Header
            HStack {
                SeasonBadge(season: season)
                Text("Season \(season)")
                    .font(.headline)
            }
            .padding(.bottom, 4)

            // Episodes in this season
            if let episodes = viewModel.episodesBySeason[season] {
                VStack(spacing: 8) {
                    ForEach(episodes) { episode in
                        EpisodeTimelineCard(episode: episode)
                            .onTapGesture {
                                viewModel.selectEpisode(episode)
                            }
                    }
                }
            }
        }
        .frame(width: 160)
    }
}
