//
//  VideoServiceManager.swift
//  MediaEditing
//
//  Created by Devika on 16/11/2026.
//

import UIKit
import AVFoundation
import CoreImage

class VideoServiceManager {
    static let shared = VideoServiceManager()
    private init() { }
  
    func addFrameToVideo(videoUrl: URL, frameImage: UIImage, exportUrl: URL) async -> Bool {
        let asset = AVURLAsset(url: videoUrl)

        do {
            removeFileIfExist(exportUrl)

            let videoTracks = try await asset.loadTracks(withMediaType: .video)
            guard let videoTrack = videoTracks.first else {
                throw NSError(domain: "VideoTrackError", code: -1, userInfo: nil)
            }

            let duration = try await asset.load(.duration)
            let preferredTransform = try await videoTrack.load(.preferredTransform)
            let rawNaturalSize = try await videoTrack.load(.naturalSize)
            let audioTracks = try await asset.loadTracks(withMediaType: .audio)

            // Bake UIImage orientation into pixels so top/bottom/left/right never swap
            guard let cgFrameImage = normalizedCGImage(from: frameImage) else {
                throw NSError(domain: "FrameImageError", code: -2, userInfo: nil)
            }

            // Compute oriented video dimensions after preferredTransform
            let transformedRect = CGRect(origin: .zero, size: rawNaturalSize).applying(preferredTransform)
            let orientedVideoSize = CGSize(
                width: abs(transformedRect.width),
                height: abs(transformedRect.height)
            )
            let renderSize = orientedVideoSize

            // Composition for video + audio
            let composition = AVMutableComposition()
            guard let compositionVideoTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid
            ) else {
                throw NSError(domain: "CompositionTrackError", code: -3, userInfo: nil)
            }

            let timeRange = CMTimeRange(start: .zero, duration: duration)
            try compositionVideoTrack.insertTimeRange(timeRange, of: videoTrack, at: .zero)

            for audioTrack in audioTracks {
                if let compositionAudioTrack = composition.addMutableTrack(
                    withMediaType: .audio,
                    preferredTrackID: kCMPersistentTrackID_Invalid
                ) {
                    try compositionAudioTrack.insertTimeRange(timeRange, of: audioTrack, at: .zero)
                }
            }

            // Normalize origin after rotation so video fills renderSize completely
            let normalizeOriginTransform = CGAffineTransform(
                translationX: -transformedRect.minX,
                y: -transformedRect.minY
            )
            let finalTransform = preferredTransform.concatenating(normalizeOriginTransform)

            // Overlay layers: video underneath, oriented frame stretched to wrap all 4 sides
            let renderRect = CGRect(origin: .zero, size: renderSize)

            let videoLayer = CALayer()
            videoLayer.frame = renderRect
            videoLayer.contentsGravity = .resizeAspect

            let frameLayer = CALayer()
            frameLayer.frame = renderRect
            frameLayer.contents = cgFrameImage
            frameLayer.contentsGravity = .resize

            let overlayLayer = CALayer()
            overlayLayer.frame = renderRect
            overlayLayer.isGeometryFlipped = true
            overlayLayer.addSublayer(videoLayer)
            overlayLayer.addSublayer(frameLayer)

            // Video composition
            let videoComposition = AVMutableVideoComposition()
            videoComposition.renderSize = renderSize
            videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
            videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(
                postProcessingAsVideoLayer: videoLayer,
                in: overlayLayer
            )

            let instruction = AVMutableVideoCompositionInstruction()
            instruction.timeRange = timeRange

            let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack)
            layerInstruction.setTransform(finalTransform, at: .zero)

            instruction.layerInstructions = [layerInstruction]
            videoComposition.instructions = [instruction]

