//
//  DimensionGraphView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import SwiftUI
import Observation

// MARK: - Dimension Group
struct DimensionGroup: Identifiable {
    let id = UUID()
    let dimension: String
    let locations: [Location]
    let color: Color

    var totalResidents: Int {
        locations.reduce(0) { $0 + $1.residents.count }
    }
}

// MARK: - Dimension Position
struct DimensionPosition: Identifiable {
    let id: UUID
    let group: DimensionGroup
    let x: CGFloat
    let y: CGFloat
}

// MARK: - Dimension Graph View Model
@Observable
final class DimensionGraphViewModel {
    var dimensionGroups: [DimensionGroup] = []
    var isLoading = false
    var errorMessage: String?
    var selectedDimension: DimensionGroup?

    private let repository: LocationRepositoryProtocol
    private let navigator: LocationsNavigating

    private let dimensionColors: [Color] = [
        .blue, .purple, .green, .orange, .pink, .cyan, .indigo, .mint, .teal, .yellow
    ]

    init(repository: LocationRepositoryProtocol, navigator: LocationsNavigating) {
        self.repository = repository
        self.navigator = navigator
    }

    func loadAllLocations() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        var allLocations: [Location] = []
        var currentPage = 1
        var hasMorePages = true

        do {
            while hasMorePages {
                let response = try await repository.getLocations(page: currentPage, name: nil)
                allLocations.append(contentsOf: response.results)
                hasMorePages = response.info.next != nil
                currentPage += 1
            }

            // Group locations by dimension
            let groupedByDimension = Dictionary(grouping: allLocations) { $0.dimension }

            // Create dimension groups with colors
            dimensionGroups = groupedByDimension.enumerated().map { index, pair in
                DimensionGroup(
                    dimension: pair.key.isEmpty ? "Unknown" : pair.key,
                    locations: pair.value.sorted { $0.residents.count > $1.residents.count },
                    color: dimensionColors[index % dimensionColors.count]
                )
            }
            .sorted { $0.locations.count > $1.locations.count }

        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func selectDimension(_ group: DimensionGroup) {
        if selectedDimension?.id == group.id {
            selectedDimension = nil
        } else {
            selectedDimension = group
        }
    }

    func showLocationDetail(_ location: Location) {
        navigator.showLocationDetail(location)
    }

    func calculatePositions(for size: CGFloat) -> [DimensionPosition] {
        let count = dimensionGroups.count
        guard count > 0 else { return [] }

        let radius = size * 0.35
        let centerX = size / 2
        let centerY = size / 2

        return dimensionGroups.enumerated().map { index, group in
            let angle = (Double(index) / Double(count)) * 2 * .pi - .pi / 2
            let x = centerX + CGFloat(cos(angle)) * radius
            let y = centerY + CGFloat(sin(angle)) * radius
            return DimensionPosition(id: group.id, group: group, x: x, y: y)
        }
    }
}

// MARK: - Dimension Graph View
struct DimensionGraphView: View {
    @State private var viewModel: DimensionGraphViewModel

    init(locationRepository: LocationRepositoryProtocol, navigator: LocationsNavigating) {
        _viewModel = State(initialValue: DimensionGraphViewModel(
            repository: locationRepository,
            navigator: navigator
        ))
    }

    var body: some View {
        ZStack {
            if viewModel.isLoading && viewModel.dimensionGroups.isEmpty {
                TimelineLoadingOverlay(message: "Mapping dimensions...")
            } else if let error = viewModel.errorMessage, viewModel.dimensionGroups.isEmpty {
                TimelineEmptyView(
                    title: "Failed to Load",
                    message: error,
                    systemImage: "exclamationmark.triangle",
                    action: { Task { await viewModel.loadAllLocations() } },
                    actionTitle: "Try Again"
                )
            } else if viewModel.dimensionGroups.isEmpty {
                TimelineEmptyView(
                    title: "No Dimensions",
                    message: "No dimensions discovered in the multiverse",
                    systemImage: "globe.americas"
                )
            } else {
                graphContent
            }
        }
        .task {
            if viewModel.dimensionGroups.isEmpty {
                await viewModel.loadAllLocations()
            }
        }
    }

