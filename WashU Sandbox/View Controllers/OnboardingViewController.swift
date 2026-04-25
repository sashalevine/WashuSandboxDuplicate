//
//  OnboardingViewController.swift
//  WashU Sandbox
//
//  Created by Sasha Levine on 4/7/26.
//


import UIKit

class OnboardingViewController: UIViewController, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    
    // Set up view controller page handler
    
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerBefore viewController: UIViewController) -> UIViewController? {
        guard let index = pages.firstIndex(of: viewController), index > 0 else {
            return nil}
        return pages[index - 1]
    }
    
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerAfter viewController: UIViewController) -> UIViewController? {
        
        guard let index = pages.firstIndex(of: viewController), index < pages.count - 1 else {
            return nil}
        return pages[index + 1]
        
    }
    
    func pageViewController(_ pageViewController: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
        
        guard completed, let current = pageViewController.viewControllers?.first,
              let index = pages.firstIndex(of: current) else { return }
        currentIndex = index
        pageController.currentPage = index
        
        updateButton()
    }
    
    
    
    
    var pageViewController: UIPageViewController!
    var pages: [UIViewController] = []
    var currentIndex = 0
    
    @IBOutlet weak var pageController: UIPageControl!
    
    @IBOutlet weak var nextButton: UIButton!
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        let storyBoard = UIStoryboard(name: "Main", bundle: nil)
        pages = [
            storyBoard.instantiateViewController(withIdentifier: "OnboardingPage1"),
            storyBoard.instantiateViewController(withIdentifier: "OnboardingPage2"),
            storyBoard.instantiateViewController(withIdentifier: "OnboardingPage3")]
        
        pageViewController = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
        pageViewController.dataSource = self
        pageViewController.delegate = self
        pageViewController.setViewControllers([pages[0]], direction: .forward, animated: false)
        
        addChild(pageViewController)
        view.insertSubview(pageViewController.view, at: 0)
        pageViewController.didMove(toParent: self)
        
        pageViewController.view.translatesAutoresizingMaskIntoConstraints = false
        
        //add page view controller
        NSLayoutConstraint.activate([pageViewController.view.topAnchor.constraint(equalTo: view.topAnchor),pageViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor), pageViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),pageViewController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)])
        
        pageController.numberOfPages = pages.count
        updateButton()
    }
    
    @IBAction func nextButtonTapped(_ sender: Any) {
        //if not at end of onboarding
        if currentIndex < pages.count - 1 {
            currentIndex += 1
            pageViewController.setViewControllers([pages[currentIndex]], direction: .forward, animated: true)
            
            pageController.currentPage = currentIndex
            updateButton()
        }
        else {
            doneOnboarding()
        }
    }
    
    func updateButton() {
        
        var nextLabel = ""
        
        if currentIndex == pages.count - 1 {
            nextLabel = "Start Building"
        }
        
        if currentIndex == pages.count - 2 {
            nextLabel = "Next"
        }
        if currentIndex == pages.count - 3 {
            nextLabel = "Learn More"
        }
        
        
        nextButton.setTitle(nextLabel, for: .normal)
    }
    
    func doneOnboarding() {
        //the user went through all the pages
        
        UserDefaults.standard.set(true, forKey: "hasSeenOnboarding")
        
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let login = storyboard.instantiateViewController(withIdentifier: "LoginViewController")
        
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
        let window = scene.windows.first else{
            return
        }
        
            window.rootViewController = login
        
            UIView.transition(with: window, duration: 0.4, options: .transitionCrossDissolve, animations: nil)
        
    }
}

