//
//  ContentView.swift
//  Sketch2Code
//
//  Created by Prabhav Karve on 12/06/26.
//

import SwiftUI
import PencilKit

enum Route: Hashable {
    case settings
    case output(Data)
}

struct ContentView: View {
    @AppStorage("serverURL") private var serverURL: String = ""
    @State private var canvas = PKCanvasView()
    @State private var toolPicker = PKToolPicker()
    @State private var history = HistoryStore()
    @State private var umlStore = UMLStore()
    @State private var path = NavigationPath()
    @State private var hasShownInitialSettings = false

    var body: some View {
        NavigationStack(path: $path) {
            DrawingScreen(
                canvas: $canvas,
                toolPicker: toolPicker,
                history: history,
                umlStore: umlStore,
                path: $path
            )
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .settings:
                    SettingsView()
                case .output(let data):
                    OutputView(imageData: data)
                }
            }
        }
        .tint(.indigo)
        .onAppear {
            if !hasShownInitialSettings && serverURL.isEmpty {
                hasShownInitialSettings = true
                path.append(Route.settings)
            }
        }
    }
}

struct DrawingScreen: View {
    @Binding var canvas: PKCanvasView
    let toolPicker: PKToolPicker
    let history: HistoryStore
    let umlStore: UMLStore
    @Binding var path: NavigationPath

    @AppStorage("serverURL") private var serverURL: String = ""
    @State private var showHistory = false
    @State private var showClearConfirm = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                CanvasView(canvas: $canvas, toolPicker: toolPicker)
                UMLLayer(store: umlStore)
            }
            .overlay(alignment: .leading) {
                UMLPalette(
                    store: umlStore,
                    canvasCenter: {
                        CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
                    },
                    onClear: { umlStore.clear() }
                )
                .padding(.leading, 12)
            }
        }
        .ignoresSafeArea(.container, edges: .bottom)
        .navigationTitle("Sketch2Code")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarLeading) {
                Button {
                    path.append(Route.settings)
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")

                Button {
                    showHistory = true
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                }
                .accessibilityLabel("History")

                Button {
                    NotificationCenter.default.post(
                        name: .requestCanvasFocus,
                        object: nil
                    )
                } label: {
                    Image(systemName: "pencil.tip")
                }
                .accessibilityLabel("Show pencil tools")
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showClearConfirm = true
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Clear canvas")

                Button {
                    send()
                } label: {
                    Label("Send", systemImage: "paperplane.fill")
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .onAppear {
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .requestCanvasFocus,
                    object: nil
                )
            }
        }
        .confirmationDialog(
            "Clear the canvas?",
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear sketch", role: .destructive) {
                canvas.drawing = PKDrawing()
            }
            Button("Clear sketch + UML", role: .destructive) {
                canvas.drawing = PKDrawing()
                umlStore.clear()
            }
            Button("Cancel", role: .cancel) {}
        }
        .sheet(isPresented: $showHistory) {
            HistoryView(store: history)
        }
    }

    private func send() {
        guard !serverURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            path.append(Route.settings)
            return
        }
        let bounds = canvas.bounds
        guard bounds.width > 0, bounds.height > 0 else { return }
        let scale = canvas.window?.screen.scale ?? 2.0

        let sketchImage = canvas.drawing.image(from: bounds, scale: scale)

        let composed = ZStack {
            Color.white
            Image(uiImage: sketchImage)
                .resizable()
                .frame(width: bounds.width, height: bounds.height)
            UMLRenderLayer(elements: umlStore.elements)
                .frame(width: bounds.width, height: bounds.height)
        }
        .frame(width: bounds.width, height: bounds.height)

        let renderer = ImageRenderer(content: composed)
        renderer.scale = scale
        guard
            let finalImage = renderer.uiImage,
            let data = finalImage.pngData()
        else { return }

        history.add(imageData: data)
        path.append(Route.output(data))
    }
}

#Preview {
    ContentView()
}
