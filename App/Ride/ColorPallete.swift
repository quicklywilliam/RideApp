//
//  ColorPallete.swift
//  Ride Report
//
//  Created by William Henderson on 5/13/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//
// http://paletton.com/palette.php?uid=72E0u0kmeu%2BcyLHhWBtrksVtxm-

import Foundation
import UIKit

class ColorPallete : NSObject {
    static let shared = ColorPallete()
    
    func hexStringToUIColor (hex:String) -> UIColor {
        var cString:String = hex.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        if (cString.hasPrefix("#")) {
            cString.remove(at: cString.startIndex)
        }

        if ((cString.count) != 6) {
            return UIColor.gray
        }

        var rgbValue:UInt32 = 0
        Scanner(string: cString).scanHexInt32(&rgbValue)

        return UIColor(
            red: CGFloat((rgbValue & 0xFF0000) >> 16) / 255.0,
            green: CGFloat((rgbValue & 0x00FF00) >> 8) / 255.0,
            blue: CGFloat(rgbValue & 0x0000FF) / 255.0,
            alpha: CGFloat(1.0)
        )
    }
    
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
            return self.hexStringToUIColor(hex: "222A35")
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
    
    var primary: UIColor {
        get {
            return self.hexStringToUIColor(hex: "0B8568")
        }
    }
    
    var primaryDark: UIColor {
        get {
            return self.hexStringToUIColor(hex: "0B8568")
        }
    }

    var goodGreen: UIColor {
        get {
            return self.hexStringToUIColor(hex: "0B8568")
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
    
    var rrDark: UIColor {
        get {
            return self.hexStringToUIColor(hex: "222A35")
        }
    }

    var rrPurple: UIColor {
        get {
            return UIColor(red: 66/255, green: 12/255, blue: 134/255, alpha: 1.0)
        }
    }

    
    var rrPrimaryLight: UIColor {
        get {
            return self.hexStringToUIColor(hex: "DDF2ED")
        }
    }
    
    var rrLightGray: UIColor {
        get {
            return UIColor(red: 240/255, green: 240/255, blue: 240/255, alpha: 1.0)
        }
    }
    
    var rrDarkGray: UIColor {
        get {
            return self.hexStringToUIColor(hex: "667380")
        }
    }

    
    var rrOldGreen: UIColor {
            get {
                return UIColor(red: 132/255, green: 187/255, blue: 53/255, alpha: 1.0)
            }
        }
    
    // New colors for app refresh for Rad Pilot
    var turquoise: UIColor {
        get {
            return self.hexStringToUIColor(hex: "57D2B5")
        }
    }
    
    var maximumYellowRed: UIColor {
        get {
            return self.hexStringToUIColor(hex: "FFC857")
        }
    }
    
    var burntSienna: UIColor {
        get {
            return self.hexStringToUIColor(hex: "E9724C")
        }
    }
    
    var cardinal: UIColor {
        get {
            return self.hexStringToUIColor(hex: "C5283D")
        }
    }
    
    var indigo: UIColor {
        get {
            return self.hexStringToUIColor(hex: "49058C")
        }
    }
    
    var deepBlue: UIColor {
        get {
            return self.hexStringToUIColor(hex: "065C8C")
        }
    }
    
    var navBarBackgroundColor : UIColor {
        get {
            return UIColor(red: 249/255, green: 249/255, blue: 249/255, alpha: 1.0)
        }
    }
    
    var warningColor : UIColor {
        get {
            return UIColor(red: 253/255, green: 243/255, blue: 207/255, alpha: 1.0)
        }
    }
    
    var errorColor : UIColor {
        get {
            return UIColor(red: 250/255, green: 228/255, blue: 206/255, alpha: 1.0)
        }
    }

}

