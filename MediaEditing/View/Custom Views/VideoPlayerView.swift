//
//  VideoPlayerView.swift
//  MediaEditing
//
//  Created by Devika on 16/11/2026.
//

import UIKit
import AVFoundation

class VideoPlayerView: UIImageView {
    private var playerLayer: AVPlayerLayer?
    private var player: AVPlayer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    // Ensure the video layer resizes correctly when the parent view bounds change
    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer?.frame = self.bounds
    }

    private func setupView() {
        backgroundColor = .black
    }

    func configure(with url: URL) {
        // 1. Create the AVPlayer and AVPlayerItem
        let playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)
        
        // 2. Setup the Player Layer
        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = .resizeAspect // Similar to UIImageView's .scaleAspectFill
        playerLayer.frame = self.bounds
        
        // Remove any existing layers if configured multiple times
        self.layer.sublayers?.forEach { $0.removeFromSuperlayer() }
        self.layer.addSublayer(playerLayer)
        self.playerLayer = playerLayer

        // 3. Optional: Loop the video automatically
        NotificationCenter.default.addObserver(
            forName: AVPlayerItem.didPlayToEndTimeNotification,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            self?.player?.seek(to: .zero)
            self?.player?.play()
        }

        // 4. Start playing
        player?.play()
    }
}
