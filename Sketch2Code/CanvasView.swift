//
//  CanvasView.swift
//  Sketch2Code
//

import SwiftUI
import PencilKit

extension Notification.Name {
    static let requestCanvasFocus = Notification.Name("Sketch2Code.requestCanvasFocus")
}

struct CanvasView: UIViewRepresentable {
    @Binding var canvas: PKCanvasView
    let toolPicker: PKToolPicker

    func makeCoordinator() -> Coordinator {
        Coordinator(canvas: canvas, toolPicker: toolPicker)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        canvas.drawingPolicy = .pencilOnly
        canvas.tool = PKInkingTool(.pen, color: .black, width: 5)
        canvas.backgroundColor = .white
        canvas.isOpaque = true

        toolPicker.addObserver(canvas)
        toolPicker.setVisible(true, forFirstResponder: canvas)

        context.coordinator.canvas = canvas

        DispatchQueue.main.async {
            canvas.becomeFirstResponder()
        }
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        context.coordinator.canvas = uiView
    }

    final class Coordinator {
        weak var canvas: PKCanvasView?
        let toolPicker: PKToolPicker
        private var observer: NSObjectProtocol?

        init(canvas: PKCanvasView, toolPicker: PKToolPicker) {
            self.canvas = canvas
            self.toolPicker = toolPicker
            observer = NotificationCenter.default.addObserver(
                forName: .requestCanvasFocus,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                guard let self, let canvas = self.canvas else { return }
                self.toolPicker.setVisible(true, forFirstResponder: canvas)
                canvas.becomeFirstResponder()
            }
        }

        deinit {
            if let observer {
                NotificationCenter.default.removeObserver(observer)
            }
        }
    }
}
