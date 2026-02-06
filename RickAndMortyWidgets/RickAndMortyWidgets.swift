//
//  RickAndMortyWidgets.swift
//  RickAndMortyWidgets
//
//  Created by Yerlan on 06.02.2026.
//

import WidgetKit
import SwiftUI

@main
struct RickAndMortyWidgets: WidgetBundle {
    var body: some Widget {
        RandomCharacterWidget()
        EpisodeCountdownWidget()
        CharacterOfDayWidget()
    }
}
