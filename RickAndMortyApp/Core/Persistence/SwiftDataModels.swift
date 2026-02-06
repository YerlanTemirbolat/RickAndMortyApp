//
//  SwiftDataModels.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 06.02.2026.
//

import Foundation
import SwiftData
import SwiftUI

// MARK: - Cached Character Model
@Model
final class CachedCharacter {
    @Attribute(.unique) var id: Int
    var name: String
    var statusRaw: String
    var species: String
    var type: String
    var genderRaw: String
    var originName: String
    var originURL: String
    var locationName: String
    var locationURL: String
    var image: String
    var episodeURLs: [String]
    var url: String
    var created: String
    var lastSynced: Date

    init(
        id: Int,
        name: String,
        statusRaw: String,
        species: String,
        type: String,
        genderRaw: String,
        originName: String,
        originURL: String,
        locationName: String,
        locationURL: String,
        image: String,
        episodeURLs: [String],
        url: String,
        created: String,
        lastSynced: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.statusRaw = statusRaw
        self.species = species
        self.type = type
        self.genderRaw = genderRaw
        self.originName = originName
        self.originURL = originURL
        self.locationName = locationName
        self.locationURL = locationURL
        self.image = image
        self.episodeURLs = episodeURLs
        self.url = url
        self.created = created
        self.lastSynced = lastSynced
    }

    convenience init(from character: Character) {
        self.init(
            id: character.id,
            name: character.name,
            statusRaw: character.status.rawValue,
            species: character.species,
            type: character.type,
            genderRaw: character.gender.rawValue,
            originName: character.origin.name,
            originURL: character.origin.url,
            locationName: character.location.name,
            locationURL: character.location.url,
            image: character.image,
            episodeURLs: character.episode,
            url: character.url,
            created: character.created
        )
    }

    func toDomainEntity() -> Character {
        Character(
            id: id,
            name: name,
            status: CharacterStatus(rawValue: statusRaw) ?? .unknown,
            species: species,
            type: type,
            gender: CharacterGender(rawValue: genderRaw) ?? .unknown,
            origin: CharacterLocation(name: originName, url: originURL),
            location: CharacterLocation(name: locationName, url: locationURL),
            image: image,
            episode: episodeURLs,
            url: url,
            created: created
        )
    }

    func update(from character: Character) {
        name = character.name
        statusRaw = character.status.rawValue
        species = character.species
        type = character.type
        genderRaw = character.gender.rawValue
        originName = character.origin.name
        originURL = character.origin.url
        locationName = character.location.name
        locationURL = character.location.url
        image = character.image
        episodeURLs = character.episode
        url = character.url
        created = character.created
        lastSynced = Date()
    }
}

// MARK: - Cached Episode Model
@Model
final class CachedEpisode {
    @Attribute(.unique) var id: Int
    var name: String
    var airDate: String
    var episode: String
    var characterURLs: [String]
    var url: String
    var created: String
    var lastSynced: Date

    init(
        id: Int,
        name: String,
        airDate: String,
        episode: String,
        characterURLs: [String],
        url: String,
        created: String,
        lastSynced: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.airDate = airDate
        self.episode = episode
        self.characterURLs = characterURLs
        self.url = url
        self.created = created
        self.lastSynced = lastSynced
    }

    convenience init(from episode: Episode) {
        self.init(
            id: episode.id,
            name: episode.name,
            airDate: episode.airDate,
            episode: episode.episode,
            characterURLs: episode.characters,
            url: episode.url,
            created: episode.created
        )
    }

    func toDomainEntity() -> Episode {
        Episode(
            id: id,
            name: name,
            airDate: airDate,
            episode: episode,
            characters: characterURLs,
            url: url,
            created: created
        )
    }

    func update(from episode: Episode) {
        name = episode.name
        airDate = episode.airDate
        self.episode = episode.episode
        characterURLs = episode.characters
        url = episode.url
        created = episode.created
        lastSynced = Date()
    }
}

// MARK: - Cached Location Model
@Model
final class CachedLocation {
    @Attribute(.unique) var id: Int
    var name: String
    var type: String
    var dimension: String
    var residentURLs: [String]
    var url: String
    var created: String
    var lastSynced: Date

    init(
        id: Int,
        name: String,
        type: String,
        dimension: String,
        residentURLs: [String],
        url: String,
        created: String,
        lastSynced: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.dimension = dimension
        self.residentURLs = residentURLs
        self.url = url
        self.created = created
        self.lastSynced = lastSynced
    }

    convenience init(from location: Location) {
        self.init(
            id: location.id,
            name: location.name,
            type: location.type,
            dimension: location.dimension,
            residentURLs: location.residents,
            url: location.url,
            created: location.created
        )
    }

    func toDomainEntity() -> Location {
        Location(
            id: id,
            name: name,
            type: type,
            dimension: dimension,
            residents: residentURLs,
            url: url,
            created: created
        )
    }

    func update(from location: Location) {
        name = location.name
        type = location.type
        dimension = location.dimension
        residentURLs = location.residents
        url = location.url
        created = location.created
        lastSynced = Date()
    }
}
