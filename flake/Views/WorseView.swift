//
//  Worse.swift
//  flake
//
//  Created by Squair on 2026-11-02.
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct WorseView: View {
    static let shared = WorseView()
    @ObservedObject var qf = PosterFuncs.shared
    public var wf = Blobswap()
    @StateObject private var mgr = Man.shared
    @State public var importing = false
    @State public var whichpop: whichpop?
    @State private var applyactive: applydone? = nil
    @State public var applying = false
    var body: some View {
        NavigationStack{
            
            Form{
                Section(header: Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown")")){
                    Button("Import"){
                        mgr.hapticTap()
                        importing=true
                    }
                    
                    Button(mgr.status){
                        mgr.hapticTap()
                        mgr.status = "Applying..."
                        applying = true
                        Task{
                            let doit = await Task.detached(priority: .userInitiated) {
                                await qf.checkimports()
                            }.value
                            mgr.status = "Apply"
                            applying = false
                            applyactive = doit ? .success : .error
                        }
                    }
                    .disabled(qf.imports.isEmpty || applying || mgr.isStatus)
                    .alert(item: $applyactive) { alert in
                        switch alert {
                        case .success:
                            mgr.hapticSwitch(.success)
                            return Alert(
                                title: Text("Applied successfully!"),
                                message: Text("Once you click the button below, an app will open. Please close it from your app switcher (do not swipe out of it normally)."),
                                dismissButton: .default(
                                    Text("Open PosterBoard"),
                                    action: {
                                        if let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type,
                                           let workspace = cls.perform(NSSelectorFromString("defaultWorkspace"))?.takeUnretainedValue() as? NSObject{
                                            _ = workspace.perform(NSSelectorFromString("openApplicationWithBundleID:"), with: "com.apple.PosterBoard")
                                           }
                                    }
                                )
                            )
                        case .error:
                            mgr.hapticSwitch(.error)
                            return Alert(
                                title: Text("Error Applying Wallpaper(s)"),
                                message: Text("Something went wrong while applying! Please check the logs."),
                                dismissButton: .default(Text("Dismiss"))
                            )
                        }
                    }
                }
                Section(){
                    if qf.imports.isEmpty{
                        Text("None imported :(")
                            .foregroundStyle(.secondary)
                    }else{
                        ForEach(qf.imports){item in
                            Text(item.names)
                        }
                        .onDelete{offsets in
                            for i in offsets{
                                qf.deleteimported(qf.imports[i])
                            }
                        }
                    }
                } header:{
                    Text("Imported Wallpapers")
                }footer:{
                    if qf.imports.count > 10{
                        Text("\(Image(systemName: "exclamationmark.triangle")) Applying more than 10 wallpapers at a time isn't recommended.")
                            .foregroundStyle(.yellow)
                    }
                }
                .fileImporter(isPresented: $importing, allowedContentTypes: [.item]){result in
                    qf.importwall(result)
                }
            }
            .onAppear{qf.refresh()}
            
                .fileImporter(isPresented: $importing, allowedContentTypes: [.zip,.tendies]){
                    result in
                        qf.importwall(result)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(){
                            _=wf.getRW()
                            mgr.hapticTap()
                            whichpop = .settings
                        }label: {
                            Image(systemName: "gear")
                        }
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Button(){
                            mgr.hapticTap()
                            whichpop = .explore
                        }label: {
                            Image(systemName: "safari")
                        }
                    }
                }
                .popover(item: $whichpop){e in
                    switch e {
                    case .settings:
                        SettingsView()
                    case .explore:
                        WallpaperView()
                    }
                }
                .navigationTitle("Flake")
        }
    }
}
enum applydone: Identifiable{
    case success
    case error
    var id: Self {self}
}

enum whichpop: Identifiable {
    case settings
    case explore
    
    var id: Self {self}
}

extension UTType{
    static let tendies = UTType(filenameExtension: "tendies", conformingTo: .zip)!
}

#Preview {
    WorseView().preferredColorScheme(.dark)
}
