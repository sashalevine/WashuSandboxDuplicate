//
//  LoginViewController.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/19/26.
//


//
//  LoginViewController.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/17/26.
//

import UIKit
import FirebaseAuth
import FirebaseCore
import AuthenticationServices
import CryptoKit
import GoogleSignIn

class LoginViewController: UIViewController {
    
    private var currentNonce: String?
    
    @IBOutlet weak var emailField: UITextField!
    @IBOutlet weak var passwordField: UITextField!
    @IBOutlet weak var errorLabel: UILabel!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        errorLabel.text = "Please enter your email and password then click sign up or login"
    }
    
    //enter email and password
    
    @IBAction func loginPressed(_ sender: UIButton) {
        guard let email = emailField.text, !email.isEmpty,
              let password = passwordField.text, !password.isEmpty else {
            errorLabel.text = "Please enter your email and password"
            return
        }
        
        // If clicked login and email and password filled, try to sign in
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] result, error in
            
            //otherwise return error
            if error != nil {
                self?.errorLabel.text = "Incorrect email or password"
                return
            }
            self?.goToApp()
        }
    }
    
    //If click sign in, create new user with the email and password used
    @IBAction func signUpPressed(_ sender: UIButton) {
        
        guard let email = emailField.text, !email.isEmpty,
              let password = passwordField.text, !password.isEmpty else {
            errorLabel.text = "Please enter your email and password"
            return
        }
        
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            if let error = error {
                self?.errorLabel.text = error.localizedDescription
                return
            }
            self?.goToApp()
        }
    }
    
    // If google sign in button clicked
    
    @IBAction func googleSignInTapped(_ sender: UIButton) {
        
        
        guard let clientID = FirebaseApp.app()?.options.clientID else { return }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        GIDSignIn.sharedInstance.signIn(withPresenting: self) { [weak self] result, error in
            if let error = error {
                self?.errorLabel.text = error.localizedDescription
                return
            }
            
            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else { return }
            
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )
            
            // Sign into app with provided google sign in information
            Auth.auth().signIn(with: credential) { [weak self] result, error in
                if let error = error {
                    self?.errorLabel.text = error.localizedDescription
                    return
                }
                self?.goToApp()
            }
        }
    }
        //push the home page
        func goToApp() {
            
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene, let window = scene.windows.first
                else { return }
            
            
               let storyboard = UIStoryboard(name: "Main", bundle: nil)
               let tabBar = storyboard.instantiateViewController(withIdentifier: "TabBarController")
            
        
               window.rootViewController = tabBar
               UIView.transition(with: window, duration: 0.4, options: .transitionCrossDissolve, animations: nil)
        }
    }

