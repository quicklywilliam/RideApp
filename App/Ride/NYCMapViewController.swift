//
//  NYCMapViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/6/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Mapbox

protocol MapControllerDelegate: class  {
    func clearAllMapAnnotations()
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
    private let styleURL = URL(string:"mapbox://styles/quicklywilliam/cjj8pon5k0ttw2rl33jm3hjqs")
    private var selectedMapFeatures: Array<MapLegendFeature> = Array()
    var legendDelegate: MapLegendDelegate?
    let tapCoordinateSpan: MGLCoordinateSpan = MGLCoordinateSpan(latitudeDelta: 0.0005, longitudeDelta: 0.0005)
    
    //let test: UIViewController = UIViewController()
    
    var legendContainerViewController: LegendContainerViewController! = nil
    private var currentAnnotation: (MGLAnnotation, MapFeatureType)?
    
    private let bikeLaneLineWidthExpression = NSExpression(format: "mgl_interpolate:withCurveType:parameters:stops:($zoomLevel, 'linear', nil, %@)", [10: 1.0, 22: 10.0])
    private var tapInitiated = false
    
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
        self.legendContainerViewController = storyboard.instantiateViewController(withIdentifier: "legendContainerViewController") as! LegendContainerViewController
        self.addChildViewController(self.legendContainerViewController)
        self.view.addSubview(self.legendContainerViewController.view)
        self.legendContainerViewController.didMove(toParentViewController: self)
        self.legendDelegate = self.legendContainerViewController
        self.legendContainerViewController.mapDelegate = self
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String, serviceAreaOverride == "New York Metro" {
            let location = CLLocation(latitude: 40.7813275, longitude: -73.9676612)
            self.mapView.setCenter(location.coordinate, zoomLevel: 13, animated: false)
        }
        
