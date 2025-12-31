//
//  test1App.swift
//  test1
//
//  Created by shatha alyousef on 02/07/1447 AH.
//

import SwiftUI

@main
struct test1App: App {
    
    @StateObject private var pantryStore = PantryStore()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(pantryStore)
        }
    }
}
