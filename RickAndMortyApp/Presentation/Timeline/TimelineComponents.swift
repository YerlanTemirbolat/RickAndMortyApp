//
//  TimelineComponents.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import SwiftUI

// MARK: - Season Badge
struct SeasonBadge: View {
    let season: Int

    private var color: Color {
        let colors: [Color] = [.blue, .purple, .green, .orange, .pink, .cyan]
        return colors[(season - 1) % colors.count]
    }

    var body: some View {
        Text("S\(season)")
            .font(.caption)
            .fontWeight(.bold)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color)
            .cornerRadius(8)
    }
}

// MARK: - Timeline Node
struct TimelineNode: View {
    let title: String
    let subtitle: String?
    let color: Color
    let isSelected: Bool

    init(title: String, subtitle: String? = nil, color: Color = .blue, isSelected: Bool = false) {
        self.title = title
        self.subtitle = subtitle
        self.color = color
        self.isSelected = isSelected
    }

    var body: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: isSelected ? 16 : 12, height: isSelected ? 16 : 12)
                .shadow(color: color.opacity(0.5), radius: isSelected ? 4 : 2)

            Text(title)
                .font(.caption2)
                .fontWeight(.medium)
                .lineLimit(1)

            if let subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

// MARK: - Timeline Connector
struct TimelineConnector: View {
    let color: Color
    let isVertical: Bool

    init(color: Color = .gray.opacity(0.3), isVertical: Bool = true) {
        self.color = color
        self.isVertical = isVertical
    }

    var body: some View {
        if isVertical {
            Rectangle()
                .fill(color)
                .frame(width: 2)
        } else {
            Rectangle()
                .fill(color)
                .frame(height: 2)
        }
    }
}

// MARK: - Graph Node
struct GraphNode: View {
    let label: String
    let size: CGFloat
    let color: Color
    let isHighlighted: Bool

    init(label: String, size: CGFloat = 60, color: Color = .blue, isHighlighted: Bool = false) {
        self.label = label
        self.size = size
        self.color = color
        self.isHighlighted = isHighlighted
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.8), color],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
                .shadow(color: color.opacity(isHighlighted ? 0.6 : 0.3), radius: isHighlighted ? 10 : 5)

            Text(label)
                .font(.system(size: size * 0.15, weight: .semibold))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(4)
        }
    }
}

// MARK: - Zoomable Scroll View
struct ZoomableScrollView<Content: View>: View {
    let content: Content
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    let minScale: CGFloat
    let maxScale: CGFloat

    init(
        minScale: CGFloat = 0.5,
        maxScale: CGFloat = 3.0,
        @ViewBuilder content: () -> Content
    ) {
        self.minScale = minScale
        self.maxScale = maxScale
        self.content = content()
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView([.horizontal, .vertical], showsIndicators: false) {
                content
                    .scaleEffect(scale)
                    .offset(offset)
                    .frame(
                        width: geometry.size.width * max(1, scale),
                        height: geometry.size.height * max(1, scale)
                    )
            }
            .gesture(
                MagnifyGesture()
                    .onChanged { value in
                        let delta = value.magnification / lastScale
                        lastScale = value.magnification
                        scale = min(max(scale * delta, minScale), maxScale)
                    }
                    .onEnded { _ in
                        lastScale = 1.0
                    }
            )
            .simultaneousGesture(
                DragGesture()
                    .onChanged { value in
                        offset = CGSize(
                            width: lastOffset.width + value.translation.width,
                            height: lastOffset.height + value.translation.height
                        )
                    }
                    .onEnded { _ in
                        lastOffset = offset
                    }
            )
        }
    }
}

// MARK: - Episode Timeline Card
struct EpisodeTimelineCard: View {
    let episode: Episode
    let isCompact: Bool

    init(episode: Episode, isCompact: Bool = false) {
        self.episode = episode
        self.isCompact = isCompact
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Episode Code Badge
            if let seasonEpisode = episode.seasonEpisode {
                HStack(spacing: 4) {
                    SeasonBadge(season: seasonEpisode.season)
                    Text("E\(seasonEpisode.episode)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                }
            } else {
                Text(episode.episode)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }

            // Episode Name
            Text(episode.name)
                .font(isCompact ? .caption : .subheadline)
                .fontWeight(.medium)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            if !isCompact {
                // Air Date
                Text(episode.airDate)
                    .font(.caption2)
                    .foregroundColor(.secondary)

                // Character Count
                HStack(spacing: 4) {
                    Image(systemName: "person.2.fill")
                        .font(.caption2)
                    Text("\(episode.characters.count)")
                        .font(.caption2)
                }
                .foregroundColor(.secondary)
            }
        }
        .padding(isCompact ? 8 : 12)
        .frame(width: isCompact ? 120 : 160, alignment: .leading)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Character Journey Node
struct CharacterJourneyNode: View {
    let episode: Episode
    let locationName: String
    let isLocationChange: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Node circle
            VStack(spacing: 0) {
                TimelineConnector(color: .blue.opacity(0.3))
                    .frame(height: 20)

                Circle()
                    .fill(isLocationChange ? Color.orange : Color.blue)
                    .frame(width: 16, height: 16)
                    .overlay {
                        if isLocationChange {
                            Image(systemName: "mappin")
                                .font(.system(size: 8))
                                .foregroundColor(.white)
                        }
                    }

                TimelineConnector(color: .blue.opacity(0.3))
                    .frame(height: 20)
            }

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(episode.episode)
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.blue)

                Text(episode.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(2)

                HStack(spacing: 4) {
                    Image(systemName: "mappin.and.ellipse")
                        .font(.caption2)
                    Text(locationName)
                        .font(.caption)
                }
                .foregroundColor(isLocationChange ? .orange : .secondary)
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

// MARK: - Dimension Node
struct DimensionNode: View {
    let dimension: String
    let locationCount: Int
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            GraphNode(
                label: String(dimension.prefix(10)),
                size: 80,
                color: color
            )

            Text("\(locationCount) locations")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Location Mini Node
struct LocationMiniNode: View {
    let location: Location
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Circle()
                .fill(color.opacity(0.7))
                .frame(width: 40, height: 40)
                .overlay {
                    Text("\(location.residents.count)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }

            Text(location.name)
                .font(.caption2)
                .lineLimit(1)
                .frame(width: 60)
        }
    }
}

// MARK: - Loading Overlay
struct TimelineLoadingOverlay: View {
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).opacity(0.9))
    }
}

// MARK: - Empty State View
struct TimelineEmptyView: View {
    let title: String
    let message: String
    let systemImage: String
    let action: (() -> Void)?
    let actionTitle: String?

    init(
        title: String,
        message: String,
        systemImage: String,
        action: (() -> Void)? = nil,
        actionTitle: String? = nil
    ) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.action = action
        self.actionTitle = actionTitle
    }

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 50))
                .foregroundColor(.secondary)

            Text(title)
                .font(.title2)
                .fontWeight(.bold)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if let action, let actionTitle {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .cornerRadius(10)
                }
                .padding(.top, 8)
            }
        }
        .padding()
    }
}
