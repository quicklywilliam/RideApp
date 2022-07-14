//
//  TrophyCategoryBuilderViewController.swift
//  Ride Report
//
//  Created by William Henderson on 7/12/22.
//  Copyright © 2022 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON
import Presentr
import UIKit

struct TrophyBuilderCategory {    
    static var _trophyCategory: TrophyCategory!
    
    static var trophyCategory: TrophyCategory! {
        get {
            if let trophyCategory = _trophyCategory {
                return trophyCategory
            }
            
            let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("draftTrophies.json")
            guard let jsonData = try? Data(contentsOf: url), let json = try? JSON(data: jsonData), let trophyCategory = TrophyCategory(json) else {
                var category = TrophyCategory()
                category.name = "My Trophy Collection"
                return category
            }
            
            _trophyCategory = trophyCategory
            
            return _trophyCategory
        }
        set {
            _trophyCategory = newValue
        }
    }
}

class TrophyCategoryBuilderViewController: UICollectionViewController {
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.title = TrophyBuilderCategory.trophyCategory.name
        self.navigationController?.isNavigationBarHidden = false
        
        let saveButton = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(saveButtonPressed(_:)))
        let renameButton = UIBarButtonItem(title: "Rename", style: .plain, target: self, action: #selector(renameButtonPressed(_:)))
        renameButton.tintColor = ColorPallete.shared.transitBlue
        renameButton.setTitleTextAttributes([NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12.0, weight: .regular)], for: .normal)
        renameButton.setTitleTextAttributes([NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12.0, weight: .regular)], for: .selected)
        renameButton.setTitleTextAttributes([NSAttributedString.Key.font: UIFont.systemFont(ofSize: 12.0, weight: .regular)], for: .highlighted)
        navigationItem.rightBarButtonItems = [saveButton, UIBarButtonItem(barButtonSystemItem: .fixedSpace, target: nil, action: nil), renameButton]
        
        let shareButton = UIBarButtonItem(barButtonSystemItem: .action, target: self, action: #selector(shareButtonPressed(_:)))
        
        
        navigationItem.leftBarButtonItem = shareButton
        
        self.collectionView.reloadData()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        NotificationCenter.default.removeObserver(self)
    }
    
    override func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return TrophyBuilderCategory.trophyCategory.trophyDefinitions.count + 1
    }
    
    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        if indexPath.row >= TrophyBuilderCategory.trophyCategory.trophyDefinitions.count {
            let reuseID = "createTrophyView"
            
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: reuseID, for: indexPath)
            
            return cell
        }
        
        let reuseID = "trophyContainerView"
        
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: reuseID, for: indexPath)
        
        guard let trophyProgressButton = cell.viewWithTag(1) as? TrophyBadgeButton,
            let trophyDescript = cell.viewWithTag(2) as? UILabel else {
                return cell
        }
        
        let trophyDefinition = TrophyBuilderCategory.trophyCategory.trophyDefinitions[indexPath.row]
        trophyProgressButton.trophyDefinition = trophyDefinition
        trophyProgressButton.alwaysShowEarned = true
        trophyDescript.text = trophyDefinition.encouragementName ?? TrophyDefinition.emptyBodyPlaceholderString
        
        return cell
    }
    
    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if indexPath.row >= TrophyBuilderCategory.trophyCategory.trophyDefinitions.count {
            // create trophie
            
            let trophyVC = TrophyDefinitionBuilderViewController()
            let newTrophy = TrophyDefinition(calculationType: .singleRideConditions, category: TrophyBuilderCategory.trophyCategory)
            TrophyBuilderCategory.trophyCategory.trophyDefinitions.append(newTrophy)
            trophyVC.trophyDefinition = newTrophy
            trophyVC.indexOfDefinition = TrophyBuilderCategory.trophyCategory.trophyDefinitions.count - 1

            self.navigationController?.pushViewController(trophyVC, animated: true)
            
            return
        }
        
        let trophyDefinition = TrophyBuilderCategory.trophyCategory.trophyDefinitions[indexPath.row]
        let trophyVC = TrophyDefinitionBuilderViewController()
        trophyVC.trophyDefinition = trophyDefinition
        trophyVC.indexOfDefinition = indexPath.row
        self.navigationController?.pushViewController(trophyVC, animated: true)
    }
    
    @objc func shareButtonPressed(_ sender: UIBarButtonItem) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        guard let jsonData = try? encoder.encode(TrophyBuilderCategory.trophyCategory),
              let jsonString = try? String(data: jsonData, encoding: .utf8) else {
            return
        }
        
        let textToShare = [ jsonString ]
        let activityViewController = UIActivityViewController(activityItems: textToShare, applicationActivities: nil)
        
        activityViewController.excludedActivityTypes = [ UIActivity.ActivityType.postToFacebook ]
        
        self.present(activityViewController, animated: true, completion: nil)
    }
    
    @objc func renameButtonPressed(_ sender: UIBarButtonItem) {
        let alertController = UIAlertController(title: "Enter new category name", message: nil, preferredStyle: .alert)
        alertController.addTextField()
        alertController.addAction(UIAlertAction(title: "Rename", style: UIAlertAction.Style.default) { (_) in
            guard let textField = alertController.textFields?.first, let newName = textField.text else {
                return
            }
            TrophyBuilderCategory.trophyCategory.name = newName
            self.title = TrophyBuilderCategory.trophyCategory.name
        })
        
        self.present(alertController, animated: true, completion: nil)
    }
    
    @objc func saveButtonPressed(_ sender: UIBarButtonItem) {
        guard let jsonData = try? JSONEncoder().encode(TrophyBuilderCategory.trophyCategory) else {
            self.dismiss(animated: true)
            return
        }
        
        let url = CoreDataManager.shared.applicationDocumentsDirectory.appendingPathComponent("draftTrophies.json")
        try? jsonData.write(to: url)
        
        self.dismiss(animated: true)
    }
}

