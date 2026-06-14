//
//  UMLViews.swift
//  Sketch2Code
//

import SwiftUI

// MARK: - Interactive layer (used on canvas)

struct UMLLayer: View {
    @Bindable var store: UMLStore

    var body: some View {
        ZStack {
            ForEach($store.elements) { $element in
                UMLShapeView(
                    element: $element,
                    onBeginEdit: { store.beginEdit() },
                    onDelete: { store.remove(id: element.id) }
                )
            }
        }
    }
}

// MARK: - Render-only layer (used when flattening for export)

struct UMLRenderLayer: View {
    let elements: [UMLElement]

    var body: some View {
        ZStack {
            ForEach(elements) { element in
                UMLShapeBody(
                    kind: element.kind,
                    title: .constant(element.title),
                    body1Ratio: .constant(element.body1Ratio),
                    editable: false
                )
                .frame(width: element.size.width, height: element.size.height)
                .rotationEffect(element.rotation)
                .position(element.position)
            }
        }
    }
}

// MARK: - Hit shape
// Boxes: title bar + border strips. Interior is left empty so sketches pass through.
// Lines: full rectangle.

struct UMLHitShape: Shape {
    let kind: UMLKind

    func path(in rect: CGRect) -> Path {
        if kind.isLine {
            return Path(rect)
        }
        var path = Path()
        let titleH = kind.titleBarHeight
        let borderW: CGFloat = 14

        // Title bar — included so taps reach the EditableTitle and drags can grab from the bar.
        path.addRect(CGRect(
            x: rect.minX,
            y: rect.minY,
            width: rect.width,
            height: titleH
        ))

        let belowY = rect.minY + titleH
        let belowH = rect.height - titleH
        guard belowH > 0 else { return path }

        path.addRect(CGRect(x: rect.minX, y: belowY, width: borderW, height: belowH))
        path.addRect(CGRect(x: rect.maxX - borderW, y: belowY, width: borderW, height: belowH))
        path.addRect(CGRect(
            x: rect.minX,
            y: rect.maxY - borderW,
            width: rect.width,
            height: borderW
        ))
        return path
    }
}

// MARK: - Single interactive shape

struct UMLShapeView: View {
    @Binding var element: UMLElement
    let onBeginEdit: () -> Void
    let onDelete: () -> Void

    @State private var dragStart: CGPoint? = nil
    @State private var resizeStartSize: CGSize? = nil
    @State private var resizeStartPosition: CGPoint? = nil
    @State private var rotationStart: Angle? = nil
    @State private var splitterStartRatio: CGFloat? = nil
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            UMLShapeBody(
                kind: element.kind,
                title: $element.title,
                body1Ratio: $element.body1Ratio,
                editable: true,
                onBeginEdit: onBeginEdit
            )
            .frame(width: element.size.width, height: element.size.height)
            .contentShape(UMLHitShape(kind: element.kind))
            .overlay(selectionBorder)
            .gesture(dragGesture)
            .simultaneousGesture(longPressGesture)

            if !element.kind.isLine {
                translateHandle
            }

            resizeHandle

            if element.kind == .classBox {
                splitterHandle
            }

