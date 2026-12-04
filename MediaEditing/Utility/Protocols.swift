//
//  Protocols.swift
//  MediaEditing
//
//  Created by Devika on 23/11/2026.
//

import UIKit

//MARK: ImageEditProtocol
protocol ImageEditProtocol: AnyObject {
    func applyFilter(filter: Filter)
    func applyZoom(factor: CGFloat)
    func applyRotation(isClockWise: Bool)
    func adjustColor(brightness: Float, contrast: Float, saturation: Float)
}
extension ImageEditProtocol {
    func applyFilter(filter: Filter) { return }
    func applyZoom(factor: CGFloat) { return }
    func applyRotation(isClockWise: Bool) { return }
    func adjustColor(brightness: Float, contrast: Float, saturation: Float) { return }
}
