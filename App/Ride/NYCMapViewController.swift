//
//  NYCMapViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/6/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import CocoaLumberjack
import Foundation
import Mapbox

protocol MapControllerDelegate: class  {
    func clearAllMapAnnotations()
    func deselectAllFeatures()
    func deselectAllFeaturesExceptFor(selected: MapLegendFeature)
}

struct MapLegendFeature {
    var feature: MGLFeature
    var featureType: MapFeatureType
    var routeClasses: Set<RouteClassification> = Set()
    
    init(feature: MGLFeature, featureType: MapFeatureType) {
        self.feature = feature
        self.featureType = featureType
    }
}

class NYCMapViewController: MapViewController, MapControllerDelegate {
    private let styleURL = URL(string:"mapbox://styles/quicklywilliam/cjsvb6wdk73hh1fliwaftzvdl")
    private var selectedMapFeatures: Array<MapLegendFeature> = Array()
    private var bikeStationsAreIcons: Bool = true
    var legendDelegate: MapLegendDelegate?
       
    var legendContainerViewController: LegendContainerViewController! = nil
    private var currentAnnotation: (MGLAnnotation, MapFeatureType)?
    
    private let bikeLaneLineWidthExpression = NSExpression(format: "mgl_interpolate:withCurveType:parameters:stops:($zoomLevel, 'linear', nil, %@)", [10: 1.0, 22: 10.0])
    private var tapInitiated = false
    
    private let nycBikeManager = NYCBikeManager()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.mapView.styleURL = styleURL
        self.mapView.delegate = self
        
