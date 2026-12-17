//
//  Man.swift
//  Erosion
//
//  Created by lunginspector on 8/24/26.
//

import Foundation
import Combine
import UniformTypeIdentifiers
import UIKit

final class Man: ObservableObject {
    static let shared = Man()
    @Published var logOutput = ""
    @Published var isStatus = false
    @Published var status = "Apply"
    
    @Published var pbpath = ""
    @Published var apppath = URL(fileURLWithPath: "/private/var/mobile/Containers/Data/Application")
    @Published var pbextension = "/Library/Application Support/PRBPosterExtensionDataStore/61/Extensions/com.apple.WallpaperKit.CollectionsPoster/descriptors"
    @Published var mpextension = "/Library/Application Support/PRBPosterExtensionDataStore/61/Extensions/com.apple.MercuryPoster/descriptors"
    
    @Published var customURL = "https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/refs/heads/main/wallpapers-custom.json"
    @Published var appleURL = "https://raw.githubusercontent.com/SerStars/Nugget-Wallpapers/refs/heads/main/wallpapers-apple.json"
    
    @MainActor
    func hapticTap(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light){
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.prepare()
        gen.impactOccurred()
    }

    @MainActor
    func hapticSwitch(_ type: UINotificationFeedbackGenerator.FeedbackType){
        let gen = UINotificationFeedbackGenerator()
        gen.prepare()
        gen.notificationOccurred(type)
    }
}
