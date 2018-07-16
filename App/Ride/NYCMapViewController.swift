//
//  NYCMapViewController.swift
//  Ride Report
//
//  Created by Heather Buletti on 7/6/18.
//  Copyright © 2018 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Mapbox

protocol MapLegendDelegate {
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeatures: Array<MapLegendFeature>?, animated: Bool)
}

enum MapFeatureType {
    case bikeshareStation
    case route
    case railStation
    case bikeShop
}

enum RouteClassification: String {
    case protected = "I"
    case conventional = "II"
    case shared = "III"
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

class NYCMapViewController: MapViewController {
    private let styleURL = URL(string:"mapbox://styles/quicklywilliam/cjj8pon5k0ttw2rl33jm3hjqs")
    private var selectedMapFeatures: Array<MapLegendFeature> = Array()
    private var routeOverlays: [MGLPolyline] = []
    var legendDelegate: MapLegendDelegate?
    
    //let test: UIViewController = UIViewController()
    
    var legendContainerViewController: LegendContainerViewController! = nil
    private var currentPointAnnotation: (MGLPointAnnotation, MapFeatureType)?
    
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
        self.legendContainerViewController.didMove(toParentViewController: self)
        self.legendDelegate = self.legendContainerViewController
//        
//        self.addChildViewController(test)
//        self.view.addSubview(test.view)
//        test.didMove(toParentViewController: self)
//        test.view.backgroundColor = .purple
//        test.view.frame = CGRect(x: 0, y: self.view.frame.size.height, width: self.view.frame.size.width, height: self.view.frame.size.height)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        if let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String, serviceAreaOverride == "New York Metro" {
            let location = CLLocation(latitude: 40.7461202, longitude: -73.9640277)
            self.mapView.setCenter(location.coordinate, zoomLevel: 14, animated: false)
        }
    }
    
    @objc func handleMapTap(sender: UITapGestureRecognizer) {
        // Get the CGPoint where the user tapped.
        let tapSpot = sender.location(in: mapView)
        self.selectedMapFeatures.removeAll()
        self.deselectAllRoutes()
        self.currentPointAnnotation = nil
        
        // Access the features at that point within the citibike layer.
        let citibikeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        let bikeShopFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Bike Shops"]))
        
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
        
        if let selectedFeature = routeFeatures.first {
            // Get the section of route with a matching class name on the same street so we can highlight it
            let street = selectedFeature.attribute(forKey: "street")
            if let routeClass = selectedFeature.attributes["allclasses"] as? String{
                let classArray = routeClass.split(separator: ",")
                for classification in classArray {
                    if let routeType = RouteClassification.init(rawValue: classification.trimmingCharacters(in: .whitespacesAndNewlines)) {
                        var newLegendFeature = MapLegendFeature(feature: selectedFeature, featureType: .route)
                        newLegendFeature.routeClasses.insert(routeType)
                        self.selectedMapFeatures.append(newLegendFeature)
                        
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
            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .partiallyCollapsed, mapFeatures: self.selectedMapFeatures,  animated: true)
        }
        else {
            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil,  animated: true)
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
    
    func addAnnotationForFeature(feature: MapLegendFeature, tapSpot: CGPoint) {
        var annotationCoordinate = mapView.convert(tapSpot, toCoordinateFrom: self.view)
        if let featureLatitude = feature.feature.attribute(forKey: "latitude") as? Double, let featureLongitude = feature.feature.attribute(forKey: "longitude") as? Double {
            annotationCoordinate = CLLocationCoordinate2DMake(CLLocationDegrees(featureLatitude), CLLocationDegrees(featureLongitude))
        }
        
        // Add a point annotation
        let annotation = MGLPointAnnotation()
        annotation.coordinate = annotationCoordinate
//        switch feature.featureType {
//        case .bikeshareStation:
//            if let stationName = feature.feature.attribute(forKey: "stations__s") as? String {
//                annotation.title = "\(stationName) Citibike Station"
//            }
//        case .railStation:
//            if let stationName = feature.feature.attribute(forKey: "name") as? String {
//                annotation.title = "\(stationName) Station"
//            }
//            if let line = feature.feature.attribute(forKey: "line") as? String {
//                annotation.subtitle = "Lines \(line)"
//            }
//        case .bikeShop:
//            if let shopName = feature.feature.attribute(forKey: "Business_N") as? String {
//                annotation.title = shopName
//            }
//            if let streetNumber = feature.feature.attribute(forKey: "Building_N") as? String, let streetName = feature.feature.attribute(forKey: "St_Name") as? String {
//                annotation.subtitle = "\(streetNumber) \(streetName)"
//            }
//        case .route:
//            annotation.title = "Route"
//        }
        
        self.currentPointAnnotation = (annotation, feature.featureType)
        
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
        if let currentAnnotationType = self.currentPointAnnotation?.1 {
            var imageName: String? = nil
            switch currentAnnotationType {
            case .bikeshareStation:
                imageName = "citibike_pin"
            case .railStation:
                imageName = "mta_pin"
            case .bikeShop:
                imageName = "bike_service_pin"
            case .route:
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
        self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil, animated: true)
        mapView.removeAnnotation(annotation)
    }
    
    func mapView(_ mapView: MGLMapView, strokeColorForShapeAnnotation annotation: MGLShape) -> UIColor {
        guard annotation is MGLPolyline else {
            return .clear
        }
        return .green
    }
    
    override func mapView(_ mapView: MGLMapView, annotationCanShowCallout annotation: MGLAnnotation) -> Bool {
        return false
//        switch self.selectedMapFeature?.featureType {
//        case .route?:
//            return false
//        default:
//            return true
//        }
    }
    
    override func mapView(_ mapView: MGLMapView, rightCalloutAccessoryViewFor annotation: MGLAnnotation) -> UIView? {
        return nil
    }
    
    func mapView(_ mapView: MGLMapView, didUpdate userLocation: MGLUserLocation?) {
    }
    
    //    func mapView(_ mapView: MGLMapView, calloutViewFor annotation: MGLAnnotation) -> MGLCalloutView? {
    //        let callout = CustomCalloutView(representedObject: annotation)
    //        callout.delegate = self
    //        return callout
    //    }
    
}
