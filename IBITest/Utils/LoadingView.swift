//
//  LoadingView.swift
//  IBITest
//
//  Created by Kembene Nkem on 17/06/2026.
//

import UIKit
import SwiftUI

class LoadingView: UIView {

    private var didSetupWaveform = false

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !didSetupWaveform, bounds.width > 0, bounds.height > 0 else { return }
        didSetupWaveform = true
        setupWaveform()
    }

    func setupWaveform() {
        let ripple = CAShapeLayer()
        ripple.bounds = CGRect(x: 0, y: 0, width: 10, height: 10)
        ripple.position = .init(x: 10, y: 10)
        ripple.path = UIBezierPath(ovalIn: ripple.bounds).cgPath
        ripple.fillColor = UIColor.systemBlue.withAlphaComponent(0.5).cgColor
        ripple.strokeColor = UIColor.systemBlue.cgColor
        ripple.lineWidth = 2
        self.layer.addSublayer(ripple)

        // Scale up
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 1
        scale.toValue = 5
        scale.autoreverses = true
        scale.repeatCount = .infinity

        // Fade out
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        fade.autoreverses = true
        fade.repeatCount = .infinity

        let group = CAAnimationGroup()
        group.animations = [scale, fade]
        group.duration = 0.6
        group.repeatCount = .infinity
        group.timingFunction = CAMediaTimingFunction(name: .easeOut)

        // Remove layer when done
        CATransaction.begin()
        CATransaction.setCompletionBlock {
            ripple.removeFromSuperlayer()
        }
        ripple.add(group, forKey: "ripple")
        CATransaction.commit()
    }
}

// MARK: - SwiftUI wrapper

struct WaveformLoadingView: UIViewRepresentable {
    func makeUIView(context: Context) -> LoadingView { LoadingView() }
    func updateUIView(_ uiView: LoadingView, context: Context) {}
}