    private var graphContent: some View {
        VStack(spacing: 0) {
            statsHeader

            if let selected = viewModel.selectedDimension {
                dimensionDetailView(selected)
            } else {
                dimensionGraphCanvas
            }
        }
    }

    private var statsHeader: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("\(viewModel.dimensionGroups.count) Dimensions")
                    .font(.headline)

                Text("\(totalLocationsCount) locations discovered")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if viewModel.selectedDimension != nil {
                Button {
                    withAnimation {
                        viewModel.selectedDimension = nil
                    }
                } label: {
                    Label("Back to Graph", systemImage: "arrow.left.circle.fill")
                        .font(.caption)
                }
            }
        }
        .padding()
    }

    private var totalLocationsCount: Int {
        viewModel.dimensionGroups.reduce(0) { $0 + $1.locations.count }
    }

    private var dimensionGraphCanvas: some View {
        GeometryReader { geometry in
            let canvasSize = max(geometry.size.width, geometry.size.height) * 1.5
            let positions = viewModel.calculatePositions(for: canvasSize)

            ScrollView([.horizontal, .vertical], showsIndicators: false) {
                ZStack {
                    // Lines from center to dimensions
                    DimensionLinesView(
                        positions: positions,
                        canvasSize: canvasSize
                    )

                    // Central node
                    GraphNode(
                        label: "Multiverse",
                        size: 100,
                        color: .gray,
                        isHighlighted: false
                    )
                    .position(x: canvasSize / 2, y: canvasSize / 2)

                    // Dimension nodes
                    ForEach(positions) { position in
                        DimensionNode(
                            dimension: position.group.dimension,
                            locationCount: position.group.locations.count,
                            color: position.group.color
                        )
                        .position(x: position.x, y: position.y)
                        .onTapGesture {
                            withAnimation {
                                viewModel.selectDimension(position.group)
                            }
                        }
                    }
                }
                .frame(width: canvasSize, height: canvasSize)
            }
        }
    }

    private func dimensionDetailView(_ group: DimensionGroup) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            // Dimension header
            HStack(spacing: 12) {
                GraphNode(label: "", size: 50, color: group.color)

                VStack(alignment: .leading, spacing: 4) {
                    Text(group.dimension)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text("\(group.locations.count) locations • \(group.totalResidents) residents")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
            .padding(.horizontal)

            // Locations list
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(group.locations) { location in
                        locationRow(location, color: group.color)
                            .onTapGesture {
                                viewModel.showLocationDetail(location)
                            }
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func locationRow(_ location: Location, color: Color) -> some View {
        HStack(spacing: 16) {
            // Location icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.8), color],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 50, height: 50)

                Image(systemName: "mappin.and.ellipse")
                    .font(.title3)
                    .foregroundColor(.white)
            }

            // Location info
            VStack(alignment: .leading, spacing: 4) {
                Text(location.name)
                    .font(.headline)
                    .lineLimit(1)

                Text(location.type)
                    .font(.caption)
                    .foregroundColor(.secondary)

                HStack(spacing: 4) {
                    Image(systemName: "person.2.fill")
                        .font(.caption2)
                    Text("\(location.residents.count) residents")
                        .font(.caption2)
                }
                .foregroundColor(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Dimension Lines View
struct DimensionLinesView: View {
    let positions: [DimensionPosition]
    let canvasSize: CGFloat

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            for position in positions {
                var path = Path()
                path.move(to: center)
                path.addLine(to: CGPoint(x: position.x, y: position.y))

                context.stroke(
                    path,
                    with: .color(position.group.color.opacity(0.3)),
                    lineWidth: 2
                )
            }
        }
        .frame(width: canvasSize, height: canvasSize)
    }
}
