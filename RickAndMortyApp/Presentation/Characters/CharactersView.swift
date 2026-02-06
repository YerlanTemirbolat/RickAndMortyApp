//
//  CharactersView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import Observation

// MARK: - Characters View Model
@Observable
final class CharactersViewModel {
    var characters: [Character] = []
    var isLoading = false
    var errorMessage: String?
    var searchText = ""

    private let navigator: CharactersNavigating
    private let repository: CharacterRepositoryProtocol
    private var currentPage = 1
    private var hasMorePages = true
    private var searchTask: Task<Void, Never>?

    init(navigator: CharactersNavigating, repository: CharacterRepositoryProtocol) {
        self.navigator = navigator
        self.repository = repository
    }

    func loadCharacters() async {
        guard !isLoading && hasMorePages else { return }

        isLoading = true
        errorMessage = nil

        let searchQuery = searchText.isEmpty ? nil : searchText

        do {
            let response = try await repository.getCharacters(page: currentPage, name: searchQuery)
            characters.append(contentsOf: response.results)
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
        characters.removeAll()
        await loadCharacters()
    }

    func onSearchTextChanged() {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            await resetAndLoad()
        }
    }

    func selectCharacter(_ character: Character) {
        navigator.showCharacterDetail(character)
    }
}

// MARK: - Characters View
struct CharactersView: View {
    @State private var viewModel: CharactersViewModel

    init(navigator: CharactersNavigating, repository: CharacterRepositoryProtocol) {
        _viewModel = State(initialValue: CharactersViewModel(
            navigator: navigator,
            repository: repository
        ))
    }

    var body: some View {
        ZStack {
            if viewModel.characters.isEmpty && viewModel.isLoading {
                ProgressView("Loading characters...")
            } else if let errorMessage = viewModel.errorMessage, viewModel.characters.isEmpty {
                ErrorView(message: errorMessage) {
                    Task { await viewModel.resetAndLoad() }
                }
            } else {
                charactersList
            }
        }
        .navigationTitle("Characters")
        .searchable(text: $viewModel.searchText, prompt: "Search characters")
        .onChange(of: viewModel.searchText) { _, _ in
            viewModel.onSearchTextChanged()
        }
        .task {
            await viewModel.loadCharacters()
        }
    }

    private var charactersList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.characters) { character in
                    CharacterRow(character: character)
                        .onTapGesture {
                            viewModel.selectCharacter(character)
                        }
                        .onAppear {
                            if character == viewModel.characters.last {
                                Task { await viewModel.loadCharacters() }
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

// MARK: - Character Row
struct CharacterRow: View {
    let character: Character

    var body: some View {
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

            VStack(alignment: .leading, spacing: 6) {
                Text(character.name)
                    .font(.headline)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Circle()
                        .fill(character.statusColor)
                        .frame(width: 8, height: 8)
                    Text(character.status.rawValue)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("\u{2022}")
                        .foregroundColor(.secondary)
                    Text(character.species)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Text(character.location.name)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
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
