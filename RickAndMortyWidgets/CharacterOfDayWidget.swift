//
//  CharacterOfDayWidget.swift
//  RickAndMortyWidgets
//
//  Created by Yerlan on 06.02.2026.
//

import WidgetKit
import SwiftUI

// MARK: - Character of the Day Widget
struct CharacterOfDayWidget: Widget {
    let kind: String = "CharacterOfDayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CharacterOfDayProvider()) { entry in
            CharacterOfDayWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Character of the Day")
        .description("Discover a new Rick and Morty character every day!")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Timeline Provider
struct CharacterOfDayProvider: TimelineProvider {
    func placeholder(in context: Context) -> CharacterOfDayEntry {
        CharacterOfDayEntry(date: Date(), character: .placeholder, dayNumber: 1)
    }

    func getSnapshot(in context: Context, completion: @escaping (CharacterOfDayEntry) -> Void) {
        Task {
            let (character, dayNumber) = await fetchCharacterOfDay()
            let entry = CharacterOfDayEntry(date: Date(), character: character, dayNumber: dayNumber)
            completion(entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CharacterOfDayEntry>) -> Void) {
        Task {
            let (character, dayNumber) = await fetchCharacterOfDay()
            let entry = CharacterOfDayEntry(date: Date(), character: character, dayNumber: dayNumber)

            // Refresh at midnight
            let calendar = Calendar.current
            let tomorrow = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: Date())!)
            let timeline = Timeline(entries: [entry], policy: .after(tomorrow))
            completion(timeline)
        }
    }

    private func fetchCharacterOfDay() async -> (WidgetCharacter, Int) {
        let dayNumber = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1

        // Try cache first
        if let cached = await WidgetDataProvider.shared.getCharacterOfDay() {
            return (cached, dayNumber)
        }

        // Fallback: use day number as character ID
        let characterId = ((dayNumber - 1) % 826) + 1
        let character = WidgetCharacter(
            id: characterId,
            name: "Character #\(characterId)",
            status: "Unknown",
            species: "Unknown",
            imageURL: "https://rickandmortyapi.com/api/character/avatar/\(characterId).jpeg"
        )

        return (character, dayNumber)
    }
}

// MARK: - Timeline Entry
struct CharacterOfDayEntry: TimelineEntry {
    let date: Date
    let character: WidgetCharacter
    let dayNumber: Int
}

// MARK: - Widget View
struct CharacterOfDayWidgetView: View {
    var entry: CharacterOfDayEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .systemLarge:
            largeView
        default:
            smallView
        }
    }

    private var smallView: some View {
        Link(destination: entry.character.deepLinkURL) {
            VStack(alignment: .leading, spacing: 4) {
                // Day badge
                HStack {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                    Text("Day \(entry.dayNumber)")
                        .font(.caption2)
                        .fontWeight(.semibold)
                }

                Spacer()

                // Character image
                AsyncImage(url: URL(string: entry.character.imageURL)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(width: 50, height: 50)
                .clipShape(Circle())

                // Character name
                Text(entry.character.name)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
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
                        .stroke(
                            LinearGradient(
                                colors: [.yellow, .orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                        Text("Character of the Day")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                    }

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

                // Day number
                VStack {
                    Text("\(entry.dayNumber)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(.secondary)
                    Text("day")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var largeView: some View {
        Link(destination: entry.character.deepLinkURL) {
            VStack(spacing: 16) {
                // Header
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text("Character of the Day")
                        .font(.headline)
                    Spacer()
                    Text("Day \(entry.dayNumber)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Character image - larger
                AsyncImage(url: URL(string: entry.character.imageURL)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(
                            LinearGradient(
                                colors: [.yellow, .orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 4
                        )
                }

                // Character info
                VStack(alignment: .leading, spacing: 8) {
                    Text(entry.character.name)
                        .font(.title2)
                        .fontWeight(.bold)

                    HStack(spacing: 16) {
                        // Status
                        HStack(spacing: 4) {
                            Circle()
                                .fill(statusColor)
                                .frame(width: 10, height: 10)
                            Text(entry.character.status)
                                .font(.subheadline)
                        }

                        // Species
                        HStack(spacing: 4) {
                            Image(systemName: "figure.stand")
                                .font(.caption)
                            Text(entry.character.species)
                                .font(.subheadline)
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer()

                // Tap hint
                HStack {
                    Spacer()
                    Text("Tap to learn more")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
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
    CharacterOfDayWidget()
} timeline: {
    CharacterOfDayEntry(date: .now, character: .placeholder, dayNumber: 42)
}

#Preview(as: .systemMedium) {
    CharacterOfDayWidget()
} timeline: {
    CharacterOfDayEntry(date: .now, character: .placeholder, dayNumber: 42)
}

#Preview(as: .systemLarge) {
    CharacterOfDayWidget()
} timeline: {
    CharacterOfDayEntry(date: .now, character: .placeholder, dayNumber: 42)
}
