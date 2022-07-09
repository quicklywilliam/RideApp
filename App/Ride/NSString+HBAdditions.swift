//
//  NSString+HBAdditions.swift
//  Ride
//
//  Created by William Henderson on 2/12/16.
//  Copyright © 2016 Knock Softwae, Inc. All rights reserved.
//

import Foundation

extension Character {
    func isUnsupportedEmoji() -> Bool {
        let chars = Array(String(self).utf16)
        let size = chars.count
        let font = UIFont(name: "AppleColorEmoji", size: 64)!
        var glyphs = Array<CGGlyph>(repeating: 0, count: size)
        let supported = CTFontGetGlyphsForCharacters(font, chars, &glyphs, size)
        
        return !supported
    }
}

extension String {
    static let emojiSkinToneModifiers = [ "🏻", "🏼", "🏽", "🏾", "🏿"]
    
    
    // Emoji Skin Tone Support based on https://crunchybagel.com/using-emoji-skin-tone-modifiers-in-swift/

    var supportsSkinTones: Bool {
        if self.count == 0 {
            return false
        }

        // Just pick one of the available modifiers, doesn't matter which one
        let randomSkinTonedEmoji = self.deSkintonedEmoji + String.emojiSkinToneModifiers[0]

        // If it can be modified the visible length will remain 1
        return randomSkinTonedEmoji.emojiVisibleLength == 1
    }
    
    var emojiVisibleLength: Int {
           var count = 0

           enumerateSubstrings(in: startIndex..<endIndex, options: .byComposedCharacterSequences) { (_, _, _, _) in
               count = count + 1
           }

           return count
       }
    
    var deSkintonedEmoji: String {
        if self.count == 0 {
            return ""
        }

        return String(self.unicodeScalars.first!)
    }
    
    var preferredSkinTonedEmoji: String {
        if let skinTone = UserDefaults.standard.string(forKey: "preferredSkinTone") {
            return self.emojiWithSkinTone(skinTone: skinTone)
        }
            
        return self
    }
    
    func emojiWithSkinTone(skinTone: String)->String {
        if !self.supportsSkinTones {
            return self
        }
        
        if !String.emojiSkinToneModifiers.contains(skinTone) {
            return self
        }
        
        return self + skinTone
    }
    
    var containsUnsupportEmoji: Bool {
        for c in self {
            if (c.isUnsupportedEmoji()) {
                return true
            }
        }
        
        return false
    }
    
    func stringByRemovingUnsupportedEmoji() -> String {
        return String(self.filter(){ (char) -> Bool in
            return !char.isUnsupportedEmoji()
        })
    }
}