        if self.mapView.style != nil {
            self.clearAllMapAnnotations()
        }
    }
    
    @objc func handleMapTap(sender: UITapGestureRecognizer) {
        self.tapInitiated = true
        
        // Get the CGPoint where the user tapped.
        let tapSpot = sender.location(in: mapView)
        let tapCoordinate: CLLocationCoordinate2D = self.mapView.convert(tapSpot, toCoordinateFrom: self.mapView)
        let swCoordinate = CLLocationCoordinate2D(latitude: tapCoordinate.latitude - self.tapCoordinateSpan.latitudeDelta, longitude: tapCoordinate.longitude - self.tapCoordinateSpan.longitudeDelta)
        let neCoordinate = CLLocationCoordinate2D(latitude: tapCoordinate.latitude + self.tapCoordinateSpan.latitudeDelta, longitude: tapCoordinate.longitude + self.tapCoordinateSpan.longitudeDelta)
        let coordinateBounds = MGLCoordinateBounds(sw: swCoordinate, ne: neCoordinate)
        
        let tapRect = self.mapView.convert(coordinateBounds, toRectTo: self.mapView)
       
        self.clearAllMapAnnotations()
        
        let citibikeFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Subway Stations"]))
        let bikeShopFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Bike Shops"]))
        let calloutFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Callouts"]))
        let accessPointFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(["Greenway Access Points"]))
        
        let facilityLayers = ["Bike Route - Signed", "Bike Route - Dirt Trail", "Bike Route - Potential"]
        let facilityFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(facilityLayers))
        
        let routeLayers = ["Bike Route - Class III Shared", "Bike Route - Class II Conventional", "Bike Route - Class I Protected", "Bike Route - Class I II Protected", "Bike Route - Class I II Conventional", "Bike Route - Class I III Protected", "Bike Route - Class I III Shared", "Bike Route - Class II III Conventional", "Bike Route - Class II III Shared"]
        let routeFeatures = mapView.visibleFeatures(in: tapRect, styleLayerIdentifiers: Set(routeLayers))
        
        var bikeIDs = Array<String>()
        for bikeFeature in citibikeFeatures {
            let newFeature = MapLegendFeature(feature: bikeFeature, featureType: .bikeshareStation)
            self.selectedMapFeatures.append(newFeature)
            if let id = bikeFeature.attribute(forKey: "station_id") as? String {
                bikeIDs.append(id)
            }
        }
        if citibikeFeatures.count > 0 {
            let selectedPinLayer = mapView.style?.layer(withIdentifier: NYCMapLayers.citibikeLayer.rawValue) as? MGLSymbolStyleLayer
            let predicate = NSPredicate(format: "station_id IN %@", bikeIDs)
            
            let deselectedImage = mapView.zoomLevel >= NYCConstants.MarkerZoomLevelCutoff ? NSExpression(forConstantValue: NYCMarkerImageNames.citibikeMarker.rawValue) : NSExpression(forConstantValue: NYCMarkerImageNames.citibikeDot.rawValue)
            selectedPinLayer?.iconImageName = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: NYCMarkerImageNames.citibikeMarkerSelected.rawValue), falseExpression: deselectedImage)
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
            let selectedPinLayer = mapView.style?.layer(withIdentifier: NYCMapLayers.subwayLayer.rawValue) as? MGLSymbolStyleLayer
            let predicate = NSPredicate(format: "objectid IN %@", railIds)
            
            let deselectedImage = mapView.zoomLevel >= NYCConstants.MarkerZoomLevelCutoff ? NSExpression(forConstantValue: NYCMarkerImageNames.subwayMarker.rawValue) : NSExpression(forConstantValue: NYCMarkerImageNames.subwayDot.rawValue)
            selectedPinLayer?.iconImageName = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: NYCMarkerImageNames.subwayMarkerSelected.rawValue), falseExpression: deselectedImage)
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
            let selectedPinLayer = mapView.style?.layer(withIdentifier: NYCMapLayers.bikeShopLayer.rawValue) as? MGLSymbolStyleLayer
            let predicate = NSPredicate(format: "PID IN %@", bikeShopIds)
            
            let deselectedImage = mapView.zoomLevel >= NYCConstants.MarkerZoomLevelCutoff ? NSExpression(forConstantValue: NYCMarkerImageNames.bikeShopMarker.rawValue) : NSExpression(forConstantValue: NYCMarkerImageNames.bikeShopDot.rawValue)
            selectedPinLayer?.iconImageName = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: NYCMarkerImageNames.bikeShopMarkerSelcted.rawValue), falseExpression: deselectedImage)
        }
        
        if let calloutFeature = calloutFeatures.first {
            // Add the callout as a selected feature, but do not change its appearance on the map
            let newFeature = MapLegendFeature(feature: calloutFeature, featureType: .callout)
            self.selectedMapFeatures.append(newFeature)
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
        else if classification == "II,III" || classification == "II,III"  {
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
            if let layer = mapView.style?.layer(withIdentifier: layerName.rawValue) as? MGLSymbolStyleLayer {
                switch layerName {
                case NYCMapLayers.bikeShopLayer:
                    layer.iconImageName = mapView.zoomLevel >= NYCConstants.MarkerZoomLevelCutoff ? NSExpression(forConstantValue: NYCMarkerImageNames.bikeShopMarker.rawValue) : NSExpression(forConstantValue: NYCMarkerImageNames.bikeShopDot.rawValue)
                case NYCMapLayers.subwayLayer:
                    layer.iconImageName = mapView.zoomLevel >= NYCConstants.MarkerZoomLevelCutoff ? NSExpression(forConstantValue: NYCMarkerImageNames.subwayMarker.rawValue) : NSExpression(forConstantValue: NYCMarkerImageNames.subwayDot.rawValue)
                case NYCMapLayers.citibikeLayer:
                    layer.iconImageName = mapView.zoomLevel >= NYCConstants.MarkerZoomLevelCutoff ? NSExpression(forConstantValue: NYCMarkerImageNames.citibikeMarker.rawValue) : NSExpression(forConstantValue: NYCMarkerImageNames.citibikeDot.rawValue)
                default:
                    break
                }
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
    // MARK: MGLMapViewDelegate methods
    //
    
    func mapView(_ mapView: MGLMapView, regionDidChangeWith reason: MGLCameraChangeReason, animated: Bool) {
        self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
        self.deselectMarkerFeatures()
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
    
    // MapControllerDelegate methods
    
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
}
