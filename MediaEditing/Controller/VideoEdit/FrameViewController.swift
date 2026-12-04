//
//  FrameViewController.swift
//  MediaEditing
//
//  Created by Devika on 15/11/2026.
//

import UIKit

class FrameViewController: BaseViewController {
    
    @IBOutlet weak var collectionView: UICollectionView!
    
    private var items = [VideoItems]()
    private var dataSource: UICollectionViewDiffableDataSource<Section, VideoItems>!
    private var selectedItem: UIImage?
    private var exportUrl: URL?
    private var selectedCategory: Category = .frame
    var videoUrl: URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        for i in 1...10 {
            items.append(VideoItems(frame: "Frame\(i)", background: "Bg\(i)"))
        }
        configCollectionView()
    }
    
    @IBAction func segmentAction(_ sender: UISegmentedControl) {
        if sender.selectedSegmentIndex == 0 {
            selectedCategory = .frame
        } else {
            selectedCategory = .background
        }
        reloadData()
    }
    
    @IBAction func exportButtonAction(_ sender: Any) {
        if let videoUrl, let image = selectedItem {
            showActivityIndicator()
            
            let fileManager = FileManager.default
            let documentsDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
            exportUrl = documentsDirectory.appendingPathComponent("video_\(UUID().uuidString).mp4")
            
            guard let exportUrl else { return }
            
            let loader = UIActivityIndicatorView(style: .medium)
            loader.hidesWhenStopped = true
            loader.color = .blue
            loader.startAnimating()
            
            var success: Bool?
            
            Task {
                if selectedCategory == .frame {
                    success = await VideoServiceManager.shared.addFrameToVideo(
                        videoUrl: videoUrl,
                        frameImage: image,
                        exportUrl: exportUrl
                    )
                } else {
                    success = await VideoServiceManager.shared.mergeVideoWithBackground(
                        backgroundImage: image,
                        videoUrl: videoUrl,
                        exportUrl: exportUrl
                    )
                }
                loader.stopAnimating()

                if let success, success {
                    debugPrint("Video saved at: \(exportUrl)")
                    
                    await MainActor.run {
                        hideActivityIndicator()
                    }
                    
                    if let resultVC = storyboard?.instantiateViewController(withIdentifier: "ResultViewController") as? ResultViewController {
                        resultVC.exportUrl = exportUrl
                        navigationController?.pushViewController(resultVC, animated: true)
                    }
                } else {
                    debugPrint("Video saving failed: \(exportUrl)")
                    await MainActor.run {
                        hideActivityIndicator()
                    }
                }
            }
        }
    }
    
    // MARK: - Collectionview Config
    private func configCollectionView() {
        collectionView.allowsSelection = true
        collectionView.allowsMultipleSelection = false
        
        collectionView.collectionViewLayout = createLayout()
        configureDataSource()
        applySnapshot()
    }
    
    // Layout
   private func createLayout() -> UICollectionViewLayout {
       let layout = UICollectionViewFlowLayout()
       layout.scrollDirection = .vertical
       
       let spacing: CGFloat = 12
       let width = view.bounds.width

       layout.minimumLineSpacing = spacing
       layout.minimumInteritemSpacing = spacing
       
       let inset: CGFloat = 16
       let columns: CGFloat = UIDevice.current.userInterfaceIdiom == .phone ? 2 : 3
       
       let itemWidth = (width - (inset * 2) - (spacing * (columns - 1))) / columns
       
       layout.itemSize = CGSize(
        width: itemWidth,
        height: 120
       )
       
       layout.sectionInset = UIEdgeInsets(
        top: inset,
        left: inset,
        bottom: inset,
        right: inset
       )
       
       return layout
   }

    // Diffable DataSource
    private func configureDataSource() {
        dataSource = UICollectionViewDiffableDataSource<Section, VideoItems>(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, items in

            guard let self, let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: "FrameCollectionViewCell",
                for: indexPath
            ) as? FrameCollectionViewCell else {
                return UICollectionViewCell()
            }

            cell.configure(with: items, category: selectedCategory)

            return cell
        }
    }

    // Snapshot
    private func applySnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, VideoItems>()
        snapshot.appendSections([.main])
        snapshot.appendItems(items, toSection: .main)

        dataSource.apply(snapshot, animatingDifferences: true)
    }
    
    // Datasource Reload
    private func reloadData() {
        var snapshot = NSDiffableDataSourceSnapshot<Section, VideoItems>()
        snapshot.appendSections([.main])
        snapshot.appendItems(items)

        dataSource.applySnapshotUsingReloadData(snapshot)
    }
}

extension FrameViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let cell = collectionView.cellForItem(at: indexPath) {
            if cell.isSelected {
                cell.isSelected = false
            } else {
                cell.isSelected = true
            }
        }
        selectedItem = selectedCategory == .frame ? items[indexPath.row].frame : items[indexPath.row].background
    }
}
