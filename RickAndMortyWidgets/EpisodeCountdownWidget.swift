//
//  EpisodeCountdownWidget.swift
//  RickAndMortyWidgets
//
//  Created by Yerlan on 06.02.2026.
//

import WidgetKit
import SwiftUI

// MARK: - Episode Countdown Widget
struct EpisodeCountdownWidget: Widget {
    let kind: String = "EpisodeCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: EpisodeCountdownProvider()) { entry in
            EpisodeCountdownWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Latest Episode")
        .description("Shows information about the latest Rick and Morty episode.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Timeline Provider
struct EpisodeCountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> EpisodeCountdownEntry {
        EpisodeCountdownEntry(date: Date(), episode: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (EpisodeCountdownEntry) -> Void) {
        Task {
            let episode = await fetchEpisode()
            let entry = EpisodeCountdownEntry(date: Date(), episode: episode)
            completion(entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<EpisodeCountdownEntry>) -> Void) {
        Task {
            let episode = await fetchEpisode()
            let entry = EpisodeCountdownEntry(date: Date(), episode: episode)

            // Refresh every hour
            let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
            let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
            completion(timeline)
        }
    }

    private func fetchEpisode() async -> WidgetEpisode {
        // Try cache first
        if let cached = await WidgetDataProvider.shared.getLatestEpisode() {
            return cached
        }

        // Fallback to API
        if let fetched = await WidgetDataProvider.shared.fetchLatestEpisodeFromAPI() {
            return fetched
        }

        return .placeholder
    }
}

// MARK: - Timeline Entry
struct EpisodeCountdownEntry: TimelineEntry {
    let date: Date
    let episode: WidgetEpisode
}

// MARK: - Widget View
struct EpisodeCountdownWidgetView: View {
    var entry: EpisodeCountdownEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        default:
            smallView
        }
    }

    private var smallView: some View {
        Link(destination: entry.episode.deepLinkURL) {
            VStack(alignment: .leading, spacing: 8) {
                // Episode code badge
                Text(entry.episode.episode)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(8)

                Spacer()

                // Episode name
                Text(entry.episode.name)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                // Air date
                Text(entry.episode.airDate)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var mediumView: some View {
        Link(destination: entry.episode.deepLinkURL) {
            HStack(spacing: 16) {
                // Episode badge
                VStack {
                    Text(entry.episode.episode)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)

                    Image(systemName: "play.tv.fill")
                        .font(.title)
                        .foregroundStyle(.white.opacity(0.8))
                }
                .frame(width: 80, height: 80)
                .background(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .cornerRadius(16)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Latest Episode")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    Text(entry.episode.name)
                        .font(.headline)
                        .lineLimit(2)

                    Spacer()

                    HStack {
                        Image(systemName: "calendar")
                            .font(.caption2)
                        Text(entry.episode.airDate)
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)

                    HStack {
                        Image(systemName: "person.2.fill")
                            .font(.caption2)
                        Text("\(entry.episode.characterCount) characters")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }

                Spacer()
            }
        }
    }
}

// MARK: - Preview
#Preview(as: .systemSmall) {
    EpisodeCountdownWidget()
} timeline: {
    EpisodeCountdownEntry(date: .now, episode: .placeholder)
}

#Preview(as: .systemMedium) {
    EpisodeCountdownWidget()
} timeline: {
    EpisodeCountdownEntry(date: .now, episode: .placeholder)
}
