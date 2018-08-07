//
//  NYCMapViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/6/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Mapbox

protocol MapControllerDelegate {
    func clearAllMapAnnotations()
}

enum MapFeatureType {
    case bikeshareStation
    case route
    case railStation
    case bikeShop
    case accessPoint
}

enum RouteClassification: String {
    case protected = "I"
    case conventional = "II"
    case shared = "III"
    case signed = "Signed Route"
    case dirtTrail = "Dirt Trail"
    case futurePath = "Future"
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
    
    //let test: UIViewController = UIViewController()
    
    var legendContainerViewController: LegendContainerViewController! = nil
    private var currentAnnotation: (MGLAnnotation, MapFeatureType)?
    
    private let bikeLaneLineWidthExpression = NSExpression(format: "mgl_interpolate:withCurveType:parameters:stops:($zoomLevel, 'linear', nil, %@)", [10: 1.0, 22: 10.0])
    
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
        self.legendContainerViewController.view.frame = self.view.frame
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
    }
    
    @objc func handleMapTap(sender: UITapGestureRecognizer) {
        // Get the CGPoint where the user tapped.
        let tapSpot = sender.location(in: mapView)
        
        self.clearAllMapAnnotations()
        
        // Access the features at that point within the citibike layer.
        let citibikeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        let bikeShopFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Bike Shops"]))
        
        let facilityLayers = ["Bike Route - Signed", "Bike Route - Dirt Trail", "Bike Route - Future"]
        let facilityFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(facilityLayers))
        let accessPointsLayers = ["Greenway Access Points"]
        let accessPointFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(accessPointsLayers))
        
        let routeLayers = ["Bike Route - Class III Shared", "Bike Route - Class II Conventional", "Bike Route - Class I Protected", "Bike Route - Class I II Protected", "Bike Route - Class I II Conventional", "Bike Route - Class I III Protected", "Bike Route - Class I III Shared", "Bike Route - Class II III Conventional", "Bike Route - Class II III Shared"]
        let routeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(routeLayers))
        
        for bikeFeature in citibikeFeatures {
            let newFeature = MapLegendFeature(feature: bikeFeature, featureType: .bikeshareStation)
            self.selectedMapFeatures.append(newFeature)
            self.addAnnotationForFeature(feature: newFeature, tapSpot: tapSpot)
        }
        for railFeature in subwayStationFeatures {
            let newFeature = MapLegendFeature(feature: railFeature, featureType: .railStation)
            self.selectedMapFeatures.append(newFeature)
            self.addAnnotationForFeature(feature: newFeature, tapSpot: tapSpot)
        }
        for bikeShopFeature in bikeShopFeatures {
            let newFeature = MapLegendFeature(feature: bikeShopFeature, featureType: .bikeShop)
            self.selectedMapFeatures.append(newFeature)
            self.addAnnotationForFeature(feature: newFeature, tapSpot: tapSpot)
        }
        
        if let accessPointFeature = accessPointFeatures.first {
            // We probably just want to show one access point feature, not many if they are close together?
            let newFeature = MapLegendFeature(feature: accessPointFeature, featureType: .accessPoint)
            self.selectedMapFeatures.append(newFeature)
            self.addAnnotationForFeature(feature: newFeature, tapSpot: tapSpot)
            
            // Make predicate with correct access point locations
            if let id = accessPointFeature.attribute(forKey: "Id") as? NSNumber {
                let accessPointPredicate = NSPredicate(format: "Id = %@", id)
                if let accessPointLayer = mapView.style?.layer(withIdentifier: "Greenway Access Points") as? MGLCircleStyleLayer {
                    accessPointLayer.circleStrokeOpacity = NSExpression(forConditional: accessPointPredicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
                }
            }
        }
        
        var newLegendFeature: MapLegendFeature?
        if let facilityFeature = facilityFeatures.first {
            let street = facilityFeature.attribute(forKey: "street")
            let facilityType = facilityFeature.attribute(forKey: "ft_facilit") as? String ?? facilityFeature.attribute(forKey: "tf_facilit") as? String
            if let facility = facilityType, let routeType = RouteClassification(rawValue: facility) {
                newLegendFeature = MapLegendFeature(feature: facilityFeature, featureType: .route)
                newLegendFeature!.routeClasses.insert(routeType)
                self.selectedMapFeatures.append(newLegendFeature!)
                
                // Highlight the section of route for this trip
                let layerName = self.layerNameForClassificationString(classification: String(facility))
                let lineLayer = mapView.style?.layer(withIdentifier: layerName) as? MGLLineStyleLayer
                
                if let selectedStreet = street as? String, let layer = lineLayer {
                    let predicate = NSPredicate(format: "street == %@ AND (ft_facilit == %@ or tf_facilit == %@)", selectedStreet, facility, facility)
                    layer.lineWidth = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 8.0), falseExpression: NSExpression(forConstantValue: 4.0))
                    
                    if let casingLayer = mapView.style?.layer(withIdentifier: "Route Outline") as? MGLLineStyleLayer {
                        casingLayer.lineGapWidth = layer.lineWidth
                        casingLayer.lineOpacity = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
                    }
                }
            }
        }
        if newLegendFeature == nil, let selectedFeature = routeFeatures.first {
            // Get the section of route with a matching class name on the same street so we can highlight it
            let street = selectedFeature.attribute(forKey: "street")
            if let routeClass = selectedFeature.attributes["allclasses"] as? String{
                let classArray = routeClass.split(separator: ",")
                for classification in classArray {
                    if let routeType = RouteClassification(rawValue: classification.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        newLegendFeature = MapLegendFeature(feature: selectedFeature, featureType: .route)
                        newLegendFeature!.routeClasses.insert(routeType)
                        self.selectedMapFeatures.append(newLegendFeature!)
                        
                        // Highlight the section of route for this trip
                        let layerName = self.layerNameForClassificationString(classification: String(classification))
                        let lineLayer = mapView.style?.layer(withIdentifier: layerName) as? MGLLineStyleLayer
                        
                        if let selectedStreet = street as? String, let layer = lineLayer {
                            let predicate = NSPredicate(format: "street == %@ AND allclasses == %@", selectedStreet, routeClass)
                            layer.lineWidth = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 8.0), falseExpression: NSExpression(forConstantValue: 4.0))
                            
                            if let casingLayer = mapView.style?.layer(withIdentifier: "Route Outline") as? MGLLineStyleLayer {
                                casingLayer.lineGapWidth = layer.lineWidth
                                casingLayer.lineOpacity = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 1.0), falseExpression: NSExpression(forConstantValue: 0.0))
                            }
                        }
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
    }
    
    func layerNameForClassificationString(classification: String) -> String {
        var layerName = ""
        if classification == "I" {
            layerName = "Bike Route - Class I Protected"
        }
        else if classification == "II" {
            layerName = "Bike Route - Class II Conventional"
        }
        else if classification == "III" {
            layerName = "Bike Route - Class III Shared"
        }
        else if classification == "Signed Route" {
            layerName = "Bike Route - Signed"
        }
        else if classification == "Dirt Trail" {
            layerName = "Bike Route - Dirt Trail"
        }
        else if classification == "Future" {
            layerName = "Bike Route - Future"
        }
        return layerName
    }
    
    func deselectAllRoutes() {
        for layer in (self.mapView.style?.layers)! {
            if let lineLayer = layer as? MGLLineStyleLayer {
                if lineLayer.identifier.contains("Bike Route") {
                    lineLayer.lineWidth = self.bikeLaneLineWidthExpression
                }
                else if lineLayer.identifier == "Route Outline" {
                    lineLayer.lineOpacity = NSExpression(forConstantValue: 0.0)
                }
            }
        }
    }
    func deselectAccessPoints() {
        if let accessPointLayer = mapView.style?.layer(withIdentifier: "Greenway Access Points") as? MGLCircleStyleLayer {
            accessPointLayer.circleStrokeOpacity = NSExpression(forConstantValue: 0.0)
        }
    }
    
    func addAnnotationForFeature(feature: MapLegendFeature, tapSpot: CGPoint) {
        var annotationCoordinate = mapView.convert(tapSpot, toCoordinateFrom: self.view)
        if let featureLatitude = feature.feature.attribute(forKey: "latitude") as? Double, let featureLongitude = feature.feature.attribute(forKey: "longitude") as? Double {
            annotationCoordinate = CLLocationCoordinate2DMake(CLLocationDegrees(featureLatitude), CLLocationDegrees(featureLongitude))
        }
        
        // Add a point annotation
        let annotation = MGLPointAnnotation()
        annotation.coordinate = annotationCoordinate
        
        self.currentAnnotation = (annotation, feature.featureType)
        
        mapView.addAnnotation(annotation)
        mapView.selectAnnotation(annotation, animated: true)
    }
    
    //
    // MARK: MGLMapViewDelegate methods
    //
    
    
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
                imageName = "mta_pin"
            case .bikeShop:
                imageName = "bike_service_pin"
            case .accessPoint, .route:
                let reuseIdentifier = "\(annotation.coordinate.latitude), \(annotation.coordinate.longitude)"
                annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseIdentifier)
                
                if annotationView == nil {
                    annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: reuseIdentifier)
                    annotationView?.bounds = CGRect.zero
                }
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
    
    func mapView(_ mapView: MGLMapView, didDeselect annotation: MGLAnnotation) {
        self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil)
        mapView.removeAnnotation(annotation)
    }
    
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
        self.deselectAccessPoints()
        if let annotation = self.currentAnnotation?.0 {
            self.mapView.deselectAnnotation(annotation, animated: true)
        }
        self.currentAnnotation = nil
    }
}
