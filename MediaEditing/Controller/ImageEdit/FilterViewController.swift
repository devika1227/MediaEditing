//
//  FilterViewController.swift
//  MediaEditing
//
//  Created by Devika on 19/11/2026.
//

import UIKit

class FilterViewController: UIViewController {
    
    @IBOutlet weak var collectionView: UICollectionView!
    
    private let filters = [Filter.original.rawValue, Filter.chrome.rawValue, Filter.instant.rawValue, Filter.mono.rawValue, Filter.noir.rawValue, Filter.sepia.rawValue, Filter.tonal.rawValue]
    weak var delegate: ImageEditProtocol?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        collectionViewSetup()
    }
    
    private func collectionViewSetup() {
        collectionView.allowsSelection = true
        collectionView.allowsMultipleSelection = false
    }
}

extension FilterViewController: UICollectionViewDelegate, UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return filters.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "FilterCollectionViewCell", for: indexPath) as? FilterCollectionViewCell else { return UICollectionViewCell() }
        cell.configure(with: filters[indexPath.row])
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let cell = collectionView.cellForItem(at: indexPath) {
            if cell.isSelected {
                cell.isSelected = false
            } else {
                cell.isSelected = true
            }
        }
        guard let filter = Filter(rawValue: filters[indexPath.row]) else { return }
        delegate?.applyFilter(filter: filter)
    }
}
