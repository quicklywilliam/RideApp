//
//  TrophyConditionBuilderViewController.swift
//  Ride Report
//
//  Created by William Henderson on 7/12/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Eureka
import CoreLocation

public final class TrophyConditionRow: OptionsRow<PushSelectorCell<TrophyCondition>>, PresenterRowType, RowType {
    public typealias PresentedControllerType = TrophyConditionBuilderViewController
    
    
    public var presentationMode: PresentationMode<PresentedControllerType>?

    public var onPresentCallback: ((FormViewController, TrophyConditionBuilderViewController) -> Void)?
    
    public required init(tag: String?) {
        super.init(tag: tag)
        presentationMode = .show(controllerProvider: ControllerProvider.callback { return TrophyConditionBuilderViewController(){ _ in } }, onDismiss: { vc in _ = vc.navigationController?.popViewController(animated: true) })

        displayValueFor = {
            guard let condition = $0 else { return "" }
            return  condition.description
        }
    }
    
    public override func customDidSelect() {
        super.customDidSelect()
        guard let presentationMode = presentationMode else { return }
        if let controller = presentationMode.makeController() {
            controller.row = self
            controller.title = selectorTitle ?? controller.title
            onPresentCallback?(cell.formViewController()!, controller)
            presentationMode.present(controller, row: self, presentingController: self.cell.formViewController()!)
        } else {
            presentationMode.present(nil, row: self, presentingController: self.cell.formViewController()!)
        }
    }
    
    public override func prepare(for segue: UIStoryboardSegue) {
        super.prepare(for: segue)
        guard let rowVC = segue.destination as? PresentedControllerType else { return }
        rowVC.title = selectorTitle ?? rowVC.title
        rowVC.onDismissCallback = presentationMode?.onDismissCallback ?? rowVC.onDismissCallback
        onPresentCallback?(cell.formViewController()!, rowVC)
        rowVC.row = self
    }
}

public class TrophyConditionBuilderViewController: FormViewController, TypedRowControllerType {
    public typealias RowValue = TrophyCondition
    
    public var row: RowOf<TrophyCondition>!
    
    public var onDismissCallback: ((UIViewController) -> Void)?
        
    convenience public init(_ callback: ((UIViewController) -> ())?){
        self.init(nibName: nil, bundle: nil)
        onDismissCallback = callback
    }
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        
        form +++ Section("Condition")
        <<< PushRow<TrophyConditionType>(){ row in
                row.title = "Type"
                row.value = self.row.value?.conditionType
                row.tag = "ConditionRowTag"
                row.selectorTitle = "Choose a Type"
                row.displayValueFor =  { $0.map { $0.description} }
            row.options = [.temperature, .windSpeed, .cloudiness, .rainVolume, .snowVolume, .origin, .destination, .startDate, .endDate]
        }.onChange({ selectedRow in
            let val = selectedRow.value ?? .temperature
            self.row.value?.conditionType = val
       
            guard let minRow = self.form.rowBy(tag: "MinValTag") as? IntRow,
                    let maxRow = self.form.rowBy(tag: "MaxValTag") as? IntRow,
                    let radiusRow = self.form.rowBy(tag: "RadiusTag") as? IntRow,
                    let locRow = self.form.rowBy(tag: "LocTag") as? TrophyConditionLocationRow,
                    let fromDateRow = self.form.rowBy(tag: "FromDateTag") as? DateTimeInlineRow,
                    let toDateRow = self.form.rowBy(tag: "ToDateTag") as? DateTimeInlineRow else {
                  return
              }
              
              if val == .origin || val == .destination {
                  // if its a loc, nil out the other values
                  minRow.value = nil
                  maxRow.value = nil
                  self.row.value?.range.minValue = nil
                  self.row.value?.range?.maxValue = nil
                  
                  fromDateRow.value = nil
                  toDateRow.value = nil
                  self.row.value?.range.fromDate = nil
                  self.row.value?.range.toDate = nil
              } else if val == .startDate || val == .endDate {
                  minRow.value = nil
                  maxRow.value = nil
                  self.row.value?.range.minValue = nil
                  self.row.value?.range?.maxValue = nil
                  
                  radiusRow.value = nil
                  locRow.value = nil
                  fromDateRow.value = nil
                  toDateRow.value = nil
                  self.row.value?.range.radius = nil
                  self.row.value?.range?.location = nil
              } else {
                  radiusRow.value = nil
                  locRow.value = nil
                  self.row.value?.range.radius = nil
                  self.row.value?.range?.location = nil
                  
                  fromDateRow.value = nil
                  toDateRow.value = nil
                  self.row.value?.range.fromDate = nil
                  self.row.value?.range.toDate = nil
              }
        })
        
