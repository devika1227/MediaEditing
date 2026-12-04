//
//  FilterCollectionViewCell.swift
//  MediaEditing
//
//  Created by Devika on 15/11/2026.
//

import UIKit

class FilterCollectionViewCell: UICollectionViewCell {
    
    @IBOutlet weak var filterImageView: UIImageView!
    @IBOutlet weak var titleLabel: UILabel!
    
    override var isSelected: Bool {
        didSet {
            contentView.layer.borderWidth = isSelected
            ? 2
            : 0
            contentView.layer.borderColor = isSelected
            ? UIColor(red: 59/255, green: 134/255, blue: 247/255, alpha: 1.0).cgColor
            : .none
        }
    }
    
    func configure(with title: String) {
        titleLabel.text = title
        filterImageView.image = UIImage(named: title)
    }
}
