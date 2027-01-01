//
//  SettingsContent.swift
//  Cookle Playgrounds
//
//  Created by Hiromu Nakano on 9/17/24.
//

enum SettingsContent: Hashable {
    case announcement(String)
    case announcements
    case notifications
    case subscription
    case advanced
    case license
    #if os(macOS)
    case mcp
    #endif
}
