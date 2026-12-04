//
//  Enum.swift
//  MediaEditing
//
//  Created by Devika on 19/11/2026.
//

import UIKit

nonisolated enum Section: Hashable {
  case main
}

enum Category {
    case frame, background
}

enum Filter: String {
    case chrome = "Chrome", instant = "Instant", mono = "Mono", noir = "Noir", sepia = "Sepia", tonal = "Tonal"
    case original = "Original"
}

enum ImageEditOption {
    case filter, crop, adjustColor
}
