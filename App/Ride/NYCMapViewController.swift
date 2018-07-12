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
    private var selectedMapFeature: MapLegendFeature?
    private var routeOverlays: [MGLPolyline] = []
    var legendDelegate: MapLegendDelegate?
    @IBOutlet weak var legendContainerView: PassthroughView!
    var legendContainerViewController: LegendContainerViewController! = nil
    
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
        self.selectedMapFeature = nil
        
        // Access the features at that point within the citibike layer.
        let citibikeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        
        let routeLayers = ["Class I Green", "Class I II Green", "Class I III Green", "Class II Blue", "Class I II Blue", "Class II III Blue", "Class III Purple", "Class I III Purple", "Class II III Purple"]
        let routeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(routeLayers))
        
        var selectedFeatures: Array<MapLegendFeature> = Array()
        
        for bikeFeature in citibikeFeatures {
            selectedFeatures.append(MapLegendFeature(feature: bikeFeature, featureType: .bikeshareStation))
        }
        for railFeature in subwayStationFeatures {
            selectedFeatures.append(MapLegendFeature(feature: railFeature, featureType: .railStation))
        }
        for routeFeature in routeFeatures {
            selectedFeatures.append(MapLegendFeature(feature: routeFeature, featureType: .route))
        }
        
        
//        if let selectedFeature = routeFeatures.first {
//            self.selectedMapFeature = MapFeature(feature: selectedFeature, featureType: .route)
//            // Iterate the route features and store the classes
            for feature in routeFeatures {
                var newFeature = MapLegendFeature(feature: feature, featureType: .route)
                if let routeClass = feature.attributes["allclasses"] as? String{
                    let classArray = routeClass.split(separator: ",")
                    for classification in classArray {
                        if let routeType = RouteClassification.init(rawValue: classification.trimmingCharacters(in: .whitespacesAndNewlines)) {
                            newFeature.routeClasses.insert(routeType)
                        }
                    }
                }
                selectedFeatures.append(newFeature)
            }
//            if let polylineFeature = selectedFeature as? MGLPolylineFeature {
//                let polylineAnnotation = MGLPolyline(coordinates: polylineFeature.coordinates, count: polylineFeature.pointCount)
//                self.routeOverlays.append(polylineAnnotation)
//                mapView.addOverlays(self.routeOverlays)
//            }
//        }
        if selectedFeatures.count > 0 {
            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .partiallyCollapsed, mapFeatures: selectedFeatures,  animated: true)
        }
        else {
            self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil,  animated: true)
        }
        
        var annotationCoordinate = mapView.convert(tapSpot, toCoordinateFrom: self.view)
        if let featureLatitude = self.selectedMapFeature?.feature.attribute(forKey: "latitude") as? Double, let featureLongitude = self.selectedMapFeature?.feature.attribute(forKey: "longitude") as? Double {
            annotationCoordinate = CLLocationCoordinate2DMake(CLLocationDegrees(featureLatitude), CLLocationDegrees(featureLongitude))
        }
        
        // Add a point annotation
        let annotation = MGLPointAnnotation()
        annotation.coordinate = annotationCoordinate
        switch self.selectedMapFeature?.featureType {
        case .bikeshareStation?:
            if let stationName = self.selectedMapFeature?.feature.attribute(forKey: "stations__s") as? String {
                annotation.title = "\(stationName) Citibike Station"
            }
        case .railStation?:
            if let stationName = self.selectedMapFeature?.feature.attribute(forKey: "name") as? String {
                annotation.title = "\(stationName) Station"
            }
            if let line = self.selectedMapFeature?.feature.attribute(forKey: "line") as? String {
                annotation.subtitle = "Lines \(line)"
            }
        case .route?:
            annotation.title = "Route"

        case .none:
            print("NONE")
        }
        
        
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
        switch self.selectedMapFeature?.featureType {
        case .bikeshareStation?,
             .railStation?:
            let imageName = self.selectedMapFeature?.featureType == .bikeshareStation ? "citibike pin" : "mta pin"
            annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: imageName)
            
            if annotationView == nil {
                annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: imageName)
                let image = UIImage(named: imageName)!
                let imageView = UIImageView(image: image)
                annotationView!.frame = CGRect(x: 0, y: 0, width: image.size.width, height: image.size.height)
                annotationView?.addSubview(imageView)
                annotationView?.centerOffset = CGVector(dx: 0, dy: -image.size.height / 2.0 - 7)
            }
        case .route?,
             .none:
            let reuseIdentifier = "\(annotation.coordinate.latitude), \(annotation.coordinate.longitude)"
            annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseIdentifier)
            
            if annotationView == nil {
                annotationView = MGLAnnotationView(annotation: annotation, reuseIdentifier: reuseIdentifier)
                annotationView?.bounds = CGRect.zero
            }
        }
        return annotationView
    }
    
    func mapView(_ mapView: MGLMapView, didDeselect annotation: MGLAnnotation) {
        self.legendDelegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeatures: nil, animated: true)
        mapView.removeAnnotation(annotation)
        mapView.removeOverlays(self.routeOverlays)
        self.routeOverlays.removeAll()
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