            let exportedPath = try await exportVideo(
                composition: composition,
                videoComposition: videoComposition,
                exportUrl: exportUrl
            )
            return exportedPath != nil
        } catch {
            debugPrint("VideoServiceError: \(error)")
            return false
        }
    }
    
    private func normalizedCGImage(from image: UIImage) -> CGImage? {
        if image.imageOrientation == .up, let cgImage = image.cgImage {
            return cgImage
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        let normalizedImage = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        return normalizedImage.cgImage
    }
    
    func mergeVideoWithBackground(backgroundImage: UIImage, videoUrl: URL, exportUrl: URL) async -> Bool {
        // Remove any existing file at the destination path
        removeFileIfExist(exportUrl)
        
        let asset = AVURLAsset(url: videoUrl)
        
        do {
            // Load video track
            let videoTracks = try await asset.loadTracks(withMediaType: .video)
            guard let videoTrack = videoTracks.first else {
                throw NSError(domain: "VideoTrackError", code: -1, userInfo: nil)
            }

            // Load video properties
            let duration = try await asset.load(.duration)
            let transform = try await videoTrack.load(.preferredTransform)
            let naturalSize = try await videoTrack.load(.naturalSize).applying(transform)
            let audioTracks = try await asset.loadTracks(withMediaType: .audio)
            
            let size = naturalSize.applying(transform)
            let videoSize = CGSize(width: abs(size.width), height: abs(size.height))
            
            // Creates an AVMutableComposition, which will be used to hold the video content
            let composition = AVMutableComposition()
            guard let compositionVideoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
                throw NSError(domain: "CompositionTrackError", code: -1, userInfo: nil)
            }

            // Insert video track into composition
            try compositionVideoTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: videoTrack, at: .zero)
            
            // Add audio track
            if let audioTrack = audioTracks.first,
               let compositionAudioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
                try compositionAudioTrack.insertTimeRange(CMTimeRange(start: .zero, duration: duration), of: audioTrack, at: .zero)
            }
            
            // Create background layer
            let backgroundLayer = CALayer()
            backgroundLayer.contents = backgroundImage.cgImage
            let renderSize = CGSize(width: 1080, height: 1080)
            backgroundLayer.frame = CGRect(origin: .zero, size: renderSize)
            
            // Create video layer
            let videoLayer = CALayer()
            var height = 0.0
            var width = 0.0
            var aspectRatio = 0.0
            
            /**
             Height is larger than width: (height is calculate based on width)
                AspectRatio = Width / Height
             Width is large than height: (width is calculate based on height)
                AspectRatio = Height / Width
             */
            if videoSize.height >= videoSize.width {
                height = renderSize.height * 0.7
                aspectRatio = videoSize.width / videoSize.height
                width = height * aspectRatio
            } else {
                width = renderSize.width * 0.7
                aspectRatio = videoSize.height / videoSize.width
                height = width * aspectRatio
            }

            let videoOrigin = CGPoint(
                x: (backgroundLayer.bounds.width - width) / 2,
                y: (backgroundLayer.bounds.height - height) / 2
            )
            videoLayer.frame = CGRect(origin: videoOrigin, size: CGSize(width: width, height: height))
    
            // Create shadow layer
            let shadowLayer = CALayer()
            shadowLayer.frame = videoLayer.bounds
            // Set shadow
            shadowLayer.shadowColor = UIColor.black.cgColor
            shadowLayer.shadowOpacity = 0.29
            shadowLayer.shadowOffset = CGSize(width: 0, height: -3)
            shadowLayer.shadowRadius = 8
            shadowLayer.addSublayer(videoLayer)
            
            // Create parent overlay layer
            let overlayLayer = CALayer()
            overlayLayer.frame = CGRect(origin: .zero, size: renderSize)
            overlayLayer.addSublayer(backgroundLayer)
            overlayLayer.addSublayer(shadowLayer)

            let scaleTransform = CGAffineTransform.identity.scaledBy(x: renderSize.width / (naturalSize.width),
                                                                     y: renderSize.height / (naturalSize.height))
            
            // Create video composition
            let videoComposition = AVMutableVideoComposition()
            videoComposition.renderSize = renderSize  // Sets the final output size
            videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
            videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(postProcessingAsVideoLayer: videoLayer, in: overlayLayer)
            
            let instruction = AVMutableVideoCompositionInstruction()
            instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
            
            let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compositionVideoTrack)
            layerInstruction.setTransform(scaleTransform, at: .zero)
            
            instruction.layerInstructions = [layerInstruction]
            videoComposition.instructions = [instruction]
            
            // Export the Video
            if let _ = try await exportVideo(composition: composition, videoComposition: videoComposition, exportUrl: exportUrl) {
                return true
            }
        } catch {
            debugPrint("VideoServiceError: \(error)")
        }
        return false
    }
    
    private func exportVideo(composition: AVMutableComposition, videoComposition: AVMutableVideoComposition, exportUrl: URL) async throws -> URL? {
        let exporter = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality)
        exporter?.videoComposition = videoComposition
        exporter?.outputURL = exportUrl
        exporter?.outputFileType = .mp4
        
        return try await withCheckedThrowingContinuation { continuation in
            exporter?.exportAsynchronously {
                if exporter?.status == .completed {
                    continuation.resume(returning: exportUrl)
                } else if let error = exporter?.error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume(throwing: NSError(domain: "VideoExportError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unknown export error"]))
                }
            }
        }
    }
    
    func extractMetadata(from videoURL: URL, isEvoCinema: Bool = false) async throws -> Date? {
        do {
            let asset = AVAsset(url: videoURL)
            // Creation date represents the shooting date in Evo Cinema.
            let metadata = try await asset.load(.creationDate)
            let date = try await metadata?.load(.dateValue)
            return date
        } catch {
            debugPrint("VideoMetaDataExtractionError: \(error)")
        }
        return nil
    }
    
    func getVideoDuration(videoPath: URL, completion: @escaping (Int?) -> Void) {
        let asset = AVAsset(url: videoPath)
        Task {
            do {
                let duration = try await asset.load(.duration)
                let totalSeconds = Int(CMTimeGetSeconds(duration).rounded())
                completion(totalSeconds)
            } catch {
                completion(nil)
            }
        }
    }
    
    // Enable audio in silent mode
    func enableAudioInSilentMode() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch(let error) {
            debugPrint(error.localizedDescription)
        }
    }
    
    private func removeFileIfExist(_ url: URL) {
        if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
    }
}
