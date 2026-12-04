//
//  EditViewController.swift
//  MediaEditing
//
//  Created by Devika on 18/11/2026.
//

import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins
import AVFoundation

struct ImageColorMetrics {
    let brightness: Float // 0.0 (dark) to 1.0 (bright)
    let contrast: Float   // 0.0 (flat) to 1.0 (high contrast)
    let saturation: Float // 0.0 (grayscale) to 1.0 (vivid)
}

class EditViewController: BaseViewController {
    
    @IBOutlet weak var scrollView: UIScrollView!
    @IBOutlet weak var imageView: UIImageView!
    @IBOutlet weak var grayOverlayView: UIView!
    @IBOutlet weak var cropButton: UIButton!
    @IBOutlet weak var containerView: UIView!
    
    var editOption: ImageEditOption?
    private var cropRect: CGRect?
    private var initialMetrics: ImageColorMetrics?
    let originalImage = UIImage(named: "Original")
        
    private lazy var zoomVC: ZoomViewController = {
        let controller = storyboard?.instantiateViewController(withIdentifier: "ZoomViewController") as! ZoomViewController
        controller.delegate = self
        return controller
    }()
    private lazy var filterVC: FilterViewController = {
        let controller = storyboard?.instantiateViewController(withIdentifier: "FilterViewController") as! FilterViewController
        controller.delegate = self
        return controller
    }()
    private lazy var adjustColorVC: AdjustColorViewController = {
        let controller = storyboard?.instantiateViewController(withIdentifier: "AdjustColorViewController") as! AdjustColorViewController
        controller.delegate = self
        return controller
    }()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupUI()
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        
        cropImageAreaSetup()
    }
    
    @IBAction func cropButtonAction(_ sender: Any) {
        if editOption == .crop {
            guard let cropRect else { return }
            imageView.image = cropping(from: imageView, holeRectInGrayView: cropRect, grayView: grayOverlayView)
            NotificationCenter.default.post(name: .resetZoomSlider, object: self)
        } else if editOption == .adjustColor {
            // Post notification for update the actual brightness, contrast, and saturation when click RESET button
            if let initialMetrics {
                NotificationCenter.default.post(name: .adjustColorSlider, object: self, userInfo: ["colorMetrics": initialMetrics])
                imageView.image = originalImage
            }
        }
    }
    
    private func setupUI() {
        switch editOption {
        case .filter:
            addChildVC(filterVC)
            grayOverlayView.isHidden = true
            cropButton.isHidden = true
        case .crop:
            addChildVC(zoomVC)
            scrollViewSetup()
        case .adjustColor:
            addChildVC(adjustColorVC)
            grayOverlayView.isHidden = true
            cropButton.setTitle("RESET", for: .normal)
        
            // Post notification for update the actual brightness, contrast, and saturation
            if let extracted = imageView.image?.extractColorMetrics() {
                initialMetrics = extracted
                NotificationCenter.default.post(name: .adjustColorSlider, object: self, userInfo: ["colorMetrics": extracted])
            }
        default: break
        }
    }
    
    private func scrollViewSetup () {
        scrollView.minimumZoomScale = 1.0
        scrollView.maximumZoomScale = 3.0
        scrollView.zoomScale = 1.0
        scrollView.delegate = self
    }
}

extension EditViewController {
    private func cropImageAreaSetup() {
        // Convert the imageView's local bounds into grayOverlayView's coordinate system
        var holeRect = imageView.convert(imageView.bounds, to: grayOverlayView)
        
        if let imageSize = imageView.image?.size {
            if imageSize.height >= imageSize.width {
                let aspectRatio = imageSize.width / imageSize.height
                let width = imageView.bounds.height * aspectRatio
                holeRect = CGRect(origin: CGPoint(x: holeRect.origin.x + ((holeRect.size.width - width)/2), y: holeRect.origin.y), size: CGSize(width: width, height: holeRect.size.height))
            } else {
                let aspectRatio = imageSize.height / imageSize.width
                let height = imageView.bounds.width * aspectRatio
                holeRect = CGRect(origin: CGPoint(x: holeRect.origin.x, y: holeRect.origin.y + ((holeRect.size.height - height)/2)), size: CGSize(width: holeRect.size.width, height: height))
            }
        }
        
        cropRect = holeRect
        
        let fullPath = UIBezierPath(rect: grayOverlayView.bounds)
        let holePath = UIBezierPath(rect: holeRect)
        // Combine both paths into a single compound path
        fullPath.append(holePath)
        let maskLayer = CAShapeLayer()
        maskLayer.path = fullPath.cgPath
        // Use the even-odd fill rule so the overlapping inner rectangle becomes transparent and while the outer area remains visible
        maskLayer.fillRule = .evenOdd
        grayOverlayView.layer.mask = maskLayer
    }
    