        <<< IntRow() { row in
            row.title = "Min Value"
            row.tag = "MinValTag"
            row.value = self.row.value?.range.minValue
            row.hidden = Condition.function(["ConditionRowTag"], { form in
                guard let conditionRow = (form.rowBy(tag: "ConditionRowTag") as? PushRow<TrophyConditionType>), let conditionType = conditionRow.value else {
                    return true
                }
                
                return (conditionType == .destination || conditionType == .origin || conditionType == .startDate || conditionType == .endDate)
            })
        }.onChange({ selectedRow in
            self.row.value?.range.minValue = selectedRow.value
        })
        
        <<< IntRow() { row in
            row.title = "Max Value"
            row.tag = "MaxValTag"
            row.value = self.row.value?.range.maxValue
            row.hidden = Condition.function(["ConditionRowTag"], { form in
                guard let conditionRow = (form.rowBy(tag: "ConditionRowTag") as? PushRow<TrophyConditionType>), let conditionType = conditionRow.value else {
                    return true
                }
                
                return (conditionType == .destination || conditionType == .origin || conditionType == .startDate || conditionType == .endDate)
            })
        }.onChange({ selectedRow in
            self.row.value?.range.maxValue = selectedRow.value
        })
        
        <<< IntRow() { row in
            row.title = "Radius"
            row.tag = "RadiusTag"
            if let val = self.row.value?.range.radius {
                row.value = Int(val)
            }
            row.hidden = Condition.function(["ConditionRowTag"], { form in
                guard let conditionRow = (form.rowBy(tag: "ConditionRowTag") as? PushRow<TrophyConditionType>), let conditionType = conditionRow.value else {
                    return true
                }
                
                return conditionType != .destination && conditionType != .origin
            })
        }.onChange({ selectedRow in
            if let val = selectedRow.value {
                self.row.value?.range.radius = Double(val)
                if let locRow = self.form.rowBy(tag: "LocTag") as? TrophyConditionLocationRow {
                    locRow.radius = Double(val)
                }
            } else {
                self.row.value?.range.radius = nil
                if let locRow = self.form.rowBy(tag: "LocTag") as? TrophyConditionLocationRow {
                    locRow.radius = 0
                }
            }
        })
        
        <<< TrophyConditionLocationRow() { row in
            row.title = "Location"
            row.tag = "LocTag"
            row.radius = self.row.value?.range.radius ?? 0
            if let loc = self.row.value?.range.location {
                row.value = CLLocation(latitude: loc.latitude, longitude: loc.longitude)
            } else {
                row.value = CLLocation(latitude: 45.5152, longitude: -122.6784)
            }
            row.hidden = Condition.function(["ConditionRowTag"], { form in
                guard let conditionRow = (form.rowBy(tag: "ConditionRowTag") as? PushRow<TrophyConditionType>), let conditionType = conditionRow.value else {
                    return true
                }
                
                return (conditionType != .destination && conditionType != .origin)
            })
        }.onChange({ selectedRow in
            self.row.value?.range.location = selectedRow.value?.coordinate
        })
        
        <<< DateTimeInlineRow() { row in
            row.title = "From Date"
            row.tag = "FromDateTag"
            if let fromDate = self.row.value?.range.fromDate {
                row.value = fromDate
            }
            row.hidden = Condition.function(["ConditionRowTag"], { form in
                guard let conditionRow = (form.rowBy(tag: "ConditionRowTag") as? PushRow<TrophyConditionType>), let conditionType = conditionRow.value else {
                    return true
                }
                
                return conditionType != .startDate && conditionType != .endDate
            })
        }.onChange({ selectedRow in
            if let val = selectedRow.value {
                self.row.value?.range?.fromDate = val
            } else {
                self.row.value?.range.fromDate = nil
            }
        })
        
        <<< DateTimeInlineRow() { row in
            row.title = "To Date"
            row.tag = "ToDateTag"
            if let toDate = self.row.value?.range.toDate {
                row.value = toDate
            }
            row.hidden = Condition.function(["ConditionRowTag"], { form in
                guard let conditionRow = (form.rowBy(tag: "ConditionRowTag") as? PushRow<TrophyConditionType>), let conditionType = conditionRow.value else {
                    return true
                }
                
                return conditionType != .startDate && conditionType != .endDate
            })
        }.onChange({ selectedRow in
            if let val = selectedRow.value {
                self.row.value?.range?.toDate = val
            } else {
                self.row.value?.range.toDate = nil
            }
        })
    }
}
