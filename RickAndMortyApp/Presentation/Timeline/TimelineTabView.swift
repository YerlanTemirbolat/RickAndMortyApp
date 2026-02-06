//
//  TimelineTabView.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import SwiftUI

// MARK: - Timeline Tab Selection
enum TimelineSection: String, CaseIterable {
    case episodes = "Episodes"
    case journey = "Journey"
    case dimensions = "Dimensions"

    var icon: String {
        switch self {
        case .episodes: return "play.rectangle.on.rectangle"
        case .journey: return "point.topleft.down.to.point.bottomright.curvepath"
        case .dimensions: return "globe.americas"
        }
    }
}

// MARK: - Timeline Tab View
struct TimelineTabView: View {
    @State private var selectedSection: TimelineSection = .episodes

    let episodeRepository: EpisodeRepositoryProtocol
    let characterRepository: CharacterRepositoryProtocol
    let locationRepository: LocationRepositoryProtocol
    let navigator: EpisodesNavigating & CharactersNavigating & LocationsNavigating

    var body: some View {
        VStack(spacing: 0) {
            // Section Picker
            Picker("Timeline Section", selection: $selectedSection) {
                ForEach(TimelineSection.allCases, id: \.self) { section in
                    Label(section.rawValue, systemImage: section.icon)
                        .tag(section)
                }
            }
            .pickerStyle(.segmented)
            .padding()

            // Content
            TabView(selection: $selectedSection) {
                EpisodeTimelineView(
                    repository: episodeRepository,
                    navigator: navigator
                )
                .tag(TimelineSection.episodes)

                CharacterJourneyView(
                    characterRepository: characterRepository,
                    episodeRepository: episodeRepository,
                    navigator: navigator
                )
                .tag(TimelineSection.journey)

                DimensionGraphView(
                    locationRepository: locationRepository,
                    navigator: navigator
                )
                .tag(TimelineSection.dimensions)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .navigationTitle("Multiverse Timeline")
        .navigationBarTitleDisplayMode(.inline)
    }
}
