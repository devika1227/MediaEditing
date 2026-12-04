//
//  ZoomViewController.swift
//  MediaEditing
//
//  Created by Devika on 20/11/2026.
//

import UIKit

class ZoomViewController: UIViewController {
 
    @IBOutlet weak var zoomSlider: UISlider!
    
    weak var delegate: ImageEditProtocol?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Reset the zoom slider and scroll view to the minimum zoom scale (1.0) when clicking the CROP button
        NotificationCenter.default.addObserver(forName: .resetZoomSlider, object: nil, queue: .main) { [weak self] notification in
            guard let self else { return }
            self.zoomSlider.setValue(1.0, animated: false)
            delegate?.applyZoom(factor: CGFloat(self.zoomSlider.value))
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    @IBAction func zoomSliderAction(_ sender: UISlider) {
        delegate?.applyZoom(factor: CGFloat(sender.value))
    }
    
    @IBAction func rotationButtonAction(_ sender: UIButton) {
        // 0: Anti-clockwise, 1: Clockwise
        delegate?.applyRotation(isClockWise: sender.tag == 0 ? false : true)
    }
}