    func cropping(
        from imageView: UIImageView,
        holeRectInGrayView: CGRect,
        grayView: UIView
    ) -> UIImage? {
        guard
            let orientedImage = imageView.image,
            orientedImage.size.width > 0,
            orientedImage.size.height > 0,
            imageView.bounds.width > 0,
            imageView.bounds.height > 0
        else {
            return nil
        }

        // Convert the hole rect from grayView coordinates into imageView coordinates
        let holeInImageView = grayView.convert(holeRectInGrayView, to: imageView)

        // Compute the actual aspect-fit image rect inside imageView.bounds
        let fittedImageRectInImageView = AVMakeRect(
            aspectRatio: orientedImage.size,
            insideRect: imageView.bounds
        )

        // Intersect with the fitted image rect to ignore letterbox/pillarbox padding
        let visibleCropInImageView = holeInImageView.intersection(fittedImageRectInImageView)
        guard !visibleCropInImageView.isNull,
              visibleCropInImageView.width > 0,
              visibleCropInImageView.height > 0 else {
            return nil
        }

        // Convert from imageView coordinates to orientedImage point coordinates
        // Aspect fit uses uniform scale across width and height
        let uniformScale = orientedImage.size.width / fittedImageRectInImageView.width

        var cropRectInImagePoints = CGRect(
            x: (visibleCropInImageView.origin.x - fittedImageRectInImageView.origin.x) * uniformScale,
            y: (visibleCropInImageView.origin.y - fittedImageRectInImageView.origin.y) * uniformScale,
            width: visibleCropInImageView.width * uniformScale,
            height: visibleCropInImageView.height * uniformScale
        )

        // Clamp to image bounds in point space
        let imageBounds = CGRect(origin: .zero, size: orientedImage.size)
        cropRectInImagePoints = cropRectInImagePoints.intersection(imageBounds)
        guard !cropRectInImagePoints.isNull,
              cropRectInImagePoints.width > 0,
              cropRectInImagePoints.height > 0 else {
            return nil
        }

        // Render the cropped region into a new UIImage
        let format = UIGraphicsImageRendererFormat()
        format.scale = orientedImage.scale
        format.opaque = false

        let renderer = UIGraphicsImageRenderer(size: cropRectInImagePoints.size, format: format)
        return renderer.image { _ in
            orientedImage.draw(
                at: CGPoint(x: -cropRectInImagePoints.origin.x, y: -cropRectInImagePoints.origin.y)
            )
        }
    }
}

extension EditViewController: UIScrollViewDelegate {
    func scrollViewDidZoom(_ scrollView: UIScrollView) {
        let _ = scrollView.zoomScale
        
        // Zoom based on image center
        let offsetX = max((scrollView.bounds.size.width - scrollView.contentSize.width) * 0.5, 0.0)
        let offsetY = max((scrollView.bounds.size.height - scrollView.contentSize.height) * 0.5, 0.0)
        imageView.center  = CGPointMake(scrollView.contentSize.width * 0.5 + offsetX, scrollView.contentSize.height * 0.5 + offsetY)
    }
    
    func viewForZooming(in scrollView: UIScrollView) -> UIView? {
        return imageView
    }
}

