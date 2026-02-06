//
//  RandomCharacterWidget.swift
//  RickAndMortyWidgets
//
//  Created by Yerlan on 06.02.2026.
//

import WidgetKit
import SwiftUI

// MARK: - Random Character Widget
struct RandomCharacterWidget: Widget {
    let kind: String = "RandomCharacterWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RandomCharacterProvider()) { entry in
            RandomCharacterWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Random Character")
        .description("Shows a random Rick and Morty character that changes periodically.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Timeline Provider
struct RandomCharacterProvider: TimelineProvider {
    func placeholder(in context: Context) -> RandomCharacterEntry {
        RandomCharacterEntry(date: Date(), character: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (RandomCharacterEntry) -> Void) {
        Task {
            let character = await fetchCharacter()
            let entry = RandomCharacterEntry(date: Date(), character: character)
            completion(entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RandomCharacterEntry>) -> Void) {
        Task {
            let character = await fetchCharacter()
            let entry = RandomCharacterEntry(date: Date(), character: character)

            // Refresh every 30 minutes
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date())!
            let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
            completion(timeline)
        }
    }

    private func fetchCharacter() async -> WidgetCharacter {
        // Try cache first
        if let cached = await WidgetDataProvider.shared.getRandomCharacter() {
            return cached
        }

        // Fallback to API
        if let fetched = await WidgetDataProvider.shared.fetchRandomCharacterFromAPI() {
            return fetched
        }

        return .placeholder
    }
}

// MARK: - Timeline Entry
struct RandomCharacterEntry: TimelineEntry {
    let date: Date
    let character: WidgetCharacter
}

// MARK: - Widget View
struct RandomCharacterWidgetView: View {
    var entry: RandomCharacterEntry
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
        Link(destination: entry.character.deepLinkURL) {
            VStack(alignment: .leading, spacing: 4) {
                // Character image
                AsyncImage(url: URL(string: entry.character.imageURL)) { image in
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
                        .stroke(statusColor, lineWidth: 3)
                }

                Spacer()

                // Character name
                Text(entry.character.name)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                // Status badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                    Text(entry.character.status)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var mediumView: some View {
        Link(destination: entry.character.deepLinkURL) {
            HStack(spacing: 16) {
                // Character image
                AsyncImage(url: URL(string: entry.character.imageURL)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(statusColor, lineWidth: 3)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Random Character")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    Text(entry.character.name)
                        .font(.headline)
                        .lineLimit(1)

                    Text(entry.character.species)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    HStack(spacing: 4) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 8, height: 8)
                        Text(entry.character.status)
                            .font(.caption)
                    }
                }

                Spacer()
            }
        }
    }

    private var statusColor: Color {
        switch entry.character.status.lowercased() {
        case "alive": return .green
        case "dead": return .red
        default: return .gray
        }
    }
}

// MARK: - Preview
#Preview(as: .systemSmall) {
    RandomCharacterWidget()
} timeline: {
    RandomCharacterEntry(date: .now, character: .placeholder)
}

#Preview(as: .systemMedium) {
    RandomCharacterWidget()
} timeline: {
    RandomCharacterEntry(date: .now, character: .placeholder)
}
