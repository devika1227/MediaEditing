//
//  UIImage+Extension.swift
//  MediaEditing
//
//  Created by Devika on 22/11/2026.
//

import UIKit

extension UIImage {
    
    //MARK: Rotation
    func rotatedClockwise(by degrees: CGFloat = 90) -> UIImage? {
        return rotated(by: abs(degrees))
    }
    
    func rotatedAntiClockwise(by degrees: CGFloat = 90) -> UIImage? {
        return rotated(by: -abs(degrees))
    }
    
    func rotated(by degrees: CGFloat) -> UIImage? {
        let radians = degrees * .pi / 180
        
        let rotatedViewBox = UIView(frame: CGRect(origin: .zero, size: size))
        rotatedViewBox.transform = CGAffineTransform(rotationAngle: radians)
        let rotatedSize = rotatedViewBox.frame.size
        
        let renderer = UIGraphicsImageRenderer(size: rotatedSize)
        return renderer.image { context in
            let cgContext = context.cgContext
            cgContext.translateBy(x: rotatedSize.width / 2, y: rotatedSize.height / 2)
            cgContext.rotate(by: radians)
            
            draw(in: CGRect(
                x: -size.width / 2,
                y: -size.height / 2,
                width: size.width,
                height: size.height
            ))
        }
    }
    
    //MARK: Brightness, Contrast & Saturation
    func extractColorMetrics() -> ImageColorMetrics? {
        guard let ciImage = CIImage(image: self) else { return nil }
        
        // Downsample to 64x64 for fast pixel analysis
        let sampleSize = 64
        let scaleX = CGFloat(sampleSize) / ciImage.extent.width
        let scaleY = CGFloat(sampleSize) / ciImage.extent.height
        let scaledImage = ciImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
        
        let pixelCount = sampleSize * sampleSize
        var bitmap = [UInt8](repeating: 0, count: pixelCount * 4)
        let context = CIContext(options: [.workingColorSpace: kCFNull!])
        
        context.render(
            scaledImage,
            toBitmap: &bitmap,
            rowBytes: sampleSize * 4,
            bounds: CGRect(x: 0, y: 0, width: sampleSize, height: sampleSize),
            format: .RGBA8,
            colorSpace: nil
        )
        
        var totalLuminance: Float = 0
        var totalSaturation: Float = 0
        var luminances = [Float]()
        luminances.reserveCapacity(pixelCount)
        
        for i in stride(from: 0, to: bitmap.count, by: 4) {
            let r = Float(bitmap[i]) / 255.0
            let g = Float(bitmap[i + 1]) / 255.0
            let b = Float(bitmap[i + 2]) / 255.0
            
            // Perceived Luminance (ITU-R BT.601)
            let lum = (0.299 * r) + (0.587 * g) + (0.114 * b)
            totalLuminance += lum
            luminances.append(lum)
            
            // HSV Saturation
            let maxC = max(r, g, b)
            let minC = min(r, g, b)
            let sat = maxC == 0 ? 0 : (maxC - minC) / maxC
            totalSaturation += sat
        }
        
        let avgBrightness = totalLuminance / Float(pixelCount)
        let avgSaturation = totalSaturation / Float(pixelCount)
        
        // RMS Contrast (standard deviation of luminance, normalized)
        var varianceSum: Float = 0
        for lum in luminances {
            let diff = lum - avgBrightness
            varianceSum += diff * diff
        }
        let stdDev = sqrt(varianceSum / Float(pixelCount))
        // Max theoretical stdDev for [0, 1] is 0.5; multiply by 2 to normalize to 0.0 - 1.0
        let normalizedContrast = min(max(stdDev * 2.0, 0.0), 1.0)
        
        return ImageColorMetrics(
            brightness: avgBrightness,
            contrast: normalizedContrast,
            saturation: avgSaturation
        )
    }
}
