//
//  ThroneKingApp.swift
//  ThroneKing
//
//  Created by Chris Vary on 7/29/26.
//

import SwiftUI

@main
struct ThroneKingApp: App {
    @StateObject private var session = SessionStore()

    var body: some Scene {
        WindowGroup {
            AppEntryView()
                .environmentObject(session)
        }
    }
}