            if element.kind.isLine {
                rotationHandle
            }
        }
        .rotationEffect(element.rotation)
        .position(element.position)
        .confirmationDialog(
            "Delete this element?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) { onDelete() }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: Visual border

    private var selectionBorder: some View {
        Rectangle()
            .stroke(Color.indigo.opacity(0.55),
                    style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            .allowsHitTesting(false)
    }

    // MARK: Translation gesture (used by body & translate handle)

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .global)
            .onChanged { value in
                if dragStart == nil {
                    onBeginEdit()
                    dragStart = element.position
                }
                let start = dragStart ?? element.position
                element.position = CGPoint(
                    x: start.x + value.translation.width,
                    y: start.y + value.translation.height
                )
            }
            .onEnded { _ in dragStart = nil }
    }

    private var longPressGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.7)
            .onEnded { _ in showDeleteConfirm = true }
    }

    // MARK: Top-left translate handle (boxes only — easier to grab than the border)

    private var translateHandle: some View {
        ZStack {
            Circle().fill(Color.orange).frame(width: 22, height: 22)
            Circle().stroke(Color.white, lineWidth: 2).frame(width: 22, height: 22)
            Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: 36, height: 36)
        .contentShape(Rectangle())
        .offset(x: -element.size.width / 2 - 14, y: -element.size.height / 2 - 14)
        .gesture(dragGesture)
    }

    // MARK: Bottom-right resize handle (independent W & H)

    private var resizeHandle: some View {
        ZStack {
            Circle().fill(Color.indigo).frame(width: 22, height: 22)
            Circle().stroke(Color.white, lineWidth: 2).frame(width: 22, height: 22)
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: 36, height: 36)
        .contentShape(Rectangle())
        .offset(x: element.size.width / 2, y: element.size.height / 2)
        .gesture(resizeGesture)
    }

    private var resizeGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                if resizeStartSize == nil {
                    onBeginEdit()
                    resizeStartSize = element.size
                    resizeStartPosition = element.position
                }
                guard let s0 = resizeStartSize, let p0 = resizeStartPosition else { return }

                let theta = element.rotation.radians
                let sdx = value.translation.width
                let sdy = value.translation.height

                let localDx = sdx * cos(theta) + sdy * sin(theta)
                let localDy = -sdx * sin(theta) + sdy * cos(theta)

                let minW: CGFloat = element.kind.isLine ? 40 : 110
                let minH: CGFloat = element.kind.isLine ? 24 : 90

                let newW = max(minW, s0.width + localDx)
                let newH = element.kind.isLine
                    ? s0.height
                    : max(minH, s0.height + localDy)

                let dW = newW - s0.width
                let dH = newH - s0.height

                let centerOffsetX = cos(theta) * dW / 2 - sin(theta) * dH / 2
                let centerOffsetY = sin(theta) * dW / 2 + cos(theta) * dH / 2

                element.size = CGSize(width: newW, height: newH)
                element.position = CGPoint(
                    x: p0.x + centerOffsetX,
                    y: p0.y + centerOffsetY
                )
            }
            .onEnded { _ in
                resizeStartSize = nil
                resizeStartPosition = nil
            }
    }

    // MARK: Rotation handle (lines only)

    private var rotationHandle: some View {
        let d = element.size.height / 2 + 32
        return ZStack {
            Path { p in
                p.move(to: CGPoint(x: 0, y: -element.size.height / 2))
                p.addLine(to: CGPoint(x: 0, y: -d + 11))
            }
            .stroke(Color.teal.opacity(0.6),
                    style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            .frame(width: 1, height: d)
            .offset(y: -d / 2)
            .allowsHitTesting(false)

            ZStack {
                Circle().fill(Color.teal).frame(width: 22, height: 22)
                Circle().stroke(Color.white, lineWidth: 2).frame(width: 22, height: 22)
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 36, height: 36)
            .contentShape(Rectangle())
            .offset(x: 0, y: -d)
            .gesture(rotationGesture(d: d))
        }
    }

    private func rotationGesture(d: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                if rotationStart == nil {
                    onBeginEdit()
                    rotationStart = element.rotation
                }
                let r0 = rotationStart?.radians ?? 0
                let h0x = d * sin(r0)
                let h0y = -d * cos(r0)
                let newX = h0x + value.translation.width
                let newY = h0y + value.translation.height
                let rN = atan2(newX, -newY)
                element.rotation = .radians(rN)
            }
            .onEnded { _ in rotationStart = nil }
    }

    // MARK: Splitter handle (class boxes only — moves the divider between attribute & method bodies)

    private var splitterHandle: some View {
        let titleH: CGFloat = 42
        let totalBody = max(0, element.size.height - titleH - 2)
        let body1H = totalBody * element.body1Ratio
        // Position relative to the ZStack centre (which is the element centre).
        let yLocal = -element.size.height / 2 + titleH + 1 + body1H
        let xLocal = element.size.width / 2 - 18

        return ZStack {
            Circle().fill(Color.green).frame(width: 22, height: 22)
            Circle().stroke(Color.white, lineWidth: 2).frame(width: 22, height: 22)
            Image(systemName: "arrow.up.and.down")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: 36, height: 36)
        .contentShape(Rectangle())
        .offset(x: xLocal, y: yLocal)
        .gesture(splitterGesture(totalBody: totalBody))
    }

    private func splitterGesture(totalBody: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .onChanged { value in
                if splitterStartRatio == nil {
                    onBeginEdit()
                    splitterStartRatio = element.body1Ratio
                }
                guard totalBody > 0 else { return }
                let r0 = splitterStartRatio ?? element.body1Ratio
                let theta = element.rotation.radians
                // Project the screen drag into the shape's local Y axis.
                let localDy = -value.translation.width * sin(theta)
                    + value.translation.height * cos(theta)

                let initialBody1H = totalBody * r0
                let minBody: CGFloat = 20
                let newBody1H = max(minBody, min(totalBody - minBody, initialBody1H + localDy))
                element.body1Ratio = newBody1H / totalBody
            }
            .onEnded { _ in splitterStartRatio = nil }
    }
}

