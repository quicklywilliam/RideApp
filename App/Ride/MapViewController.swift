//
//  MapViewController.swift
//  Ride Report
//
//  Created by William Henderson on 9/23/14.
//  Copyright (c) 2014 Knock Softwae, Inc. All rights reserved.
//

import UIKit
import CoreLocation
import CoreData
import CocoaLumberjack
import RouteRecorder
import SwiftMessages
import Mapbox

#if DEBUG
    import CoreMotion
#endif

enum MapFeatureType {
    case bikeshareStation
    case route
    case railStation
}

struct MapFeature {
    var feature : MGLFeature
    var featureType : MapFeatureType
    
    init(feature: MGLFeature, featureType: MapFeatureType) {
        self.feature = feature
        self.featureType = featureType
    }
}

class MapViewController: UIViewController, MGLMapViewDelegate, MGLCalloutViewDelegate, UIGestureRecognizerDelegate {
    @IBOutlet weak var mapView:  MGLMapView!
    @IBInspectable var showStressMap : Bool = false
    
    private var tripsAreLoaded = false
    private var isInitialAnimation = true
    
    private let tripFeatureSourceIdentifier = "trip"
    
    private var selectedTripLineFeature : MGLShapeCollectionFeature?
    private var selectedTripLineSource : MGLShapeSource!
    private var startPoint: MGLPointAnnotation?
    private var endPoint: MGLPointAnnotation?
    
    var insets = UIEdgeInsetsMake(50, 20, 20, 20)
    
    private var hasCenteredMap : Bool = false
    
    private var needsTripLoad : Bool = false
    
    private var _selectedTrip : Trip? = nil
        
    private var dateFormatter : DateFormatter!
    
    private var showNYMap : Bool = false
    
    private var selectedMapFeature: MapFeature?
    
