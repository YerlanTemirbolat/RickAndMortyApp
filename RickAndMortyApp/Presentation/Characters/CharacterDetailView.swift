//
//  CharacterDetailView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import Observation

// MARK: - Character Detail View Model
@Observable
final class CharacterDetailViewModel {
    let character: Character
    var episodes: [Episode] = []
    var isLoadingEpisodes = false
    var errorMessage: String?

    private let navigator: EpisodesNavigating
    private let episodeRepository: EpisodeRepositoryProtocol

    init(
        character: Character,
        navigator: EpisodesNavigating,
        episodeRepository: EpisodeRepositoryProtocol
    ) {
        self.character = character
        self.navigator = navigator
        self.episodeRepository = episodeRepository
    }

    func loadEpisodes() async {
        let episodeIds = character.episode.extractedIds
        guard !episodeIds.isEmpty else { return }

        isLoadingEpisodes = true
        errorMessage = nil

        do {
            episodes = try await episodeRepository.getEpisodes(ids: episodeIds).sorted { $0.id < $1.id }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoadingEpisodes = false
    }

    func selectEpisode(_ episode: Episode) {
        navigator.showEpisodeDetail(episode)
    }
}

// MARK: - Character Detail View
struct CharacterDetailView: View {
    @State private var viewModel: CharacterDetailViewModel

    init(
        character: Character,
        navigator: EpisodesNavigating,
        episodeRepository: EpisodeRepositoryProtocol
    ) {
        _viewModel = State(initialValue: CharacterDetailViewModel(
            character: character,
            navigator: navigator,
            episodeRepository: episodeRepository
        ))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                characterHeader
                characterInfo
                episodesSection
            }
            .padding()
        }
        .navigationTitle(viewModel.character.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadEpisodes()
        }
    }

    private var characterHeader: some View {
        VStack(spacing: 16) {
            AsyncImage(url: URL(string: viewModel.character.image)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.gray.opacity(0.3)
            }
            .frame(width: 200, height: 200)
            .clipShape(Circle())
            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)

            HStack(spacing: 8) {
                Circle()
                    .fill(viewModel.character.statusColor)
                    .frame(width: 12, height: 12)
                Text(viewModel.character.status.rawValue)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
        }
        .padding(.vertical)
    }

    private var characterInfo: some View {
        VStack(spacing: 16) {
            InfoRow(title: "Species", value: viewModel.character.species)
            InfoRow(title: "Gender", value: viewModel.character.gender.rawValue)

            if !viewModel.character.type.isEmpty {
                InfoRow(title: "Type", value: viewModel.character.type)
            }

            InfoRow(title: "Origin", value: viewModel.character.origin.name)
            InfoRow(title: "Last Location", value: viewModel.character.location.name)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private var episodesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Episodes")
                .font(.title2)
                .fontWeight(.bold)

            if viewModel.isLoadingEpisodes {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            } else {
                ForEach(viewModel.episodes) { episode in
                    EpisodeCompactRow(episode: episode)
                        .onTapGesture {
                            viewModel.selectEpisode(episode)
                        }
                }
            }
        }
    }
}

// MARK: - Info Row Component
struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - Episode Compact Row
struct EpisodeCompactRow: View {
    let episode: Episode

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(episode.episode)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)

                Text(episode.name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(episode.airDate)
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
