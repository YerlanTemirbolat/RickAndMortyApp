//
//  Entities.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import Foundation
import SwiftUI

// MARK: - Character Entity
struct Character: Identifiable, Hashable, Codable {
    let id: Int
    let name: String
    let status: CharacterStatus
    let species: String
    let type: String
    let gender: CharacterGender
    let origin: CharacterLocation
    let location: CharacterLocation
    let image: String
    let episode: [String]
    let url: String
    let created: String

    var statusColor: Color {
        switch status {
        case .alive: return .green
        case .dead: return .red
        case .unknown: return .gray
        }
    }
}

enum CharacterStatus: String, Codable {
    case alive = "Alive"
    case dead = "Dead"
    case unknown = "unknown"
}

enum CharacterGender: String, Codable {
    case female = "Female"
    case male = "Male"
    case genderless = "Genderless"
    case unknown = "unknown"
}

struct CharacterLocation: Hashable, Codable {
    let name: String
    let url: String
}

// MARK: - Episode Entity
struct Episode: Identifiable, Hashable, Codable {
    let id: Int
    let name: String
    let airDate: String
    let episode: String
    let characters: [String]
    let url: String
    let created: String

    enum CodingKeys: String, CodingKey {
        case id, name, episode, characters, url, created
        case airDate = "air_date"
    }

    var seasonEpisode: (season: Int, episode: Int)? {
        let pattern = "S(\\d+)E(\\d+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: episode, range: NSRange(episode.startIndex..., in: episode)),
              let seasonRange = Range(match.range(at: 1), in: episode),
              let episodeRange = Range(match.range(at: 2), in: episode),
              let season = Int(episode[seasonRange]),
              let episodeNum = Int(episode[episodeRange]) else {
            return nil
        }
        return (season, episodeNum)
    }
}

// MARK: - Location Entity
struct Location: Identifiable, Hashable, Codable {
    let id: Int
    let name: String
    let type: String
    let dimension: String
    let residents: [String]
    let url: String
    let created: String
}

// MARK: - Paginated Response
struct PaginatedResponse<T: Codable>: Codable {
    let info: PageInfo
    let results: [T]
}

struct PageInfo: Codable {
    let count: Int
    let pages: Int
    let next: String?
    let prev: String?
}
