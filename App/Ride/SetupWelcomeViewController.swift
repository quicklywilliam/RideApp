//
//  SetupTermsViewController.swift
//  Ride Report
//
//  Created by William Henderson on 1/19/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SpriteKit

class SetupWelcomeViewController: SetupChildViewController, UITextViewDelegate, SKPhysicsContactDelegate, SKSceneDelegate {
    
    @IBOutlet weak var helperTextLabel : UILabel!
    @IBOutlet weak var nextButton : UIButton!
    //@IBOutlet weak var spriteKitView: SKView!
    private var scene: SKScene!
    private var imageDictionary : [String: UIImage] = [:] // storing this works around a crash on iOS 8.4 devices
    
    var nodesToMoveBack : [SKSpriteNode] = []
    
    let topSpace : CGFloat = 100
    let bottomSpace : CGFloat = 100
    let imageSize = CGSize(width: 80.0, height: 80.0)
    
    override func viewDidLoad() {
        
        self.nextButton.backgroundColor = ColorPallete.shared.primary
        self.nextButton.layer.cornerRadius = 10.0
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if let _scene = self.scene {
            _scene.isPaused = false
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        if let _scene = self.scene {
            _scene.isPaused = true
            _scene.removeAllActions()
            _scene.removeAllChildren()
            _scene.removeFromParent()
            self.scene = nil
            nodesToMoveBack = []
        }
    }
    
    func didBegin(_ contact: SKPhysicsContact) {
        // infinite waterfall - move the sprite back to the top as soon as it hits the floor
        if let node = contact.bodyB.node as? SKSpriteNode {
            nodesToMoveBack.append(node)
        }
    }
    
    func update(_ currentTime: TimeInterval, for scene: SKScene) {
        for node in nodesToMoveBack {
            node.physicsBody!.angularVelocity = 0
            node.position = CGPoint(x: 20.0 + CGFloat(arc4random_uniform(UInt32(self.view.frame.size.width - imageSize.width))), y: self.view.frame.size.height + self.topSpace - imageSize.height)
        }
        nodesToMoveBack = []
    }
}