        let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleMapTap(sender:)))
        for recognizer in mapView.gestureRecognizers! where recognizer is UITapGestureRecognizer {
            singleTap.require(toFail: recognizer)
        }
        mapView.addGestureRecognizer(singleTap)
        
        let storyboard = UIStoryboard(name: "Maps", bundle: nil)
        self.legendContainerViewController = storyboard.instantiateViewController(withIdentifier: "legendContainerViewController") as? LegendContainerViewController
        self.addChild(self.legendContainerViewController)
        self.view.addSubview(self.legendContainerViewController.view)
        self.legendContainerViewController.didMove(toParent: self)
        self.legendDelegate = self.legendContainerViewController
        self.legendContainerViewController.mapDelegate = self
        
        loadBikeStations()
        
        self.mapView.isHidden = true
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        // If the user is not in NYC but has the NYC map feature flag, let's center them in NYC even if they didn't turn on the service area override
        var featureFlagEnabledButNotInNYC: Bool = false, nycServiceAreaOverride: Bool = false
        switch RideReportAPIClient.shared.area {
        case .area(let name, _, _, _) where name != "New York Metro":
            featureFlagEnabledButNotInNYC = Profile.profile().featureFlags.contains(FeatureFlagConstants.NYCMap)
        case .unknown:
            featureFlagEnabledButNotInNYC = Profile.profile().featureFlags.contains(FeatureFlagConstants.NYCMap)
        default:
            break
        }
        
        if let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String, serviceAreaOverride == "New York Metro" {
            nycServiceAreaOverride = true
        }
        if nycServiceAreaOverride || featureFlagEnabledButNotInNYC {
            let location = CLLocation(latitude: 40.7813275, longitude: -73.9676612)
            self.mapView.setCenter(location.coordinate, zoomLevel: 13, animated: false)
        }
        
        if self.mapView.style != nil {
            self.clearAllMapAnnotations()
        }
    }
    
    private func loadBikeStations() {
        nycBikeManager.getNYCBikeStations { [weak self] stations, error in
            if let error = error {
                DDLogWarn("Error loading Bike Stations: \(error.localizedDescription)")
                return
            }
            
            if let stations = stations {
                self?.addCitiBikeStationsToMapAsFeatures(stations: stations)
            }
        }
    }
    
    func addCitiBikeStationsToMapAsFeatures(stations: [NYCBikeStation]) {
        
        // Create MGLPointFeatures
        let pointFeatures: [MGLPointFeature] = stations.map { station in
            let point = MGLPointFeature()
            point.identifier = station.station_id
            point.title = station.name
            point.coordinate = CLLocationCoordinate2D(latitude: station.lat, longitude: station.lon)
            point.attributes = ["station_id": station.station_id, "name": station.name]
            return point
        }
        
        guard let style = mapView.style else {
            return
        }

        // Add The POIs
        let source = MGLShapeSource(identifier: "nyc-citibike-stations", features: pointFeatures, options: nil)
        style.addSource(source)
        
        // Set Marker Image options
        style.setImage(UIImage(named: "marker_bike_selected")!, forName: "selected_marker")
        style.setImage(UIImage(named: "marker_bike")!, forName: "unselected_marker")

        // Enable default item image for POIs
        let symbolLayer = MGLSymbolStyleLayer(identifier: "citibike-locations", source: source)
        symbolLayer.iconImageName = NSExpression(forConstantValue: "unselected_marker")
        symbolLayer.iconAllowsOverlap = NSExpression(forConstantValue: 1)
        symbolLayer.minimumZoomLevel = 13.0
        style.addLayer(symbolLayer)

        // Bike Station Layer for
        let layer = MGLCircleStyleLayer(identifier: "citibike-locations-circles", source: source)
        let color = UIColor(red: 0.0 / 255.0, green: 142.0 / 255.0, blue: 244.0 / 255.0, alpha: 1.0)
        layer.circleColor = NSExpression(forConstantValue: color)
        layer.circleRadius = NSExpression(format: "mgl_interpolate:withCurveType:parameters:stops:($zoomLevel, 'exponential', 1.75, %@)",
                                          [12: 2,
                                           22: 180])
        layer.circleOpacity = NSExpression(forConstantValue: 0.7)
        layer.maximumZoomLevel = 12.9
        style.addLayer(layer)
    }
    
    @objc func handleMapTap(sender: UITapGestureRecognizer) {
        self.tapInitiated = true
        
        // Get the CGPoint where the user tapped.
        
        let tapPoint = sender.location(in: self.mapView)
        let tapRect = CGRect(x: tapPoint.x - 15, y: tapPoint.y - 15, width: 30, height: 30)
       
        self.clearAllMapAnnotations()
        
        let citibikeFeatures = mapView.visibleFeatures(in: tapRect)
        let subwayStationFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Subway Stations"]))
        let bikeShopFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Bike Shops"]))
        let calloutFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Callouts"]))
        let accessPointFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Greenway Access Points"]))
        
        let facilityLayers = ["Bike Route - Signed", "Bike Route - Dirt Trail", "Bike Route - Potential"]
        let facilityFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(facilityLayers))
        
        let routeLayers = ["Bike Route - Class III Shared", "Bike Route - Class II Conventional", "Bike Route - Class I Protected", "Bike Route - Class I II Protected", "Bike Route - Class I II Conventional", "Bike Route - Class I III Protected", "Bike Route - Class I III Shared", "Bike Route - Class II III Conventional", "Bike Route - Class II III Shared"]
        let routeFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(routeLayers))
        
        var bikeDictionary = Dictionary<String, MGLPointFeature>()
        for bikeFeature in citibikeFeatures {
            if bikeFeature is MGLPointFeature {
                if let id = bikeFeature.attribute(forKey: "station_id") as? String {
                    if !bikeDictionary.keys.contains(id) {
                        let newFeature = MapLegendFeature(feature: bikeFeature, featureType: .bikeshareStation)
                        self.selectedMapFeatures.append(newFeature)
                        bikeDictionary[id] = bikeFeature as? MGLPointFeature
                    }
                }
            }
        }

        if bikeDictionary.count == 1 {
            // Display Stop Detail
            if let styleLayer = mapView.style?.layer(withIdentifier: "citibike-locations") as? MGLSymbolStyleLayer, let stationId = bikeDictionary.keys.first {
                let predicate = NSPredicate(format: "station_id = %@", stationId)
                styleLayer.iconImageName = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: "selected_marker"), falseExpression: NSExpression(forConstantValue: "unselected_marker"))
                self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .partiallyCollapsed, mapFeatures: self.selectedMapFeatures)
                return
            }
        }
        
        if bikeDictionary.count > 0 {
            if let styleLayer = mapView.style?.layer(withIdentifier: "citibike-locations") as? MGLSymbolStyleLayer {
                let keys = Array(bikeDictionary.keys)
                let predicate = NSPredicate(format: "station_id IN %@", keys)
                styleLayer.iconImageName = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: "selected_marker"), falseExpression: NSExpression(forConstantValue: "unselected_marker"))
            }
        } else {
            // Ensure All Markers are deselected
            if let styleLayer = mapView.style?.layer(withIdentifier: "citibike-locations") as? MGLSymbolStyleLayer {
                styleLayer.iconImageName = NSExpression(forConstantValue: "unselected_marker")
            }
        }
        
        var railIds = Array<String>()
        for railFeature in subwayStationFeatures {
            let newFeature = MapLegendFeature(feature: railFeature, featureType: .railStation)
            self.selectedMapFeatures.append(newFeature)
            
            if let id = railFeature.attribute(forKey: "objectid") as? String {
                railIds.append(id)
            }
        }
        
        if subwayStationFeatures.count > 0 {
            let selectedLayerName = NYCMapLayers.subwayLayer.rawValue + " - Selected"
            let selectedPinLayer = mapView.style?.layer(withIdentifier: selectedLayerName) as? MGLSymbolStyleLayer
            let predicate = NSPredicate(format: "objectid IN %@", railIds)
            
            selectedPinLayer?.iconOpacity = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
        }
        
        var bikeShopIds = Array<Int>()
        for bikeShopFeature in bikeShopFeatures {
            let newFeature = MapLegendFeature(feature: bikeShopFeature, featureType: .bikeShop)
            self.selectedMapFeatures.append(newFeature)
            
            if let id = bikeShopFeature.attribute(forKey: "PID") as? Int {
                bikeShopIds.append(id)
            }
        }
        
        if bikeShopFeatures.count > 0 {
            let selectedLayerName = NYCMapLayers.bikeShopLayer.rawValue + " - Selected"
            let selectedPinLayer = mapView.style?.layer(withIdentifier: selectedLayerName) as? MGLSymbolStyleLayer
            let predicate = NSPredicate(format: "PID IN %@", bikeShopIds)
            
            selectedPinLayer?.iconOpacity = NSExpression(forConditional
                : predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
        }
        
        if let calloutFeature = calloutFeatures.first {
            let newFeature = MapLegendFeature(feature: calloutFeature, featureType: .callout)
            self.selectedMapFeatures.append(newFeature)
            
            let selectedLayerName = NYCMapLayers.calloutLayer.rawValue + " - Selected"
            let selectedPinLayer = mapView.style?.layer(withIdentifier: selectedLayerName) as? MGLSymbolStyleLayer
            if let id = calloutFeature.attribute(forKey: "callout_id") as? String {
                let predicate = NSPredicate(format: "callout_id = %@", id)
    
                selectedPinLayer?.iconOpacity = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
            }
        }
        if let accessPointFeature = accessPointFeatures.first {
            // We probably just want to show one access point feature, not many if they are close together?
            let newFeature = MapLegendFeature(feature: accessPointFeature, featureType: .accessPoint)
            self.selectedMapFeatures.append(newFeature)
            
            // Make predicate with correct access point locations
            if let id = accessPointFeature.attribute(forKey: "Id") as? NSNumber {
                let accessPointPredicate = NSPredicate(format: "Id = %@", id)
                if let accessPointLayer = mapView.style?.layer(withIdentifier: "Greenway Access Points") as? MGLCircleStyleLayer {
                    accessPointLayer.circleStrokeOpacity = NSExpression(forConditional: accessPointPredicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
                }
            }
        }
        
        var newLegendFeature: MapLegendFeature?

        if let selectedFeature = routeFeatures.first {
            // Get the section of route with a matching class name on the same street so we can highlight it
            let street = selectedFeature.attribute(forKey: "street")
            if let routeClass = selectedFeature.attributes["allclasses"] as? String{
                let facilityType = selectedFeature.attribute(forKey: "ft_facilit") as? String ?? selectedFeature.attribute(forKey: "tf_facilit") as? String ?? ""
                let classArray = routeClass.split(separator: ",")
                for classification in classArray {
                    let routeTypeString = NYCConstants.SignedRouteFacilities.contains(facilityType) ? "Signed Route" : classification.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let routeType = RouteClassification(rawValue: routeTypeString)  {
                        newLegendFeature = MapLegendFeature(feature: selectedFeature, featureType: .route)
                        newLegendFeature!.routeClasses.insert(routeType)
                        self.selectedMapFeatures.append(newLegendFeature!)
                    }
                }
                if let selectedStreet = street as? String {
                    var lineLayers: Array<MGLLineStyleLayer> = Array<MGLLineStyleLayer>()
                    var predicate: NSPredicate!
                    if NYCConstants.SignedRouteFacilities.contains(facilityType) {
                        // This is a signed route, which has a class III designation, but the Signed Route layer needs to be selected/displayed when tapped
                        if let lineLayer = mapView.style?.layer(withIdentifier: "Bike Route - Signed") as? MGLLineStyleLayer {
                            lineLayers.append(lineLayer)
                        }
                        predicate = NSPredicate(format: "street == %@ AND (ft_facilit == %@ OR tf_facilit == %@)", selectedStreet, facilityType, facilityType)
                    }
                    else {
                        let layerNames = self.layerNamesForClassificationString(classification: routeClass)
                        for layerName in layerNames {
                            if let lineLayer = mapView.style?.layer(withIdentifier: layerName) as? MGLLineStyleLayer {
                                lineLayers.append(lineLayer)
                            }
                        }
                        predicate = NSPredicate(format: "street == %@ AND allclasses == %@", selectedStreet, routeClass)
                    }
                    for lineLayer in lineLayers {
                        lineLayer.lineWidth = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 8.0), falseExpression: NSExpression(forConstantValue: 4.0))
                        
                        if let casingLayer = mapView.style?.layer(withIdentifier: "Route Outline") as? MGLLineStyleLayer {
                            let offsetValue = lineLayers.count > 1 ? 5.0 : 0.0
                            casingLayer.lineGapWidth = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: (8.0 * Double(lineLayers.count) - offsetValue)), falseExpression: NSExpression(forConstantValue: 4.0))
                            casingLayer.lineOpacity = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
                        }
                    }
                }
            }
        }
        if newLegendFeature == nil, let facilityFeature = facilityFeatures.first {
            let street = facilityFeature.attribute(forKey: "street") ?? facilityFeature.attribute(forKey: "Street")
            var facilityType = facilityFeature.attribute(forKey: "ft_facilit") as? String ?? facilityFeature.attribute(forKey: "tf_facilit") as? String
            if facilityType == nil || facilityType?.count == 0 {
                facilityType = facilityFeature.attribute(forKey: "FT_Facility") as? String ?? facilityFeature.attribute(forKey: "TF_Facility") as? String
            }
            if let facility = facilityType, let routeType = RouteClassification(rawValue: facility), routeType == .potentialRoute || routeType == .potentialPath {
                newLegendFeature = MapLegendFeature(feature: facilityFeature, featureType: .route)
                newLegendFeature!.routeClasses.insert(routeType)
                self.selectedMapFeatures.append(newLegendFeature!)
                
                // Highlight the section of route
                if let selectedStreet = street as? String {
                    let predicate = NSPredicate(format: "(street == %@ or Street == %@) AND (ft_facilit == %@ or tf_facilit == %@ or FT_Facility == %@ or TF_Facility == %@)", selectedStreet, selectedStreet, facility, facility, facility, facility)
                    
                    if let casingLayer = mapView.style?.layer(withIdentifier: "Potential Route Outline") as? MGLLineStyleLayer {
                        casingLayer.lineOpacity = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
                    }
                }
            }
        }
        
        if self.selectedMapFeatures.count > 0 {
            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .partiallyCollapsed, mapFeatures: self.selectedMapFeatures)
        }
        else {
            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
        }
        self.tapInitiated = false
    }
    
    func layerNamesForClassificationString(classification: String) -> Array<String> {
        var layerNames: Array<String> = Array<String>()
        if classification == "I" {
            layerNames = ["Bike Route - Class I Protected"]
        }
        else if classification == "II" {
            layerNames = ["Bike Route - Class II Conventional"]
        }
        else if classification == "III" {
            layerNames = ["Bike Route - Class III Shared"]
        }
        else if classification == "I,II" || classification == "II,I"  {
            layerNames = ["Bike Route - Class I II Conventional", "Bike Route - Class I II Protected"]
        }
        else if classification == "II,III" || classification == "III, II"  {
            layerNames = ["Bike Route - Class II III Conventional", "Bike Route - Class II III Shared"]
        }
        else if classification == "I,III" || classification == "III,I"  {
            layerNames = ["Bike Route - Class I III Shared", "Bike Route - Class I III Protected"]
        }
        else if classification == "Signed Route" {
            layerNames = ["Bike Route - Signed"]
        }
        else if classification == "Dirt Trail" {
            layerNames = ["Bike Route - Dirt Trail"]
        }
        else if classification == "Potential Bicycle Route" || classification == "Potential Bicycle Path" {
            layerNames = ["Bike Route - Potential"]
        }
        return layerNames
    }
    
    func deselectAllRoutes() {
        if let layers = self.mapView.style?.layers {
            for layer in layers {
                if let lineLayer = layer as? MGLLineStyleLayer {
                    if lineLayer.identifier.contains("Bike Route") {
                        lineLayer.lineWidth = self.bikeLaneLineWidthExpression
                    }
                    else if lineLayer.identifier == "Route Outline" || lineLayer.identifier == "Potential Route Outline" {
                        lineLayer.lineOpacity = NSExpression(forConstantValue: 0.0)
                    }
                }
            }
        }
    }
    
    func deselectMarkerFeatures() {
        for layerName in NYCConstants.MarkerLayers {
            if let layer = mapView.style?.layer(withIdentifier: layerName.rawValue + " - Selected") as? MGLSymbolStyleLayer {
                layer.iconOpacity = NSExpression(forConstantValue: 0.0)
            }
        }
    }
    
    func deselectAccessPoints() {
        if let accessPointLayer = mapView.style?.layer(withIdentifier: "Greenway Access Points") as? MGLCircleStyleLayer {
            accessPointLayer.circleStrokeOpacity = NSExpression(forConstantValue: 0.0)
        }
    }
    
