//
//  VideoItems.swift
//  MediaEditing
//
//  Created by Devika on 23/11/2026.
//

import UIKit

//MARK: Frame & Background
nonisolated struct VideoItems: Hashable {
    let id: UUID
    let frame: UIImage?
    let background: UIImage?
    
    init(frame: String, background: String) {
        self.id = UUID()
        self.frame = UIImage(named: frame)
        self.background = UIImage(named: background)
    }
}