// MARK: - Palette (floating toolbar of shape kinds)

struct UMLPalette: View {
    let store: UMLStore
    let canvasCenter: () -> CGPoint
    var onClear: (() -> Void)? = nil

    private let boxes: [UMLKind] = [.classBox, .interfaceBox, .enumBox]
    private let lines: [UMLKind] = [.lineSolid, .lineSolidArrow, .lineDotted, .lineDottedArrow]

    var body: some View {
        VStack(spacing: 6) {
            ForEach(boxes, id: \.self) { kind in
                paletteButton(kind)
            }
            sep
            ForEach(lines, id: \.self) { kind in
                paletteButton(kind)
            }

            if store.canUndo {
                sep
                Button {
                    store.undo()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 16))
                        Text("Undo")
                            .font(.system(size: 9, weight: .medium))
                    }
                    .foregroundStyle(Color.blue)
                    .frame(width: 60, height: 50)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            if let onClear, !store.elements.isEmpty {
                sep
                Button(role: .destructive) {
                    onClear()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "rectangle.stack.badge.minus")
                            .font(.system(size: 16))
                        Text("Clear UML")
                            .font(.system(size: 9, weight: .medium))
                    }
                    .foregroundStyle(.red)
                    .frame(width: 60, height: 50)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.12), radius: 6, x: 0, y: 3)
    }

    private var sep: some View {
        Rectangle()
            .fill(Color.gray.opacity(0.25))
            .frame(width: 44, height: 1)
            .padding(.vertical, 2)
    }

    @ViewBuilder
    private func paletteButton(_ kind: UMLKind) -> some View {
        Button {
            store.add(kind, at: canvasCenter())
        } label: {
            VStack(spacing: 3) {
                PalettePreview(kind: kind)
                    .frame(width: 48, height: 28)
                Text(kind.displayLabel)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 60, height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct PalettePreview: View {
    let kind: UMLKind

    var body: some View {
        switch kind {
        case .classBox:
            MiniBox(stereo: nil, sections: 3)
        case .interfaceBox:
            MiniBox(stereo: "«I»", sections: 2)
        case .enumBox:
            MiniBox(stereo: "«E»", sections: 2)
        case .lineSolid:
            MiniLine(arrow: false, dashed: false)
        case .lineSolidArrow:
            MiniLine(arrow: true, dashed: false)
        case .lineDotted:
            MiniLine(arrow: false, dashed: true)
        case .lineDottedArrow:
            MiniLine(arrow: true, dashed: true)
        }
    }
}

private struct MiniBox: View {
    let stereo: String?
    let sections: Int

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color.gray.opacity(0.25)
                if let stereo {
                    Text(stereo).font(.system(size: 7))
                }
            }
            .frame(height: 9)
            ForEach(0..<max(0, sections - 1), id: \.self) { i in
                if i > 0 {
                    Rectangle().fill(Color.gray).frame(height: 0.5)
                }
                Color.white
            }
        }
        .background(Color.white)
        .overlay(Rectangle().stroke(Color.primary, lineWidth: 1))
    }
}

private struct MiniLine: View {
    let arrow: Bool
    let dashed: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Path { p in
                    let y = geo.size.height / 2
                    let endX = arrow ? geo.size.width - 8 : geo.size.width - 2
                    p.move(to: CGPoint(x: 2, y: y))
                    p.addLine(to: CGPoint(x: endX, y: y))
                }
                .stroke(Color.primary,
                        style: StrokeStyle(lineWidth: 1.5,
                                           lineCap: .round,
                                           dash: dashed ? [3, 2] : []))
                if arrow {
                    Path { p in
                        let y = geo.size.height / 2
                        let x = geo.size.width - 2
                        p.move(to: CGPoint(x: x, y: y))
                        p.addLine(to: CGPoint(x: x - 6, y: y - 3))
                        p.addLine(to: CGPoint(x: x - 6, y: y + 3))
                        p.closeSubpath()
                    }
                    .fill(Color.primary)
                }
            }
        }
    }
}
