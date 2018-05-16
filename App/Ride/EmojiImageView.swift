//
//  EmojiImageView.swift
//  Ride Report
//
//  Created by Heather Buletti on 5/15/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Kingfisher

public class ComputedImageData {
    public var imageSize: CGSize = CGSize.zero
    public var opaque: Bool = false
    public var iconURL: URL?
    public var emoji: String?
    public var identifier: String = ""
    public var emojiFontSize: CGFloat = 50
}

public class EmojiImageView: ImageView {
    public var imageData: ComputedImageData?
    
    func setUpView() {
        self.contentMode = .center
        self.backgroundColor = UIColor.clear
        self.clipsToBounds = false
        self.alpha = 0.4
        self.translatesAutoresizingMaskIntoConstraints = false
    }
    
    public func setImage(with computedImageData: ComputedImageData,
                         options: KingfisherOptionsInfo? = nil,
                         completionHandler: CompletionHandler? = nil) {
        self.imageData = computedImageData
        options?.targetCache.retrieveImage(forKey: computedImageData.identifier, options: options) { (image, type) in
            if let image = image {
                self.image = image
                completionHandler?(image, nil, type, nil)
            }
            else {
                var renderedImage: Image? = nil
                if let iconURL = self.imageData!.iconURL {
                    ImageDownloader.default.downloadImage(with: iconURL, options: [.scaleFactor(UIScreen.main.scale)], progressBlock: nil) {
                        (image, error, url, data) in
                        if let iconImage = image {
                            renderedImage = self.renderEmojiImage(withComputedData: self.imageData!, iconImage: iconImage)
                        }
                        
                        //DispatchQueue.main.async { loadUIBlock() }
                    }
                }
                else {
                   renderedImage = self.renderEmojiImage(withComputedData: self.imageData!)
                }
                if let renderedImage = renderedImage {
                    options?.targetCache.store(renderedImage, forKey: computedImageData.identifier)
                    self.image = renderedImage
                    completionHandler?(renderedImage, nil, .none, nil)
                }
                
            }
        }
    }
    
//    private func reloadEmojiImages() {
//        guard let trophyProgress = trophyProgress else {
//            emojiSaturated = nil
//            emojiDesaturated = nil
//
//            self.reloadEmojiUI()
//            return
//        }
        
//        if let cachedEmojiSatured = ImageCache.default.retrieveImageInMemoryCache(forKey: self.emojiSaturatedCacheKey, options: [.scaleFactor(UIScreen.main.scale)]),
//            let cachedEmojiDesatured = ImageCache.default.retrieveImageInMemoryCache(forKey: self.emojiDesaturatedCacheKey, options: [.scaleFactor(UIScreen.main.scale)]) {
//            self.emojiSaturated = cachedEmojiSatured
//            self.emojiDesaturated = cachedEmojiDesatured
//            self.reloadEmojiUI()
//            return
//        }
//
//        if let cachedEmojiSatured = ImageCache.default.retrieveImageInDiskCache(forKey: self.emojiSaturatedCacheKey, options: [.scaleFactor(UIScreen.main.scale)]),
//            let cachedEmojiDesatured = ImageCache.default.retrieveImageInDiskCache(forKey: self.emojiDesaturatedCacheKey, options: [.scaleFactor(UIScreen.main.scale)]) {
//            // cache the image to memory for next time
//            ImageCache.default.store(cachedEmojiSatured, original: nil, forKey: self.emojiSaturatedCacheKey, processorIdentifier: "", cacheSerializer: DefaultCacheSerializer.default, toDisk: false, completionHandler:nil)
//            ImageCache.default.store(cachedEmojiDesatured, original: nil, forKey: self.emojiDesaturatedCacheKey, processorIdentifier: "", cacheSerializer: DefaultCacheSerializer.default, toDisk: false, completionHandler:nil)
//
//            self.emojiSaturated = cachedEmojiSatured
//            self.emojiDesaturated = cachedEmojiDesatured
//            self.reloadEmojiUI()
//            return
//        }
        
