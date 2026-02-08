//
//  EpisodeDetailView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import Observation

// MARK: - Episode Detail View Model
@Observable
final class EpisodeDetailViewModel {
    let episode: Episode
    var characters: [Character] = []
    var isLoadingCharacters = false
    var errorMessage: String?

    private let navigator: CharactersNavigating
    private let characterRepository: CharacterRepositoryProtocol

    init(
        episode: Episode,
        navigator: CharactersNavigating,
        characterRepository: CharacterRepositoryProtocol
    ) {
        self.episode = episode
        self.navigator = navigator
        self.characterRepository = characterRepository
    }

    func loadCharacters() async {
        let characterIds = episode.characters.extractedIds
        guard !characterIds.isEmpty else { return }

        isLoadingCharacters = true
        errorMessage = nil

        do {
            characters = try await characterRepository.getCharacters(ids: characterIds)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoadingCharacters = false
    }

    func selectCharacter(_ character: Character) {
        navigator.showCharacterDetail(character)
    }
}

// MARK: - Episode Detail View
struct EpisodeDetailView: View {
    @State private var viewModel: EpisodeDetailViewModel

    init(
        episode: Episode,
        navigator: CharactersNavigating,
        characterRepository: CharacterRepositoryProtocol
    ) {
        _viewModel = State(initialValue: EpisodeDetailViewModel(
            episode: episode,
            navigator: navigator,
            characterRepository: characterRepository
        ))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                episodeHeader
                charactersSection
            }
            .padding()
        }
        .navigationTitle(viewModel.episode.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadCharacters()
        }
    }

    private var episodeHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.blue.opacity(0.8), .purple.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                VStack(spacing: 4) {
                    if let seasonEpisode = viewModel.episode.seasonEpisode {
                        Text("Season \(seasonEpisode.season)")
                            .font(.caption)
                            .fontWeight(.semibold)
                        Text("Episode \(seasonEpisode.episode)")
                            .font(.title3)
                            .fontWeight(.bold)
                    } else {
                        Text(viewModel.episode.episode)
                            .font(.title3)
                            .fontWeight(.bold)
                    }
                }
                .foregroundColor(.white)
            }
            .shadow(color: .blue.opacity(0.3), radius: 10, x: 0, y: 5)

            VStack(spacing: 8) {
                Text(viewModel.episode.name)
                    .font(.title2)
                    .fontWeight(.bold)
                    .multilineTextAlignment(.center)

                Text(viewModel.episode.airDate)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private var charactersSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Characters (\(viewModel.characters.count))")
                .font(.title2)
                .fontWeight(.bold)

            if viewModel.isLoadingCharacters {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if let errorMessage = viewModel.errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForEach(viewModel.characters) { character in
                        CharacterCard(character: character)
                            .onTapGesture {
                                viewModel.selectCharacter(character)
                            }
                    }
                }
            }
        }
    }
}

// MARK: - Character Card Component
struct CharacterCard: View {
    let character: Character

    var body: some View {
        VStack(spacing: 8) {
            AsyncImage(url: URL(string: character.image)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.gray.opacity(0.3)
            }
            .frame(height: 140)
            .clipped()

            VStack(alignment: .leading, spacing: 4) {
                Text(character.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 4) {
                    Circle()
                        .fill(character.statusColor)
                        .frame(width: 6, height: 6)
                    Text(character.status.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}
