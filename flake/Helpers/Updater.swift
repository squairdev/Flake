//
//  Updater.swift
//  Flake
//
//  Created by Squair on 2026-12-16.
//


import Foundation
import SwiftUI

struct ghrelease: Decodable{
    let tagName: String
    let htmlUrl: String
    let body: String?
}

final class Updater{
    static let shared = Updater()
    
    func checkUpdates() async{
        guard let url = URL(string: "https://api.github.com/repos/squairdev/Flake/releases/latest") else{return}
        
        var res = URLRequest(url: url)
        res.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do{
            let (data, response) = try await URLSession.shared.data(for: res)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else{return}
            
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let latest = try decoder.decode(ghrelease.self, from: data)
            let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.2.1"
            let remote = latest.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            
            if remote.compare(current, options: .numeric) == .orderedDescending{
                await MainActor.run{
                    Man.shared.hapticSwitch(.success)
                    Alertinator.shared.alert(title: "A new version of Flake is available!", body: "Flake \(latest.tagName) is available.", actionLabel: "Open"){
                        if let releaseURL = URL(string: latest.htmlUrl){
                            UIApplication.shared.open(releaseURL)
                        }
                    }
                }
            }else{
                print("[CU] Flake is up to date")
            }
        }catch{
            print("[CU] can't check for updates: \(error.localizedDescription)")
        }
        
        return
    }
}
