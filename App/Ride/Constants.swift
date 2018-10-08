//
//  Constants.swift
//  Ride Report
//
//  Created by Heather Buletti on 6/6/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation

struct UserDefaultsConstants {
    static let HasSeenRedeemWarning = "HasSeenRedeemWarning"
    static let ServiceAreaOverride = "ServiceAreaOverride"
    static let GreenLightTriggerZones = "GreenLightTriggerZones"
}

struct FeatureFlagConstants {
    static let GreenLights = "greenlight_triggers"
    static let NYCMap = "nyc_map"
    static let AdminTools = "admin_tools"
    static let UploadPredictions = "upload_predictions"
}

struct NotificationConstants {
    static let RewardRedeemed = "RewardRedeemed"
    static let ReloadMap = "RideReportAPIClientShouldReloadMap"
}
