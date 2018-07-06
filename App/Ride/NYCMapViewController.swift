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
    func displayLegendAtCollapseLevel(collapseLevel: LegendCollapseLevel, mapFeature: MapFeature?, animated: Bool)
}

enum MapFeatureType {
    case bikeshareStation
    case route
    case railStation
}

enum BikeLaneType: String {
    case protected = "Protected Bicycle Lane with Access Point"
    case conventional = "Conventional Bicycle Lane"
    case shared = "Shared Lane"
}

struct MapFeature {
    var feature : MGLFeature
    var featureType : MapFeatureType
    
    init(feature: MGLFeature, featureType: MapFeatureType) {
        self.feature = feature
        self.featureType = featureType
    }
}

class NYCMapViewController: MapViewController {
    
    private let styleURL = URL(string:"mapbox://styles/quicklywilliam/cjj8pon5k0ttw2rl33jm3hjqs")
    private var selectedMapFeature: MapFeature?
    var legendDelegate: MapLegendDelegate?
    @IBOutlet weak var legendContainerView: PassthroughView!
    weak var legendViewController: LegendViewController! = nil
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        self.mapView.styleURL = styleURL
        self.mapView.delegate = self
        self.legendDelegate = self.legendViewController
        
        let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleMapTap(sender:)))
        for recognizer in mapView.gestureRecognizers! where recognizer is UITapGestureRecognizer {
            singleTap.require(toFail: recognizer)
        }
        mapView.addGestureRecognizer(singleTap)
        
    }
    
    @objc func handleMapTap(sender: UITapGestureRecognizer) {
        // Get the CGPoint where the user tapped.
        let tapSpot = sender.location(in: mapView)
        
        // Access the features at that point within the citibike layer.
        let citibikeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        
        let routeLayers = ["Class I Green", "Class I II Green", "Class I III Green", "Class II Blue", "Class I II Blue", "Class II III Blue", "Class III Purple", "Class I III Purple", "Class II III Purple"]
        let routeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(routeLayers))
        
        if let selectedFeature = citibikeFeatures.first {
            self.selectedMapFeature = MapFeature(feature: selectedFeature, featureType: .bikeshareStation)
        }
        if let selectedFeature = subwayStationFeatures.first {
            self.selectedMapFeature = MapFeature(feature: selectedFeature, featureType: .railStation)
        }
        if let selectedFeature = routeFeatures.first {
            self.selectedMapFeature = MapFeature(feature: selectedFeature, featureType: .route)
            self.delegate?.displayLegendAtCollapseLevel(collapseLevel: .partiallyCollapsed, mapFeature: self.selectedMapFeature,  animated: true)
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
        
        //annotation.subtitle = "The biggest park in New York City!"
        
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
        
        let reuseIdentifier = "\(annotation.coordinate.latitude), \(annotation.coordinate.longitude)"
        
        var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseIdentifier)
        if annotationView == nil {
            annotationView = MGLAnnotationView(reuseIdentifier: reuseIdentifier)
            annotationView?.centerOffset = CGVector(dx: 0, dy: -7)
            
            switch self.selectedMapFeature?.featureType {
            case .route?:
                return nil
            default:
                annotationView?.bounds = CGRect.zero
            }
        }
        
        return annotationView
    }
    
    func mapView(_ mapView: MGLMapView, didDeselect annotation: MGLAnnotation) {
        self.delegate?.displayLegendAtCollapseLevel(collapseLevel: .fullyCollapsed, mapFeature: nil, animated: true)
        mapView.removeAnnotation(annotation)
    }
    
    override func mapView(_ mapView: MGLMapView, annotationCanShowCallout annotation: MGLAnnotation) -> Bool {
        switch self.selectedMapFeature?.featureType {
        case .route?:
            return false
        default:
            return true
        }
    }
    
    override func mapView(_ mapView: MGLMapView, rightCalloutAccessoryViewFor annotation: MGLAnnotation) -> UIView? {
        return nil
    }
    
    override func mapView(_ mapView: MGLMapView, didUpdate userLocation: MGLUserLocation?) {
        if let serviceAreaOverride = UserDefaults.standard.value(forKey: UserDefaultsConstants.ServiceAreaOverride) as? String, serviceAreaOverride == "New York Metro" {
            let location = CLLocation(latitude: 40.7461202, longitude: -73.9640277)
            self.mapView.setCenter(location.coordinate, zoomLevel: 14, animated: false)
        }
    }
    
    //    func mapView(_ mapView: MGLMapView, calloutViewFor annotation: MGLAnnotation) -> MGLCalloutView? {
    //        let callout = CustomCalloutView(representedObject: annotation)
    //        callout.delegate = self
    //        return callout
    //    }
    
}
