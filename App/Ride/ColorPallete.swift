//
//  ColorPallete.swift
//  Ride Report
//
//  Created by William Henderson on 5/13/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//
// http://paletton.com/palette.php?uid=72E0u0kmeu%2BcyLHhWBtrksVtxm-

import Foundation

class ColorPallete : NSObject {
    static let shared = ColorPallete()
    
    func random() -> UIColor {
        let hue : CGFloat = CGFloat(arc4random() % 256) / 256
        let saturation : CGFloat = CGFloat(arc4random() % 128) / 256 + 0.5
        let brightness : CGFloat = CGFloat(arc4random() % 128) / 256 + 0.5
        
        return UIColor(hue: hue, saturation: saturation, brightness: brightness, alpha: 1)
    }
    
    var autoBrown: UIColor {
        get {
            return UIColor(red: 254/255, green: 191/255, blue: 51/255, alpha: 1.0)
        }
    }
    
    var almostWhite: UIColor {
        get {
            return UIColor(red: 244/255, green: 255/255, blue: 236/255, alpha: 1.0)
        }
    }
    
    var transitBlue: UIColor {
        get {
            return UIColor(red: 39/255, green: 87/255, blue: 195/255, alpha: 1.0)
        }
    }
    
    var darkGrey: UIColor {
        get {
            return UIColor(red: 67/255, green: 67/255, blue: 67/255, alpha: 1.0)
        }
    }
    
    var primaryLight: UIColor {
        get {
            return UIColor(red: 123/255, green: 216/255, blue: 66/255, alpha: 1.0)
        }
    }
    
    var orange: UIColor {
        get {
            return UIColor(red: 247/255, green: 133/255, blue: 75/255, alpha: 1.0)
        }
    }
    
    var pink: UIColor {
        get {
            return UIColor(red: 227/255, green: 69/255, blue: 106/255, alpha: 1.0)
        }
    }
    
    var turquoise: UIColor {
        get {
            return UIColor(red: 50/255, green: 164/255, blue: 127/255, alpha: 1.0)
        }
    }
    
    var primary: UIColor {
        get {
            return UIColor(red: 71/255, green: 179/255, blue: 12/255, alpha: 1.0)
        }
    }
    
    var primaryDark: UIColor {
        get {
            return UIColor(red: 60/255, green: 154/255, blue: 17/255, alpha: 1.0)
        }
    }

    var goodGreen: UIColor {
        get {
            return UIColor(red: 132/255, green: 187/255, blue: 53/255, alpha: 1.0)
        }
    }
    
    var badRed: UIColor {
        get {
            return UIColor(red: 178/255, green: 51/255, blue: 108/255, alpha: 1.0)
        }
    }
    
    var unknownGrey: UIColor {
        get {
            return UIColor(red: 215/255, green: 223/255, blue: 202/255, alpha: 1.0)
        }
    }
    
    var notificationDestructiveActionRed: UIColor {
        get {
            return UIColor(red: 255.0/255.0, green: 59.0/255.0, blue: 48.0/255.0, alpha: 1.0)
        }
    }
    
    var notificationActionBlue: UIColor {
        get {
            return UIColor(red: 0.0/255.0, green: 122.0/255.0, blue: 255.0/255.0, alpha: 1.0)
        }
    }
    
    var notificationActionGrey: UIColor {
        get {
            return UIColor(red: 138.0/255.0, green: 140.0/255.0, blue: 148.0/255.0, alpha: 1.0)
        }
    }
    
    var brightBlue: UIColor {
        get {
            return UIColor(red: 0.0/255.0, green: 190.0/255.0, blue: 255.0/255.0, alpha: 1.0)
        }
    }
}

class NYCColorPalette: NSObject {
    static let shared = NYCColorPalette()
    
    var protectedBikeLane: UIColor {
        get {
             return UIColor(red: 17.0/255.0, green: 132/255.0, blue: 64.0/255.0, alpha: 1.0)
        }
    }
    
    var conventionalBikeLane: UIColor {
        get {
            return UIColor(red: 21.0/255.0, green: 170.0/255.0, blue: 235.0/255.0, alpha: 1.0)
        }
    }
    
    var sharedLane: UIColor {
        get {
            return UIColor(red: 162.0/255.0, green: 69.0/255.0, blue: 151.0/255.0, alpha: 1.0)
        }
    }
    
    var signedRoute: UIColor {
        get {
            return UIColor(red: 199.0/255.0, green: 117/255.0, blue: 101.0/255.0, alpha: 1.0)
        }
    }
    
    var accessPoint: UIColor {
        get {
            return UIColor(red: 139.0/255.0, green: 191/255.0, blue: 70.0/255.0, alpha: 1.0)
        }
    }
    
    var dirtTrail: UIColor {
        get {
            return UIColor(red: 121.0/255.0, green: 92.0/255.0, blue: 53.0/255.0, alpha: 1.0)
        }
    }
    
    var potentialPath: UIColor {
        get {
            return UIColor(red: 174.0/255.0, green: 196.0/255.0, blue: 194.0/255.0, alpha: 1.0)
        }
    }
    var potentialRoute: UIColor {
        get {
            return UIColor(red: 194.0/255.0, green: 215.0/255.0, blue: 183.0/255.0, alpha: 1.0)
        }
    }
    
    var walkBike: UIColor {
        get {
            return UIColor(red: 148.0/255.0, green: 200.0/255.0, blue: 67.0/255.0, alpha: 1.0)
        }
    }
    
    var citiBikeLightBlue: UIColor {
        get {
            return UIColor(red: 1.0/255.0, green: 152.0/255.0, blue: 228.0/255.0, alpha: 1.0)
        }
    }
    
    var dotGreen: UIColor {
        get {
            return UIColor(red: 20.0/255.0, green: 151.0/255.0, blue: 61.0/255.0, alpha: 1.0)
        }
    }
    
    
}