        // rendering the emoji can be slow, so perform in the background and then fade in
//        emojiView.isHidden = true
//        emojiProgressView.isHidden = true
//
//        DispatchQueue.global(qos: .background).async { [weak self] in
//            guard let strongSelf = self else {
//                return
//            }
//
//            let loadUIBlock = {
//                guard let reallyStrongSelf = self else {
//                    return
//                }
//
//                reallyStrongSelf.reloadEmojiUI()
//                reallyStrongSelf.emojiView.fadeIn()
//                reallyStrongSelf.emojiProgressView.fadeIn()
//            }
        
//            if let iconURL = trophyProgress.iconURL {
//                ImageDownloader.default.downloadImage(with: iconURL, options: [.scaleFactor(UIScreen.main.scale)], progressBlock: nil) {
//                    (image, error, url, data) in
//                    strongSelf.renderEmojiImages(withIconImage: image)
//                    DispatchQueue.main.async { loadUIBlock() }
//                }
//            } else {
//                strongSelf.renderEmojiImages()
//                DispatchQueue.main.async { loadUIBlock() }
//            }
//        }
//    }

    private func renderEmojiImage(withComputedData imageData: ComputedImageData, iconImage: Image? = nil) -> Image? {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = .center
        
        UIGraphicsBeginImageContextWithOptions(imageData.imageSize, false , 0.0)
        if let iconImage = iconImage {
            let dimension = imageData.emojiFontSize
            iconImage.draw(in: CGRect(x: (imageData.imageSize.width - dimension)/2, y: (imageData.imageSize.height - dimension)/2, width: dimension, height: dimension))
            
        }
        else if let emoji = imageData.emoji {
            let attributedEmojiString = NSAttributedString(string: emoji, attributes: [NSAttributedStringKey.font: UIFont.systemFont(ofSize: imageData.emojiFontSize), NSAttributedStringKey.foregroundColor: UIColor.black, NSAttributedStringKey.paragraphStyle: paragraphStyle])
            let boundingRect = attributedEmojiString.boundingRect(with: imageData.imageSize, options:[.usesLineFragmentOrigin, .usesFontLeading, .usesDeviceMetrics], context: nil)
            let xOffset: CGFloat = 1 // dont know why, but emoji refuse to draw centered
            attributedEmojiString.draw(with: CGRect(x: (imageData.imageSize.width - boundingRect.width)/2 + xOffset, y: (imageData.imageSize.height - boundingRect.height)/2, width: boundingRect.width, height: boundingRect.height),  options:[.usesLineFragmentOrigin, .usesFontLeading, .usesDeviceMetrics], context: nil)
        }
        let emojiImageOptional = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        guard let emojiImage = emojiImageOptional else {
            return nil
        }
        
        return emojiImage
    }

    
    
//    private func renderEmojiImages(withIconImage iconImage: UIImage? = nil) {
        
//        let imageSize = CGSize(width: self.badgeDimension, height: self.badgeDimension)
//        let paragraphStyle = NSMutableParagraphStyle()
//        paragraphStyle.alignment = .center
        
//        let attributedEmojiString = NSAttributedString(string: trophyProgress.emoji, attributes: [NSAttributedStringKey.font: UIFont.systemFont(ofSize: self.emojiFontSize), NSAttributedStringKey.foregroundColor: UIColor.black, NSAttributedStringKey.paragraphStyle: paragraphStyle])
//
//        UIGraphicsBeginImageContextWithOptions(imageSize, false , 0.0)
//        if let iconImage = iconImage {
//            let dimension = self.emojiFontSize
//            iconImage.draw(in: CGRect(x: (imageSize.width - dimension)/2, y: (imageSize.height - dimension)/2, width: dimension, height: dimension))
//
//        } else {
//            let boundingRect = attributedEmojiString.boundingRect(with: imageSize, options:[.usesLineFragmentOrigin, .usesFontLeading, .usesDeviceMetrics], context: nil)
//            let xOffset: CGFloat = 1 // dont know why, but emoji refuse to draw centered
//            attributedEmojiString.draw(with: CGRect(x: (imageSize.width - boundingRect.width)/2 + xOffset, y: (imageSize.height - boundingRect.height)/2, width: boundingRect.width, height: boundingRect.height),  options:[.usesLineFragmentOrigin, .usesFontLeading, .usesDeviceMetrics], context: nil)
//        }
//
//        let emojiImageOptional = UIGraphicsGetImageFromCurrentImageContext()
//        UIGraphicsEndImageContext()
//
//        guard let emojiImage = emojiImageOptional else {
//            return
//        }
        
/*
        let colors = emojiImage.getColors(quality: .low)
        
        guard let saturatedGradientEmoji = gradientImage(withEmojiImage: emojiImage, colors: colors) else {
            return
        }
        
        self.emojiSaturated = saturatedGradientEmoji.withRenderingMode(UIImageRenderingMode.alwaysOriginal)
        
        let context = CIContext(options: nil)
        
        guard let pixellateFilter = CIFilter(name: "CIPixellate") else {
            return
        }
        pixellateFilter.setValue(CIImage(image:emojiImage), forKey: kCIInputImageKey)
        pixellateFilter.setValue(NSNumber(value: Float(self.badgeDimension)/10), forKey: kCIInputScaleKey)
        guard let pixellateOutput = pixellateFilter.outputImage, let pixellateCGImage = context.createCGImage(pixellateOutput, from:pixellateOutput.extent) else {
            return
        }
        let pixellateImage = UIImage(cgImage: pixellateCGImage, scale: UIScreen.main.scale, orientation: UIImageOrientation.up)
        
        guard let saturatedGradientPixellatedEmoji = gradientImage(withEmojiImage: pixellateImage, colors: colors) else {
            return
        }
        
        guard let desaturateFilter = CIFilter(name: "CIPhotoEffectTonal") else {
            return
        }
        desaturateFilter.setValue(CIImage(image: saturatedGradientPixellatedEmoji), forKey: kCIInputImageKey)
        guard let desaturateOutput = desaturateFilter.outputImage, let desaturateCGImage = context.createCGImage(desaturateOutput, from:desaturateOutput.extent) else {
            return
        }
        let desaturedImage = UIImage(cgImage: desaturateCGImage, scale: UIScreen.main.scale, orientation: UIImageOrientation.up)
        
        self.emojiSaturated = saturatedGradientEmoji.withRenderingMode(UIImageRenderingMode.alwaysOriginal)
        self.emojiDesaturated = desaturedImage.withRenderingMode(UIImageRenderingMode.alwaysOriginal)
        if let emojiSaturated = self.emojiSaturated, let emojiDesaturated = self.emojiDesaturated {
            ImageCache.default.store(emojiSaturated, forKey: self.emojiSaturatedCacheKey)
            ImageCache.default.store(emojiDesaturated, forKey: self.emojiDesaturatedCacheKey)
        }
    }
    
    private func gradientImage(withEmojiImage emojiImage: UIImage, colors: UIImageColors)->UIImage? {
        var nonWhiteBorderColor = colors.background!
        
        let minimumColorValue: CGFloat = 0.84
        if let RGB = nonWhiteBorderColor.cgColor.components, RGB[0] > minimumColorValue && RGB[1] > minimumColorValue && RGB[2] > minimumColorValue {
            // don't use too light a color
            nonWhiteBorderColor = colors.detail
        }
        
        var drawsBorder = false
        // draw a border for light background colors
        
        if let RGB = colors.primary.cgColor.components, RGB[0] > minimumColorValue && RGB[1] > minimumColorValue && RGB[2] > minimumColorValue {
            drawsBorder = true
        } else if let RGB = colors.secondary.cgColor.components, RGB[0] > minimumColorValue && RGB[1] > minimumColorValue && RGB[2] > minimumColorValue {
            drawsBorder = true
        }
        
        UIGraphicsBeginImageContextWithOptions(CGSize(width: self.badgeDimension, height: self.badgeDimension), false , 0.0)
        let gradientRect = CGRect(x: 0, y: 0, width: self.badgeDimension, height: self.badgeDimension)
        let lineWidth = drawsBorder ? self.borderWidth : 0
        
        let gradientLayer = CAGradientLayer()
        gradientLayer.colors = [colors.secondary.cgColor, colors.primary.cgColor]
        gradientLayer.locations = [0.4, 1.0]
        gradientLayer.bounds = gradientRect.insetBy(dx: lineWidth/2, dy: lineWidth/2) // ensure gradient is not visible outside border
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)
        gradientLayer.cornerRadius = self.cornerRadius
        if let context = UIGraphicsGetCurrentContext() {
            gradientLayer.render(in: context)
        }
        
        let path = UIBezierPath(roundedRect: gradientRect.insetBy(dx: lineWidth/2, dy: lineWidth/2), byRoundingCorners: UIRectCorner.allCorners, cornerRadii: CGSize(width: self.cornerRadius, height: self.cornerRadius))
        path.lineWidth = lineWidth
        nonWhiteBorderColor.setStroke()
        path.stroke()
        
        let drawPointX = abs(self.badgeDimension - emojiImage.size.width)/2.0 * -1.0
        let drawPointY = abs(self.badgeDimension - emojiImage.size.height)/2.0 * -1.0
        emojiImage.draw(at: CGPoint(x: drawPointX, y: drawPointY))
        
        let gradientImageOptional = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        
        return gradientImageOptional
    }
    */
}
