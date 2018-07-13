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
    @IBOutlet weak var legendContainerView: PassthroughView!
    var legendContainerViewController: LegendContainerViewController! = nil
    private var currentPointAnnotation: (MGLPointAnnotation, MapFeatureType)?
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.mapView.styleURL = styleURL
        self.mapView.delegate = self
        
        let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleMapTap(sender:)))
        for recognizer in mapView.gestureRecognizers! where recognizer is UITapGestureRecognizer {
            singleTap.require(toFail: recognizer)
        }
        mapView.addGestureRecognizer(singleTap)
        
        for viewController in self.childViewControllers {
            if (viewController.isKind(of: LegendContainerViewController.self)) {
                self.legendContainerViewController = viewController as! LegendContainerViewController
                self.legendDelegate = self.legendContainerViewController
            }
        }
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
        self.unhighlightAllRoutes()
        self.currentPointAnnotation = nil
        
        // Access the features at that point within the citibike layer.
        let citibikeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        
        let routeLayers = ["Class I Green", "Class I II Green", "Class I III Green", "Class II Blue", "Class I II Blue", "Class II III Blue", "Class III Purple", "Class I III Purple", "Class II III Purple"]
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
                            let predicate = NSPredicate(format: "street == %@", selectedStreet)
                            layer.lineWidth = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 8.0), falseExpression: NSExpression(forConstantValue: 4.0))
//                            
//                            let casingLayer = MGLLineStyleLayer(identifier: "polyline-case", source: (mapView.style?.sources.first!)!)
//                            casingLayer.lineJoin = layer.lineJoin
//                            casingLayer.lineCap = layer.lineCap
//                            casingLayer.lineGapWidth = layer.lineWidth
//                            casingLayer.lineColor = NSExpression(forConstantValue: UIColor.black)
//                            // Use `NSExpression` to gradually increase the stroke width between zoom levels 14 and 18.
//                            casingLayer.lineWidth = NSExpression(forConditional: predicate, trueExpression: NSExpression(forConstantValue: 8.0), falseExpression: NSExpression(forConstantValue: 4.0))
//                            mapView.style?.addLayer(casingLayer, below:layer)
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
            layerName = "Class I Green"
        }
        else if classification == "II" {
            layerName = "Class II Blue"
        }
        else if classification == "III" {
            layerName = "Class III Purple"
        }
        return layerName
    }
    
    func unhighlightAllRoutes() {
        for lineLayer in (mapView.style?.layers)! {
            if let layer = lineLayer as? MGLLineStyleLayer {
                // Get the zoom stops back in here!
                layer.lineWidth = NSExpression(forConstantValue: 4.0)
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
        switch feature.featureType {
        case .bikeshareStation:
            if let stationName = feature.feature.attribute(forKey: "stations__s") as? String {
                annotation.title = "\(stationName) Citibike Station"
            }
        case .railStation:
            if let stationName = feature.feature.attribute(forKey: "name") as? String {
                annotation.title = "\(stationName) Station"
            }
            if let line = feature.feature.attribute(forKey: "line") as? String {
                annotation.subtitle = "Lines \(line)"
            }
        case .route:
            annotation.title = "Route"
        }
        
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
            switch currentAnnotationType {
            case .bikeshareStation,
                 .railStation:
                let imageName = currentAnnotationType == .bikeshareStation ? "citibike pin" : "mta pin"
                annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: imageName)
                
                if annotationView == nil {
                    annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: imageName)
                    let image = UIImage(named: imageName)!
                    let imageView = UIImageView(image: image)
                    annotationView!.frame = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
                    annotationView?.addSubview(imageView)
                    annotationView?.centerOffset = CGVector(dx: 0, dy: -image.size.height / 2.0 - 7)
                }
            case .route:
                let reuseIdentifier = "\(annotation.coordinate.latitude), \(annotation.coordinate.longitude)"
                annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseIdentifier)
                
                if annotationView == nil {
                    annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: reuseIdentifier)
                    annotationView?.bounds = CGRect.zero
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
    
    func mapView(_ mapView: MGLMapView, lineWidthForPolylineAnnotation annotation: MGLPolyline) -> CGFloat {
        return 5.0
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
        if let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String, serviceAreaOverride == "New York Metro" {
            let location = CLLocation(latitude: 40.761028, longitude: -73.976807)
            self.mapView.setCenter(location.coordinate, zoomLevel: 13, animated: false)
        }
    }
    
    //    func mapView(_ mapView: MGLMapView, calloutViewFor annotation: MGLAnnotation) -> MGLCalloutView? {
    //        let callout = CustomCalloutView(representedObject: annotation)
    //        callout.delegate = self
    //        return callout
    //    }
    
}
