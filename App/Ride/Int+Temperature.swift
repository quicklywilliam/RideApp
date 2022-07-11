//
//  Int+Temperature.swift
//  Ride
//
//  Created by William Henderson on 7/11/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation

extension Int {
    var celsius: Int {
        get {
            return Int(Double(self - 32) * 0.5556)
        }
    }
}
