//
//  TrophyCategoryViewController.swift
//  Ride Report
//
//  Created by William Henderson on 10/18/17.
//  Copyright © 2017 Knock Softwae, Inc. All rights reserved.
//

import Foundation
import SwiftyJSON

class TrophyCategoryViewController: UICollectionViewController {
    public var trophyCategory: TrophyCategory? = nil
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.title = trophyCategory?.name ?? "Trophies"
        self.navigationController?.isNavigationBarHidden = false
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        NotificationCenter.default.removeObserver(self)
    }
    
    override func numberOfSections(in collectionView: UICollectionView) -> Int {
        return 1
    }
    
    override func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        guard let trophyCategory = trophyCategory else {
            return 0
        }
        
        return trophyCategory.trophyDefinitions.count
    }
    
    override func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let reuseID = "trophyContainerView"
        
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: reuseID, for: indexPath)
        
        guard let trophyCategory = trophyCategory else {
            return cell
        }
        
        guard let trophyProgressButton = cell.viewWithTag(1) as? TrophyBadgeButton,
            let trophyDescript = cell.viewWithTag(2) as? UILabel,
            indexPath.row < trophyCategory.trophyDefinitions.count else {
                return cell
        }
        
        let trophyDefinition = trophyCategory.trophyDefinitions[indexPath.row]
        
        trophyProgressButton.trophyDefinition = trophyDefinition

        trophyDescript.text = trophyDefinition.encouragementName ?? TrophyDefinition.emptyBodyPlaceholderString
        
        return cell
    }
    
    override func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard let trophyCategory = trophyCategory else {
            return
        }
        
        guard indexPath.row < trophyCategory.trophyDefinitions.count else {
            return
        }
        
        let trophyDefinition = trophyCategory.trophyDefinitions[indexPath.row]

        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        guard let trophyVC = storyBoard.instantiateViewController(withIdentifier: "trophyViewController") as? TrophyViewController else {
            return
        }
        
        customPresentViewController(TrophyViewController.presenter(), viewController: trophyVC, animated: true, completion: nil)                                                                                                                                 
        trophyVC.trophyDefinition = trophyDefinition
    }
}
