//
//  TrophyConditionPushSelectorCell.swift
//  Ride Report
//
//  Created by William Henderson on 7/12/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Eureka

class TrophyConditionPushSelectorCell: PushSelectorCell<TrophyConditionType> {
  override func setup() {
      super.setup()
      row.title = row.value?.description
  }
  
  override func update() {
      super.update()
      row.title = row.value?.description
  }
}
