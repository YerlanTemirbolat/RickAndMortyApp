//
//  LocationsView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import SwiftUI
import Observation

// MARK: - Locations View Model
@Observable
final class LocationsViewModel {
    var locations: [Location] = []
    var isLoading = false
    var errorMessage: String?
    var searchText = ""

    private let navigator: LocationsNavigating
    private let repository: LocationRepositoryProtocol
    private var currentPage = 1
    private var hasMorePages = true
    private var searchTask: Task<Void, Never>?

    init(navigator: LocationsNavigating, repository: LocationRepositoryProtocol) {
        self.navigator = navigator
        self.repository = repository
    }

    func loadLocations() async {
        guard !isLoading && hasMorePages else { return }

        isLoading = true
        errorMessage = nil

        let searchQuery = searchText.isEmpty ? nil : searchText

        do {
            let response = try await repository.getLocations(page: currentPage, name: searchQuery)
            locations.append(contentsOf: response.results)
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
        locations.removeAll()
        await loadLocations()
    }

    func onSearchTextChanged() {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            await resetAndLoad()
        }
    }

    func selectLocation(_ location: Location) {
        navigator.showLocationDetail(location)
    }
}

// MARK: - Locations View
struct LocationsView: View {
    @State private var viewModel: LocationsViewModel

    init(navigator: LocationsNavigating, repository: LocationRepositoryProtocol) {
        _viewModel = State(initialValue: LocationsViewModel(
            navigator: navigator,
            repository: repository
        ))
    }

    var body: some View {
        ZStack {
            if viewModel.locations.isEmpty && viewModel.isLoading {
                ProgressView("Loading locations...")
            } else if let errorMessage = viewModel.errorMessage, viewModel.locations.isEmpty {
                ErrorView(message: errorMessage) {
                    Task { await viewModel.resetAndLoad() }
                }
            } else {
                locationsList
            }
        }
        .navigationTitle("Locations")
        .searchable(text: $viewModel.searchText, prompt: "Search locations")
        .onChange(of: viewModel.searchText) { _, _ in
            viewModel.onSearchTextChanged()
        }
        .task {
            await viewModel.loadLocations()
        }
    }

    private var locationsList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.locations) { location in
                    LocationRow(location: location)
                        .onTapGesture {
                            viewModel.selectLocation(location)
                        }
                        .onAppear {
                            if location == viewModel.locations.last {
                                Task { await viewModel.loadLocations() }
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

// MARK: - Location Row
struct LocationRow: View {
    let location: Location

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [.green.opacity(0.8), .teal.opacity(0.8)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 60, height: 60)

                Image(systemName: "mappin.and.ellipse")
                    .font(.title2)
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(location.name)
                    .font(.headline)
                    .lineLimit(2)

                Text(location.type)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                HStack(spacing: 4) {
                    Image(systemName: "globe")
                        .font(.caption2)
                    Text(location.dimension)
                        .font(.caption)
                }
                .foregroundColor(.secondary)

                Text("\(location.residents.count) residents")
                    .font(.caption2)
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