//    func addAnnotationForFeature(feature: MapLegendFeature, tapSpot: CGPoint) {
//        var annotationCoordinate = mapView.convert(tapSpot, toCoordinateFrom: self.view)
//        if let featureLatitude = feature.feature.attribute(forKey: "latitude") as? Double, let featureLongitude = feature.feature.attribute(forKey: "longitude") as? Double {
//            annotationCoordinate = CLLocationCoordinate2DMake(CLLocationDegrees(featureLatitude), CLLocationDegrees(featureLongitude))
//        }
//
//        // Add a point annotation
//        let annotation = MGLPointAnnotation()
//        annotation.coordinate = annotationCoordinate
//
//        self.currentAnnotation = (annotation, feature.featureType)
//
//        mapView.addAnnotation(annotation)
//        mapView.selectAnnotation(annotation, animated: true)
//    }
    
    //
    // MARK: - MGLMapViewDelegate methods
    //
    
    func mapView(_ mapView: MGLMapView, didFinishLoading style: MGLStyle) {
        self.mapView.fadeIn()
    }
    
    func mapView(_ mapView: MGLMapView, viewFor annotation: MGLAnnotation) -> MGLAnnotationView? {
        guard annotation is MGLPointAnnotation else {
            return nil
        }
        
        var annotationView: MGLAnnotationView? = nil
        if let currentAnnotationType = self.currentAnnotation?.1 {
            var imageName: String? = nil
            switch currentAnnotationType {
            case .bikeshareStation:
                imageName = "citibike_pin"
            case .railStation:
                imageName = "train_pin"
            case .bikeShop:
                imageName = "bike_service_pin"
            case .accessPoint, .route:
                let reuseIdentifier = "\(annotation.coordinate.latitude), \(annotation.coordinate.longitude)"
                annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseIdentifier)
                
                if annotationView == nil {
                    annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: reuseIdentifier)
                    annotationView?.bounds = CGRect.zero
                }
            case .callout:
                imageName = "bike_service_pin"
            }
            if let name = imageName {
                annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: name)
                
                if annotationView == nil {
                    annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: name)
                    let image = UIImage(named: name)!
                    let imageView = UIImageView(image: image)
                    annotationView!.frame = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
                    annotationView?.addSubview(imageView)
                    annotationView?.centerOffset = CGVector(dx: 0, dy: -image.size.height / 2.0 - 7)
                }
            }
        }
        
        return annotationView
    }
    
