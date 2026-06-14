//
//  SettingsView.swift
//  Sketch2Code
//

import SwiftUI

struct SettingsView: View {
    @AppStorage("serverURL") private var serverURL: String = ""

    var body: some View {
        Form {
            Section {
                TextField("https://your-ngrok-url.ngrok.io", text: $serverURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .submitLabel(.done)
            } header: {
                Text("Server URL")
            } footer: {
                Text("The endpoint that hosts /run and /stream.")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { SettingsView() }
}
