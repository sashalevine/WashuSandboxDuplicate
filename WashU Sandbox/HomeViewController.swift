//
//  HomeViewController.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/6/26.
//

import Foundation
import UIKit
import FirebaseAuth

class HomeViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        title = ""
        let helpButon = UIBarButtonItem(image: UIImage(systemName: "questionmark.circle"), style: .plain, target: self, action: #selector(helpTapped))
        
        navigationItem.rightBarButtonItem = helpButon
        
        let menuButton = UIBarButtonItem(
                image: UIImage(systemName: "person.circle.fill"),
                style: .plain,
                target: self,
                action: #selector(menuTapped)
            )
        navigationItem.leftBarButtonItem = menuButton
        
    }
    
    @IBAction func startBuildingTapped(_ sender: UIButton){
            tabBarController?.selectedIndex = 1
    }
    
    
    @objc func helpTapped(_ sender: Any) {
        
        // Only reset onboarding
           UserDefaults.standard.set(false, forKey: "hasSeenOnboarding")

           // Get the active window scene
           guard
               let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = scene.windows.first
           else { return }

           let storyboard = UIStoryboard(name: "Main", bundle: nil)
           let onboarding = storyboard.instantiateViewController(withIdentifier: "OnboardingViewController")

           window.rootViewController = onboarding
           UIView.transition(with: window,
                             duration: 0.4,
                             options: .transitionCrossDissolve,
                             animations: nil)
        }
    }

@objc func logoutTapped(_ sender: Any) {
    try? Auth.auth().signOut()

    guard
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
        let window = scene.windows.first
    else { return }

    let storyboard = UIStoryboard(name: "Main", bundle: nil)
    let login = storyboard.instantiateViewController(withIdentifier: "LoginViewController")

    window.rootViewController = login
    UIView.transition(with: window,
                      duration: 0.4,
                      options: .transitionCrossDissolve,
                      animations: nil)
}