extension EditViewController: ImageEditProtocol {
    func applyFilter(filter: Filter) {
        showActivityIndicator()
        
        Task {
            let ciContext = CIContext(options: nil)
            let ciImage = CIImage(image: originalImage!)
            var ciFilter: CIFilter?
            
            switch filter {
            case .chrome:
                ciFilter = CIFilter(name: "CIPhotoEffectChrome")
            case .instant:
                ciFilter = CIFilter(name: "CIPhotoEffectInstant")
            case .mono:
                ciFilter = CIFilter(name: "CIPhotoEffectMono")
            case .noir:
                ciFilter = CIFilter(name: "CIPhotoEffectNoir")
            case .sepia:
                ciFilter = CIFilter(name: "CISepiaTone")
            case .tonal:
                ciFilter = CIFilter(name: "CIPhotoEffectTonal")
            case .original:
                imageView.image = originalImage
                
                await MainActor.run {
                    hideActivityIndicator()
                }
                return
            }
            
            if let ciFilter {
                ciFilter.setValue(ciImage, forKey: kCIInputImageKey)
                if ciFilter.inputKeys.contains(kCIInputIntensityKey) {
                    ciFilter.setValue(0.5, forKey: kCIInputIntensityKey)
                }
                
                if let outputImage = ciFilter.outputImage, let cgImage = ciContext.createCGImage(outputImage, from: outputImage.extent) {
                    let newImage = UIImage(cgImage: cgImage)
                    imageView.image = newImage
                }
            }
                        
            await MainActor.run {
                hideActivityIndicator()
            }
        }
    }
    
    func applyZoom(factor: CGFloat) {
        let clampedFactor = min(max(factor, scrollView.minimumZoomScale),
                                    scrollView.maximumZoomScale)
        scrollView.setZoomScale(clampedFactor, animated: false)
    }
    
    func applyRotation(isClockWise: Bool) {
        if isClockWise {
            imageView.image = imageView.image?.rotatedClockwise()
        } else {
            imageView.image = imageView.image?.rotatedAntiClockwise()
        }
    }
    
    func adjustColor(brightness: Float, contrast: Float, saturation: Float) {
        guard let initialMetrics else { return }
        let ciContext = CIContext(options: nil)
        let ciImage = CIImage(image: originalImage!)
        let ciFilter = CIFilter(name: "CIColorControls")
        
        // Calculate deltas from the image's starting metrics so 0 delta = original image
        // Brightness: CIColorControls expects -1.0 to 1.0 (0.0 = neutral)
        let brightnessInput = brightness - initialMetrics.brightness
        
        // Contrast: CIColorControls expects ~0.25 to 2.0 (1.0 = neutral)
        let contrastDelta = contrast - initialMetrics.contrast
        let contrastInput = max(0.25, 1.0 + (contrastDelta * 1.5))
        
        // Saturation: CIColorControls expects 0.0 to 2.0 (1.0 = neutral)
        let saturationDelta = saturation - initialMetrics.saturation
        let saturationInput = max(0.0, 1.0 + (saturationDelta * 2.0))
        
        if let ciFilter {
            ciFilter.setValue(ciImage, forKey: kCIInputImageKey)
            ciFilter.setValue(brightnessInput, forKey: kCIInputBrightnessKey)
            ciFilter.setValue(contrastInput, forKey: kCIInputContrastKey)
            ciFilter.setValue(saturationInput, forKey: kCIInputSaturationKey)
            
            if let outputCIImage = ciFilter.outputImage,
               let cgImage = ciContext.createCGImage(outputCIImage, from: outputCIImage.extent) {
                imageView.image = UIImage(cgImage: cgImage)
            }
        }
    }
}

extension EditViewController {

    private func addChildVC(_ child: UIViewController) {
        // Register as child
        addChild(child)
        
        // Add view and pin to container edges with Auto Layout
        child.view.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(child.view)
        
        NSLayoutConstraint.activate([
            child.view.topAnchor.constraint(equalTo: containerView.topAnchor),
            child.view.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            child.view.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])
        
        // Notify child that transition is complete
        child.didMove(toParent: self)
    }

    private func removeChildVC(_ child: UIViewController) {
        // Notify child it is about to be removed
        child.willMove(toParent: nil)
        // Remove its view from the container
        child.view.removeFromSuperview()
        // Unregister from parent
        child.removeFromParent()
    }
}
