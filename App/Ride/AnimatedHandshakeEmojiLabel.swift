//
//  AnimatedHandshakeEmojiLabel.swift
//  Ride
//
//  Created by William Henderson on 6/14/2022.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import UIKit

struct MultiSkintoneHandshakeEmoji {
    private static let rightwardBaseEmoji = "🫱"
    private static let leftwardBaseEmoji = "🫲"
    private static let zeroWidthJoin = "‍"
    
    static var randomHandShake: String {
        get {
            if #available(iOS 15.4, *) {
                return rightwardBaseEmoji + String.emojiSkinToneModifiers[Int(arc4random_uniform(UInt32(String.emojiSkinToneModifiers.count)))] + zeroWidthJoin + leftwardBaseEmoji + String.emojiSkinToneModifiers[Int(arc4random_uniform(UInt32(String.emojiSkinToneModifiers.count)))]

            } else {
                // older OS's do not support the multi-skintone handshake
                return "🤝"
            }
        }
    }
}

class AnimatedHandshakeEmojiLabel : UILabel {
    
    private var animationTimer: Timer?
    
    @IBInspectable var animationInterval: TimeInterval = 3.5 {
        didSet {
            self.reloadAnimations()
        }
    }
    
    @IBInspectable var animationDuration: TimeInterval = 0.5
    
    var timingFunction: CAMediaTimingFunction = CAMediaTimingFunction(name: CAMediaTimingFunctionName.easeInEaseOut) {
        didSet {
            self.reloadAnimations()
        }
    }
    
    override var isHidden: Bool {
        didSet {
            if self.isHidden {
                self.stopAnimating()
            } else {
                self.animate()
            }
        }
    }
    
    
    private var isAnimating = false
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        commonInit()
    }
    
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }
    
    func commonInit() {
        self.reloadAnimations()
        
        self.text = MultiSkintoneHandshakeEmoji.randomHandShake
    }
    
    
    override func didMoveToWindow() {
        if let _ = self.window {
            self.animate()
        } else {
            self.stopAnimating()
        }
    }
    
    func reloadAnimations() {
        self.animationTimer?.invalidate()
        animationTimer = Timer.scheduledTimer(timeInterval: self.animationInterval, target: self, selector: #selector(animateThumb), userInfo: nil, repeats: true)
    }

    func animate() {
        self.isAnimating = true
        self.reloadAnimations()
    }
    
    func stopAnimating() {
        self.isAnimating = false
        self.animationTimer?.invalidate()
    }
    
    @objc func animateThumb() {
        let fadeAnimation = CATransition()
        fadeAnimation.type = .fade
        fadeAnimation.duration = self.animationDuration
        fadeAnimation.isRemovedOnCompletion = true
        self.layer.add(fadeAnimation, forKey: nil)
        
        self.text = MultiSkintoneHandshakeEmoji.randomHandShake
    }
}
