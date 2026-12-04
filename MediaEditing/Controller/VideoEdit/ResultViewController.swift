//
//  ResultViewController.swift
//  MediaEditing
//
//  Created by Devika on 17/11/2026.
//

import UIKit

class ResultViewController: BaseViewController {

    @IBOutlet weak var resultImageView: VideoPlayerView!
    
    var exportUrl: URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        if let videoUrl = exportUrl {
            resultImageView.configure(with: videoUrl)
        }
    }
    
    override func backButtonTapped() {
        super.backButtonTapped()
        removeFile(exportUrl)
    }
    
    @IBAction func tryNewButtonAction(_ sender: Any) {
        backButtonTapped()
    }
}
