//
//  PopupView.swift
//  Ride Report
//
//  Created by William Henderson on 1/15/15.
//  Copyright (c) 2015 Knock Softwae, Inc. All rights reserved.
//

import Foundation

@IBDesignable class PopupView : UIButton {
    
    @IBInspectable var strokeWidth: CGFloat = 2
    @IBInspectable var arrowHeight: CGFloat = 10
    @IBInspectable var arrowBaseWidth: CGFloat = 10
    @IBInspectable var cornerRadius: CGFloat = 10
    @IBInspectable var arrowInset: CGFloat = 10
    @IBInspectable var fontSize: CGFloat = 14
    @IBInspectable var strokeColor: UIColor = UIColor.darkGray
    @IBInspectable var fontColor: UIColor = UIColor.darkGray
    @IBInspectable var fillColor: UIColor = UIColor.white
    var arrowOriginPercentageWidth: CGFloat?
    @IBInspectable var text: String = "Popupview Text" {
        didSet {
            self.reloadView()
        }
    }
    
    private var textLabel : UILabel! = nil
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        commonInit()
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }
    
    func commonInit() {
        self.translatesAutoresizingMaskIntoConstraints = false
        
        self.textLabel = UILabel(frame: CGRect.zero)
        self.textLabel.numberOfLines = 0
        self.textLabel.preferredMaxLayoutWidth = UIScreen.main.bounds.width - 20
        self.textLabel.lineBreakMode = NSLineBreakMode.byWordWrapping
        self.textLabel.textAlignment = .center
        self.textLabel.adjustsFontSizeToFitWidth = true
        self.textLabel.minimumScaleFactor = 0.4
        self.textLabel.translatesAutoresizingMaskIntoConstraints = false
        self.reloadView()
        self.addSubview(self.textLabel)
        
        self.addConstraint(NSLayoutConstraint(item: self, attribute: .leading, relatedBy: .equal, toItem: self.textLabel, attribute: .leadingMargin, multiplier: 1.0, constant: -18))
        self.addConstraint(NSLayoutConstraint(item: self, attribute: .trailing, relatedBy: .equal, toItem: self.textLabel, attribute: .trailingMargin, multiplier: 1.0, constant: 18))
        self.addConstraint(NSLayoutConstraint(item: self, attribute: .top, relatedBy: .equal, toItem: self.textLabel, attribute: .topMargin, multiplier: 1.0, constant: -18))
        self.addConstraint(NSLayoutConstraint(item: self, attribute: .bottom, relatedBy: .equal, toItem: self.textLabel, attribute: .bottomMargin, multiplier: 1.0, constant: 28))
    }
    
    private func reloadView() {
        let yOffset = self.arrowHeight
        self.textLabel.frame = CGRect(x: 7, y: yOffset, width: self.frame.size.width, height: self.frame.size.height - yOffset)
        
        self.textLabel.textColor = fontColor
        self.textLabel.text = self.text
        self.textLabel.font = UIFont.systemFont(ofSize: self.fontSize)
 
        self.setNeedsDisplay()
    }
    
    override func didMoveToSuperview() {
        DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + Double(Int64(0.1 * Double(NSEC_PER_SEC))) / Double(NSEC_PER_SEC)) { [weak self] in
            guard let strongSelf = self else {
                return
            }
            
            strongSelf.reloadView()
        }
    }
    
    override func draw(_ rect: CGRect) {
        let smallerPath = CGRect(x: rect.origin.x + strokeWidth, y: strokeWidth, width: rect.size.width - 2*strokeWidth, height: rect.size.height - arrowHeight - 2*strokeWidth)
        
        let path = UIBezierPath(roundedRect: smallerPath, cornerRadius: cornerRadius)
        
        fillColor.setFill()
        strokeColor.setStroke()
        
        path.lineWidth = strokeWidth
        path.stroke()
        
        var origin = smallerPath.size.width
        if let originPercentage = self.arrowOriginPercentageWidth {
            origin = origin * originPercentage + arrowBaseWidth
        }
        
        if arrowHeight > 0 && arrowBaseWidth > 0 {
            let arrowPoint = CGPoint(x: origin - arrowInset - arrowBaseWidth, y: smallerPath.size.height + strokeWidth)
            let arrowPath = UIBezierPath()
            
            let halfArrowWidth = arrowBaseWidth / 2.0
            let tipPt = CGPoint(x: arrowPoint.x + halfArrowWidth, y: arrowPoint.y + arrowHeight)
            let endPt = CGPoint(x: arrowPoint.x + arrowBaseWidth, y: arrowPoint.y)
            
            // Note: we always build the arrow path in a clockwise direction.
            // Arrow points towards top. We're starting from the left.
            
            arrowPath.move(to: arrowPoint)
            arrowPath.addLine(to: tipPt)
            arrowPath.addLine(to: endPt)
            arrowPath.lineCapStyle = CGLineCap.butt
            
            arrowPath.lineWidth = strokeWidth
            arrowPath.stroke()
            arrowPath.fill(with: CGBlendMode.clear, alpha:1.0)
            arrowPath.fill()
        }
        
        path.fill(with: CGBlendMode.clear, alpha:1.0)
        path.fill()
    }

}