//    func mapView(_ mapView: MGLMapView, didDeselect annotation: MGLAnnotation) {
//        if !self.tapInitiated {
//            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
//            mapView.removeAnnotation(annotation)
//        }
//    }
    
    override func mapView(_ mapView: MGLMapView, annotationCanShowCallout annotation: MGLAnnotation) -> Bool {
        return false
    }
    
    override func mapView(_ mapView: MGLMapView, rightCalloutAccessoryViewFor annotation: MGLAnnotation) -> UIView? {
        return nil
    }
    
    func mapView(_ mapView: MGLMapView, didUpdate userLocation: MGLUserLocation?) {
    }
    
    // MARK: - MapControllerDelegate methods
    func clearAllMapAnnotations() {
        self.selectedMapFeatures.removeAll()
        self.deselectAllRoutes()
        self.deselectMarkerFeatures()
        self.deselectAccessPoints()
        if let annotation = self.currentAnnotation?.0 {
            self.mapView.deselectAnnotation(annotation, animated: true)
            self.mapView.removeAnnotation(annotation)
        }
        self.currentAnnotation = nil
    }
    
    func deselectAllFeatures() {
        selectedMapFeatures.removeAll()
        if let styleLayer = mapView.style?.layer(withIdentifier: "citibike-locations") as? MGLSymbolStyleLayer {
            styleLayer.iconImageName = NSExpression(forConstantValue: "unselected_marker")
        }
    }
    
    func deselectAllFeaturesExceptFor(selected: MapLegendFeature) {

        selectedMapFeatures.removeAll()
        selectedMapFeatures.append(selected)
        
        // Switch over icons
        if let styleLayer = mapView.style?.layer(withIdentifier: "citibike-locations") as? MGLSymbolStyleLayer, let stationId = selected.feature.attribute(forKey: "station_id") as? String {
            let predicate = NSPredicate(format: "station_id = %@", stationId)
            styleLayer.iconImageName = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: "selected_marker"), falseExpression: NSExpression(forConstantValue: "unselected_marker"))
        }
    }

}
