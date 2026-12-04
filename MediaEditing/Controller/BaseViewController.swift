//
//  BaseViewController.swift
//  MediaEditing
//
//  Created by Devika on 17/11/2026.
//

import UIKit

class BaseViewController: UIViewController {

    private let fileManager = FileManager.default
    private lazy var window = activeWindow()
    private let indicator = UIActivityIndicatorView(style: .large)

    override func viewDidLoad() {
        super.viewDidLoad()
        
        navigationItem.leftBarButtonItem = UIBarButtonItem(
               title: "Back",
               style: .plain,
               target: self,
               action: #selector(backButtonTapped)
           )
        navigationSetup()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        navigationSetup()
    }
    
    @objc func backButtonTapped() {
        navigationController?.popViewController(animated: true)
    }
    
    func navigationSetup(isNavigationBarHidden: Bool = false) {
        navigationController?.setNavigationBarHidden(isNavigationBarHidden, animated: false)
    }
    
    func removeFile(_ url: URL?) {
        guard let url else { return }

        do {
            try fileManager.removeItem(at: url)
        } catch {}
    }
    
    func showActivityIndicator(dimBackground: Bool = false) {
        guard let window else { return }
        let container = UIView(frame: window.bounds)
        container.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        container.backgroundColor = dimBackground ? UIColor.black.withAlphaComponent(0.35) : .clear
        container.tag = 999_001

        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.color = .gray
        indicator.startAnimating()

        container.addSubview(indicator)
        window.addSubview(container)

        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: container.centerYAnchor)
        ])
        
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        view.window?.addSubview(indicator)
        
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
        
        indicator.startAnimating()
    }
    
    func hideActivityIndicator() {
        indicator.stopAnimating()
        window?.viewWithTag(999_001)?.removeFromSuperview()
    }
    
    private func activeWindow() -> UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
    }
}
