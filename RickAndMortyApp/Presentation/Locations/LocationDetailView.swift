//
//  LocationDetailView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import Observation

// MARK: - Location Detail View Model
@Observable
final class LocationDetailViewModel {
    let location: Location
    var characters: [Character] = []
    var isLoadingCharacters = false
    var errorMessage: String?

    private let navigator: CharactersNavigating
    private let characterRepository: CharacterRepositoryProtocol

    init(
        location: Location,
        navigator: CharactersNavigating,
        characterRepository: CharacterRepositoryProtocol
    ) {
        self.location = location
        self.navigator = navigator
        self.characterRepository = characterRepository
    }

    func loadCharacters() async {
        let characterIds = location.residents.extractedIds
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

// MARK: - Location Detail View
struct LocationDetailView: View {
    @State private var viewModel: LocationDetailViewModel

    init(
        location: Location,
        navigator: CharactersNavigating,
        characterRepository: CharacterRepositoryProtocol
    ) {
        _viewModel = State(initialValue: LocationDetailViewModel(
            location: location,
            navigator: navigator,
            characterRepository: characterRepository
        ))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                locationHeader
                locationInfo
                residentsSection
            }
            .padding()
        }
        .navigationTitle(viewModel.location.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadCharacters()
        }
    }

    private var locationHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(
                        LinearGradient(
                            colors: [.green.opacity(0.8), .teal.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 50))
                    .foregroundColor(.white)
            }
            .shadow(color: .green.opacity(0.3), radius: 10, x: 0, y: 5)

            Text(viewModel.location.name)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private var locationInfo: some View {
        VStack(spacing: 16) {
            InfoRow(title: "Type", value: viewModel.location.type)
            InfoRow(title: "Dimension", value: viewModel.location.dimension)
            InfoRow(title: "Residents", value: "\(viewModel.location.residents.count)")
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }

    private var residentsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Residents (\(viewModel.characters.count))")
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
            } else if viewModel.characters.isEmpty {
                Text("No known residents")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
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
