//
//  VideoViewController.swift
//  MediaEditing
//
//  Created by Devika on 16/11/2026.
//

import UIKit

class VideoViewController: UIViewController {

    @IBOutlet weak var imageView: VideoPlayerView!
    @IBOutlet weak var segmentControl: UISegmentedControl!
    
    private var videoUrl: URL?
    
    override func viewDidLoad() {
        super.viewDidLoad()
                
        if let videoPath = Bundle.main.path(forResource: "video-vertical", ofType: "mp4") {
            let videoUrl = URL(fileURLWithPath: videoPath)
            imageView.configure(with: videoUrl)
        }
    }
    
    @IBAction func segmentAction(_ sender: UISegmentedControl) {
        if sender.selectedSegmentIndex == 0 {
            if let videoPath = Bundle.main.path(forResource: "video-vertical", ofType: "mp4") {
                let videoUrl = URL(fileURLWithPath: videoPath)
                imageView.configure(with: videoUrl)
            }
        } else {
            if let videoPath = Bundle.main.path(forResource: "video-horizontal", ofType: "mp4") {
                videoUrl = URL(fileURLWithPath: videoPath)
                imageView.configure(with: videoUrl!)
            }
        }
    }
    
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let childVC = segue.destination as? FrameViewController {
            childVC.videoUrl = videoUrl
        }
    }
    
}