    override func viewDidLoad() {
        self.dateFormatter = DateFormatter()
        self.dateFormatter.locale = Locale.current
        self.dateFormatter.dateFormat = "MM/dd"
        
        self.mapView.delegate = self
        var styleURL : URL?
        switch RideReportAPIClient.shared.area {
            case .area(let name, _, _, _) where name == "New York Metro":
                showNYMap = true
                styleURL = URL(string:"mapbox://styles/heatherb/cjiwao8dd9g9r2rl08q11zgn4")
            default:
                showNYMap = false
                styleURL = showStressMap ? URL(string: "https://tiles.ride.report/styles/v8/heatmap-style.json") : URL(string: AuthenticatedAPIRequest.serverAddress + "styles/v8/trip-display-style.json")
        }
        
        showNYMap = true
        
        if !showStressMap {
            self.mapView.isHidden = true
        }
        
        self.mapView.logoView.isHidden = true
        self.mapView.attributionButton.isHidden = true
        self.mapView.isRotateEnabled = false
        self.mapView.backgroundColor = UIColor(red: 249/255, green: 255/255, blue: 247/255, alpha: 1.0)
        self.mapView.styleURL = URL(string:"mapbox://styles/heatherb/cjiwao8dd9g9r2rl08q11zgn4")
        self.mapView.tintColor = ColorPallete.shared.transitBlue
        
        if showNYMap {
            let singleTap = UITapGestureRecognizer(target: self, action: #selector(handleMapTap(sender:)))
            for recognizer in mapView.gestureRecognizers! where recognizer is UITapGestureRecognizer {
                singleTap.require(toFail: recognizer)
            }
            mapView.addGestureRecognizer(singleTap)
        }

        // set the size of the url cache for tile caching.
        let memoryCapacity = 1 * 1024 * 1024
        let diskCapacity = 40 * 1024 * 1024
        let urlCache = URLCache(memoryCapacity: memoryCapacity, diskCapacity: diskCapacity, diskPath: nil)
        URLCache.shared = urlCache
    }
    
    func mapView(_ mapView: MGLMapView, didFinishLoading style: MGLStyle) {
//        if let style = self.mapView.style, let source = style.source(withIdentifier: tripFeatureSourceIdentifier) as? MGLShapeSource {
//            self.selectedTripLineSource = source
//        }
//
//        if (needsTripLoad) {
//            needsTripLoad = false
//            self.setSelectedTrip(_selectedTrip)
//        }

    }
    
    @objc @IBAction func handleMapTap(sender: UITapGestureRecognizer) {
        // Get the CGPoint where the user tapped.
        let tapSpot = sender.location(in: mapView)
        
        // Access the features at that point within the citibike layer.
        let citibikeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Citibike Stations"]))
        let subwayStationFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        let routeFeatures = mapView.visibleFeatures(at: tapSpot, styleLayerIdentifiers: Set(["Subway Stations"]))
        
        if let selectedFeature = citibikeFeatures.first {
            self.selectedMapFeature = MapFeature(feature: selectedFeature, featureType: .bikeshareStation)
        }
        if let selectedFeature = subwayStationFeatures.first {
            self.selectedMapFeature = MapFeature(feature: selectedFeature, featureType: .railStation)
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
    
    func mapView(_ mapView: MGLMapView, viewFor annotation: MGLAnnotation) -> MGLAnnotationView? {
        guard annotation is MGLPointAnnotation else {
            return nil
        }
        
        let reuseIdentifier = "\(annotation.coordinate.latitude), \(annotation.coordinate.longitude)"
        
        var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: reuseIdentifier)
        if annotationView == nil {
            annotationView = MGLAnnotationView(reuseIdentifier: reuseIdentifier)
            annotationView?.centerOffset = CGVector(dx: 0, dy: -7)
            annotationView?.bounds = CGRect.zero
        }
            
        return annotationView
    }
    
    func mapView(_ mapView: MGLMapView, didDeselect annotation: MGLAnnotation) {
        mapView.removeAnnotation(annotation)
    }
    
//    func mapView(_ mapView: MGLMapView, calloutViewFor annotation: MGLAnnotation) -> MGLCalloutView? {
//        let callout = CustomCalloutView(representedObject: annotation)
//        callout.delegate = self
//        return callout
//    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    //
    // MARK: - Update Map UI
    //
    
    private var isRequestingDisplayData = false
    func setSelectedTrip(_ selectedTrip : Trip?) {
        _selectedTrip = selectedTrip
        
        if self.selectedTripLineSource == nil {
            needsTripLoad = true
            return
        }
        
        if let startPoint = self.startPoint {
            self.mapView.removeAnnotation(startPoint)
        }
        if let endPoint = self.endPoint {
            self.mapView.removeAnnotation(endPoint)
        }
        
        guard _selectedTrip != nil else {
            self.selectedTripLineSource = nil
            
            return
        }
        
        guard let trip = _selectedTrip else {
            self.selectedTripLineSource = nil
            
            return
        }
        
        // if we have a displayDataURLString, use that
        
        if let displayDataURLString = trip.displayDataURLString {
            if !isRequestingDisplayData {
                isRequestingDisplayData = true
                RideReportAPIClient.shared.getTripDisplayData(displayDataURL: displayDataURLString) { (data) in
                    self.isRequestingDisplayData = false
                    guard let data = data else {
                        let view = MessageView.viewFromNib(layout: .cardView)
                        view.configureTheme(.warning)
                        view.configureDropShadow()
                        view.button?.isHidden = true
                        
                        let iconText = ["😓", "😥", "😳", "🙄", "😭"].sm_random()!
                        
                        view.configureContent(title: "Could not load map", body: "Ride Report can't download the map for this trip. Please try again later.", iconText: iconText)

                        view.titleLabel?.numberOfLines = 1
                        view.titleLabel?.adjustsFontSizeToFitWidth = true
                        view.titleLabel?.minimumScaleFactor = 0.6
                        
                        var config = SwiftMessages.Config()
                        config.presentationStyle = .top
                        config.duration = .seconds(seconds: 3)
                        SwiftMessages.show(config: config, view: view)
                        
                        return
                    }
                    
                    if let shape = try? MGLShape(data: data, encoding: String.Encoding.utf8.rawValue) {
                        if let shape = shape as? MGLShapeCollectionFeature {
                            // apply the rating locally to make UI more responsive to rating changes
                            for subshape in shape.shapes {
                                subshape.attributes["rating"] = trip.rating.choice.numberValue
                                subshape.attributes["activityType"] = trip.activityType.numberValue
                            }
                         
                            self.selectedTripLineSource.shape = shape

                            if (self.isInitialAnimation) {
                                self.mapView.fadeIn()
                            }
                            self.mapView.showAnnotations(shape.shapes, edgePadding: self.insets, animated: !self.isInitialAnimation)
                            self.isInitialAnimation = false
                        }
                    } else {
                        DDLogWarn("Error parsing display data JSON!")
                    }
                }
            }

            return
        }
        
        // otherwise, use the local route locations if given
        
        
        guard let route = trip.route else {
            self.selectedTripLineSource = nil
            
            return
        }
        
        let locs = route.isClosed ? route.fetchOrGenerateSummaryLocations() : route.fetchLocations()
        
        if let startLoc = locs.first,
            let endLoc = locs.last {
                self.startPoint = MGLPointAnnotation()
                self.startPoint!.coordinate = startLoc.coordinate()
                mapView.addAnnotation(self.startPoint!)
            
            if (!trip.isInProgress) {
                self.endPoint = MGLPointAnnotation()
                self.endPoint!.coordinate = endLoc.coordinate()
                mapView.addAnnotation(self.endPoint!)
            }
        }

        var coordinates : [CLLocationCoordinate2D] = []
        var count : UInt = 0
        for location in locs {
            let coord = location.coordinate()
            
            coordinates.append(coord)
            count += 1
        }
        
        guard coordinates.count > 0 else {
            return
        }
        
        let backingLine = MGLPolylineFeature(coordinates: &coordinates, count: count)
        backingLine.attributes = ["activityType": trip.activityType.numberValue, "rating": trip.rating.choice.numberValue, "role": "backing"]
        
        let line = MGLPolylineFeature(coordinates: &coordinates, count: count)
        line.attributes = ["activityType": trip.activityType.numberValue, "rating": trip.rating.choice.numberValue, "role": "track", "isImputed": false]
        
        self.selectedTripLineFeature = MGLShapeCollectionFeature(shapes: [backingLine, line])
        
        self.selectedTripLineSource.shape = self.selectedTripLineFeature
        
        DispatchQueue.main.async(execute: { [weak self] in
            guard let strongSelf = self else {
                return
            }
            if (strongSelf.isInitialAnimation) {
                strongSelf.mapView.fadeIn()
            }
            strongSelf.mapView.setVisibleCoordinates(coordinates, count: count, edgePadding: strongSelf.insets, animated: !strongSelf.isInitialAnimation)
            strongSelf.isInitialAnimation = false
        })
    }
    
    //
    // MARK: - Map Kit
    //
    
    func mapView(_ mapView: MGLMapView, imageFor annotation: MGLAnnotation) -> MGLAnnotationImage? {
        var annotationImage: MGLAnnotationImage? = nil
        if let startPoint = self.startPoint, let pointAnnotation = annotation as? MGLPointAnnotation, pointAnnotation == startPoint {
            annotationImage = mapView.dequeueReusableAnnotationImage(withIdentifier: "startMarker")
            if (annotationImage == nil) {
                let image = UIImage(named: "pinGreen")
                annotationImage = MGLAnnotationImage(image: image!, reuseIdentifier: "startMarker")
            }
        } else if let endPoint = self.endPoint, let pointAnnotation = annotation as? MGLPointAnnotation, pointAnnotation == endPoint {
            annotationImage = mapView.dequeueReusableAnnotationImage(withIdentifier: "endMarker")
            if (annotationImage == nil) {
                let image = UIImage(named: "pinRed")
                annotationImage = MGLAnnotationImage(image: image!, reuseIdentifier: "endMarker")
            }
        }
        
        return annotationImage
    }
    
    func mapView(_ mapView: MGLMapView, didUpdate userLocation: MGLUserLocation?) {
        if (!self.hasCenteredMap && userLocation != nil) {
            if _selectedTrip == nil {
                let location = CLLocation(latitude: 40.7461202, longitude: -73.9640277)
                self.mapView.setCenter(location.coordinate, zoomLevel: 12, animated: false)
            }
        
            self.hasCenteredMap = true
        }
    }
    
    func mapView(_ mapView: MGLMapView, annotationCanShowCallout annotation: MGLAnnotation) -> Bool {
        
        return true
    }
    
    func mapView(_ mapView: MGLMapView, rightCalloutAccessoryViewFor annotation: MGLAnnotation) -> UIView? {
        var accessoryView = UIView()
        if let featureType = self.selectedMapFeature?.featureType, featureType == .route {
            accessoryView = UIButton(type: UIButtonType.detailDisclosure)
        }
        
        return accessoryView
    }
    
    
}
