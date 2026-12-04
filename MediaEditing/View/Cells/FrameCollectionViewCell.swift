//
//  FrameCollectionViewCell.swift
//  MediaEditing
//
//  Created by Devika on 15/11/2026.
//

import UIKit

class FrameCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var imageView: UIImageView!
    
    override var isSelected: Bool {
        didSet {
            if isSelected {
                contentView.animateBulge(scale: 1.09)
                contentView.layer.borderColor = UIColor.black.cgColor
                contentView.layer.borderWidth = 1
            } else {
                contentView.transform = .identity
                contentView.backgroundColor = .none
                contentView.layer.borderWidth = 0
            }
        }
    }
    
    func configure(with items: VideoItems, category: Category) {
        imageView.image = category == .frame ? items.frame : items.background
    }
}
