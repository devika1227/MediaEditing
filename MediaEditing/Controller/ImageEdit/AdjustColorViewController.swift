//
//  AdjustColorViewController.swift
//  MediaEditing
//
//  Created by Devika on 22/11/2026.
//

import UIKit

class AdjustColorViewController: UIViewController {

    @IBOutlet weak var brightnessSlider: UISlider!
    @IBOutlet weak var contrastSlider: UISlider!
    @IBOutlet weak var saturationSlider: UISlider!
    
    weak var delegate: ImageEditProtocol?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        // Extracted brightness, contrast, and saturation from the image to set the initial slider values
        NotificationCenter.default.addObserver(forName: .adjustColorSlider, object: nil, queue: .main) { [weak self] notification in
            guard let self else { return }
            guard let userInfo = notification.userInfo?["colorMetrics"] as? ImageColorMetrics else { return }
            brightnessSlider.value = userInfo.brightness
            contrastSlider.value = userInfo.contrast
            saturationSlider.value = userInfo.saturation
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
  
    @IBAction func sliderValueChanged(_ sender: UISlider) {
        delegate?.adjustColor(brightness: brightnessSlider.value, contrast: contrastSlider.value, saturation: saturationSlider.value)
    }
}
