//
//  TrophyDefinitionBuilderViewController.swift
//  Ride Report
//
//  Created by William Henderson on 7/12/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import Eureka
import Presentr

class TrophyDefinitionBuilderViewController: FormViewController {
    public var trophyDefinition: TrophyDefinition!
    public var indexOfDefinition = 0
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let saveButton = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(saveButtonPressed(_:)))
        navigationItem.rightBarButtonItem = saveButton
        
        let deleteButton = UIBarButtonItem(barButtonSystemItem: .trash, target: self, action: #selector(deleteButtonPressed(_:)))
        navigationItem.leftBarButtonItem = deleteButton
        
        form +++ Section("Appearance")
            <<< TextRow(){ row in
                row.title = "Emoji"
                row.value = trophyDefinition.emoji
                row.placeholder = "❓"
            }.onChange({ row in
                self.trophyDefinition.emoji = row.value ?? "❓"
            })
            <<< TextAreaRow(){ row in
                row.title = "Message"
                row.value = trophyDefinition.formatString
                row.placeholder = "Shown when awarded in trip and in notifications"
            }.onChange({ row in
                self.trophyDefinition.formatString = row.value ?? ""
            })
        +++ Section("Encouragement")
            <<< TextRow(){ row in
                row.title = "Description"
                row.value = trophyDefinition.encouragementName
                row.placeholder = "Shown in encouragement title"
            }.onChange({ row in
                self.trophyDefinition.encouragementName = row.value
            })
            <<< TextAreaRow(){ row in
                row.title = "Title"
                row.value = trophyDefinition.encouragementInstructions
                row.placeholder = "Give instructions, which can be vague or taunting"
            }.onChange({ row in
                self.trophyDefinition.encouragementInstructions = row.value
            })
        +++ MultivaluedSection(multivaluedOptions: [.Insert, .Delete],
                           header: "Conditions") {
                            $0.tag = "conditionsListTag"
                            $0.multivaluedRowToInsertAt = { index in
                                return TrophyConditionRow {
                                    $0.value = TrophyCondition()
                                }
                            }

        }

        if var conditionSection = (form.sectionBy(tag: "conditionsListTag") as? MultivaluedSection) {
            for condition in self.trophyDefinition.conditions {
                let row = TrophyConditionRow() { row in
                    row.value = condition
                }
                conditionSection.insert(row, at: 0)
            }
        }
    }
    
    @objc func saveButtonPressed(_ sender: UIBarButtonItem) {
        if let conditionSection = (form.sectionBy(tag: "conditionsListTag") as? MultivaluedSection),
           let conditions = conditionSection.values() as? [TrophyCondition] {
            self.trophyDefinition.conditions = conditions
        }
        
        TrophyBuilderCategory.trophyCategory.trophyDefinitions[indexOfDefinition] = self.trophyDefinition
                
        self.navigationController?.popViewController(animated: true)
    }
    
    @objc func deleteButtonPressed(_ sender: UIBarButtonItem) {
        let alertController = UIAlertController(title: "Delete this Trophy?", message: nil, preferredStyle: UIAlertController.Style.alert)
        alertController.addAction(UIAlertAction(title: "Wait, don't Delete it!", style: UIAlertAction.Style.default) { (_) in
            
        })
        alertController.addAction(UIAlertAction(title: "Delete", style: UIAlertAction.Style.destructive) { (_) in            
            if let index = TrophyBuilderCategory.trophyCategory.trophyDefinitions.firstIndex(of: self.trophyDefinition) {
                TrophyBuilderCategory.trophyCategory.trophyDefinitions.remove(at: index)
            }
            
            self.navigationController?.popViewController(animated: true)
        })
        self.present(alertController, animated: true, completion: nil)
    }
}
