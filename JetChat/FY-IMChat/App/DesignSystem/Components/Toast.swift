//
//  Toast.swift
//  JetChat
//
//  Created by iOS.Jet on 2026/11/28.
//  Copyright © 2026 Jett. All rights reserved.
//

import UIKit

/// 纯 Swift 极轻量 Toast 提示框，替换传统第三方 HUD
public final class Toast {

    public static func show(_ message: String, duration: TimeInterval = 1.8) {
        DispatchQueue.main.async {
            guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap({ $0.windows })
                .first(where: { $0.isKeyWindow }) else { return }

            let toastLabel = UILabel()
            toastLabel.text = message
            toastLabel.textAlignment = .center
            toastLabel.font = DesignTokens.Typography.secondary
            toastLabel.textColor = .white
            toastLabel.backgroundColor = UIColor.black.withAlphaComponent(0.8)
            toastLabel.numberOfLines = 0
            toastLabel.layer.cornerRadius = DesignTokens.CornerRadius.md
            toastLabel.layer.masksToBounds = true
            toastLabel.alpha = 0

            let padding: CGFloat = 16
            let maxSize = CGSize(width: window.bounds.width - 64, height: 120)
            let expectedSize = toastLabel.sizeThatFits(maxSize)

            toastLabel.frame = CGRect(
                x: (window.bounds.width - expectedSize.width - padding * 2) / 2,
                y: window.bounds.height * 0.75,
                width: expectedSize.width + padding * 2,
                height: expectedSize.height + padding
            )

            window.addSubview(toastLabel)

            UIView.animate(withDuration: 0.25, animations: {
                toastLabel.alpha = 1
            }) { _ in
                UIView.animate(withDuration: 0.25, delay: duration, options: .curveEaseOut, animations: {
                    toastLabel.alpha = 0
                }) { _ in
                    toastLabel.removeFromSuperview()
                }
            }
        }
    }
}
