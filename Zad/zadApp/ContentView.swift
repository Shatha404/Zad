//
//  ContentView.swift
//  test1
//
//  Created by shatha alyousef on 02/07/1447 AH.
//


import SwiftUI

struct ContentView: View {
    
    @State private var goToHome = false
    
    var body: some View {
        ZStack {
            if goToHome {
                HomeView()
            } else {
                Image("Welcome")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .ignoresSafeArea()


            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                goToHome = true
            }
        }
    }
}
