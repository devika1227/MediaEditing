//
//  UIView+Extension.swift
//  MediaEditing
//
//  Created by Devika on 22/11/2026.
//

import UIKit

extension UIView {
   
    func animateBulge(
        scale: CGFloat = 1.08,
        duration: TimeInterval = 0.28,
        damping: CGFloat = 0.55,
        velocity: CGFloat = 0.8,
        completion: (() -> Void)? = nil
    ) {
        layer.removeAnimation(forKey: "transform.scale")
        UIView.animate(
            withDuration: duration,
            delay: 0,
            usingSpringWithDamping: damping,
            initialSpringVelocity: velocity,
            options: [.allowUserInteraction, .beginFromCurrentState],
            animations: {
                self.transform = CGAffineTransform(scaleX: scale, y: scale)
            },
            completion: nil
        )
    }
}
