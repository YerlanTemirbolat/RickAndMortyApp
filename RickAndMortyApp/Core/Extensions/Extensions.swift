//
//  Extensions.swift
//  RickAndMortyApp
//
//  Created by Yerlan on 04.02.2026.
//

import Foundation

// MARK: - String Extensions
extension String {
    var extractedId: Int? {
        guard let lastComponent = self.split(separator: "/").last else {
            return nil
        }
        return Int(lastComponent)
    }
}

// MARK: - Array Extensions
extension Array where Element == String {
    var extractedIds: [Int] {
        compactMap { $0.extractedId }
    }
}
