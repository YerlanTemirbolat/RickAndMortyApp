//
//  CharacterJourneyView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import SwiftUI
import Observation

// MARK: - Journey Step
struct JourneyStep: Identifiable {
    let id = UUID()
    let episode: Episode
    let locationName: String
    let isLocationChange: Bool
}

// MARK: - Character Journey View Model
@Observable
final class CharacterJourneyViewModel {
    var characters: [Character] = []
    var selectedCharacter: Character?
    var journeySteps: [JourneyStep] = []
    var isLoadingCharacters = false
    var isLoadingJourney = false
    var searchText = ""
    var errorMessage: String?

    private let characterRepository: CharacterRepositoryProtocol
    private let episodeRepository: EpisodeRepositoryProtocol
    private let navigator: EpisodesNavigating & CharactersNavigating
    private var searchTask: Task<Void, Never>?

    var filteredCharacters: [Character] {
        if searchText.isEmpty {
            return characters
        }
        return characters.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    init(
        characterRepository: CharacterRepositoryProtocol,
        episodeRepository: EpisodeRepositoryProtocol,
        navigator: EpisodesNavigating & CharactersNavigating
    ) {
        self.characterRepository = characterRepository
        self.episodeRepository = episodeRepository
        self.navigator = navigator
    }

    func loadInitialCharacters() async {
        guard !isLoadingCharacters && characters.isEmpty else { return }

        isLoadingCharacters = true
        errorMessage = nil

        do {
            // Load first page of characters for the picker
            let response = try await characterRepository.getCharacters(page: 1, name: nil)
            characters = response.results
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoadingCharacters = false
    }

    func searchCharacters() {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled else { return }

            if searchText.isEmpty {
                await loadInitialCharacters()
            } else {
                await performSearch()
            }
        }
    }

    private func performSearch() async {
        isLoadingCharacters = true

        do {
            let response = try await characterRepository.getCharacters(page: 1, name: searchText)
            characters = response.results
        } catch {
            // Keep existing characters on search error
        }

        isLoadingCharacters = false
    }

    func selectCharacter(_ character: Character) async {
        selectedCharacter = character
        await loadJourney(for: character)
    }

    func loadJourney(for character: Character) async {
        guard !isLoadingJourney else { return }

        isLoadingJourney = true
        journeySteps = []
        errorMessage = nil

        let episodeIds = character.episode.extractedIds
        guard !episodeIds.isEmpty else {
            isLoadingJourney = false
            return
        }

        do {
            let episodes = try await episodeRepository.getEpisodes(ids: episodeIds)
            let sortedEpisodes = episodes.sorted { $0.id < $1.id }

            // Build journey steps with location tracking
            var lastLocation = character.origin.name
            var steps: [JourneyStep] = []

            for episode in sortedEpisodes {
                // For simplicity, we use the character's current location
                // In a more advanced version, we could track location changes per episode
                let currentLocation = character.location.name
                let isLocationChange = steps.isEmpty ? false : (lastLocation != currentLocation)

                steps.append(JourneyStep(
                    episode: episode,
                    locationName: currentLocation,
                    isLocationChange: isLocationChange
                ))

                if isLocationChange {
                    lastLocation = currentLocation
                }
            }

            journeySteps = steps
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoadingJourney = false
    }

    func showEpisodeDetail(_ episode: Episode) {
        navigator.showEpisodeDetail(episode)
    }

    func showCharacterDetail(_ character: Character) {
        navigator.showCharacterDetail(character)
    }
}

// MARK: - Character Journey View
struct CharacterJourneyView: View {
    @State private var viewModel: CharacterJourneyViewModel

    init(
        characterRepository: CharacterRepositoryProtocol,
        episodeRepository: EpisodeRepositoryProtocol,
        navigator: EpisodesNavigating & CharactersNavigating
    ) {
        _viewModel = State(initialValue: CharacterJourneyViewModel(
            characterRepository: characterRepository,
            episodeRepository: episodeRepository,
            navigator: navigator
        ))
    }

    var body: some View {
        VStack(spacing: 0) {
            characterPicker
            Divider()
            journeyContent
        }
        .task {
            await viewModel.loadInitialCharacters()
        }
    }

    private var characterPicker: some View {
        VStack(spacing: 12) {
            // Search field
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search character", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .onChange(of: viewModel.searchText) { _, _ in
                        viewModel.searchCharacters()
                    }

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(10)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .padding(.horizontal)

            // Character avatars
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    if viewModel.isLoadingCharacters && viewModel.characters.isEmpty {
                        ForEach(0..<5, id: \.self) { _ in
                            characterPlaceholder
                        }
                    } else {
                        ForEach(viewModel.filteredCharacters) { character in
                            characterAvatar(character)
                                .onTapGesture {
                                    Task { await viewModel.selectCharacter(character) }
                                }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }

    private var characterPlaceholder: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 60, height: 60)

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.gray.opacity(0.3))
                .frame(width: 50, height: 12)
        }
    }

    private func characterAvatar(_ character: Character) -> some View {
        let isSelected = viewModel.selectedCharacter?.id == character.id

        return VStack(spacing: 4) {
            AsyncImage(url: URL(string: character.image)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.gray.opacity(0.3)
            }
            .frame(width: 60, height: 60)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 3)
            }

            Text(character.name.split(separator: " ").first ?? "")
                .font(.caption2)
                .lineLimit(1)
                .foregroundColor(isSelected ? .blue : .primary)
        }
        .frame(width: 70)
    }

    private var journeyContent: some View {
        Group {
            if viewModel.selectedCharacter == nil {
                TimelineEmptyView(
                    title: "Select a Character",
                    message: "Choose a character above to see their journey through episodes",
                    systemImage: "person.crop.circle.badge.questionmark"
                )
            } else if viewModel.isLoadingJourney {
                TimelineLoadingOverlay(message: "Loading journey...")
            } else if let error = viewModel.errorMessage {
                TimelineEmptyView(
                    title: "Error",
                    message: error,
                    systemImage: "exclamationmark.triangle",
                    action: {
                        if let character = viewModel.selectedCharacter {
                            Task { await viewModel.loadJourney(for: character) }
                        }
                    },
                    actionTitle: "Retry"
                )
            } else if viewModel.journeySteps.isEmpty {
                TimelineEmptyView(
                    title: "No Journey Data",
                    message: "This character hasn't appeared in any episodes yet",
                    systemImage: "map"
                )
            } else {
                journeyTimeline
            }
        }
    }

    private var journeyTimeline: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Character info header
                if let character = viewModel.selectedCharacter {
                    characterHeader(character)
                }

                // Journey steps
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.journeySteps) { step in
                        CharacterJourneyNode(
                            episode: step.episode,
                            locationName: step.locationName,
                            isLocationChange: step.isLocationChange
                        )
                        .onTapGesture {
                            viewModel.showEpisodeDetail(step.episode)
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
        }
    }

    private func characterHeader(_ character: Character) -> some View {
        HStack(spacing: 16) {
            AsyncImage(url: URL(string: character.image)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                Color.gray.opacity(0.3)
            }
            .frame(width: 80, height: 80)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(character.name)
                    .font(.title3)
                    .fontWeight(.bold)

                HStack(spacing: 4) {
                    Circle()
                        .fill(character.statusColor)
                        .frame(width: 8, height: 8)
                    Text(character.status.rawValue)
                        .font(.caption)
                }

                Text("\(viewModel.journeySteps.count) episodes")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button {
                viewModel.showCharacterDetail(character)
            } label: {
                Image(systemName: "info.circle")
                    .font(.title2)
                    .foregroundColor(.blue)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
        .padding()
    }
}
