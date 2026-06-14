//
//  UMLShapes.swift
//  Sketch2Code
//

import SwiftUI

struct UMLShapeBody: View {
    let kind: UMLKind
    @Binding var title: String
    @Binding var body1Ratio: CGFloat
    let editable: Bool
    var onBeginEdit: (() -> Void)? = nil

    var body: some View {
        switch kind {
        case .classBox:
            ClassBoxBody(
                title: $title,
                body1Ratio: $body1Ratio,
                editable: editable,
                onBeginEdit: onBeginEdit
            )
        case .interfaceBox:
            InterfaceBoxBody(title: $title, editable: editable, onBeginEdit: onBeginEdit)
        case .enumBox:
            EnumBoxBody(title: $title, editable: editable, onBeginEdit: onBeginEdit)
        case .lineSolid:
            LineBody(arrow: false, dashed: false)
        case .lineSolidArrow:
            LineBody(arrow: true, dashed: false)
        case .lineDotted:
            LineBody(arrow: false, dashed: true)
        case .lineDottedArrow:
            LineBody(arrow: true, dashed: true)
        }
    }
}

struct EditableTitle: View {
    @Binding var text: String
    let placeholder: String
    let font: Font
    let stereotype: String?
    let editable: Bool
    var onBeginEdit: (() -> Void)? = nil

    @FocusState private var focused: Bool
    @State private var isEditing: Bool = false

    var body: some View {
        Group {
            if isEditing && editable {
                editingView
            } else {
                displayView
            }
        }
    }

    private var editingView: some View {
        VStack(spacing: 2) {
            if let stereotype {
                Text(stereotype)
                    .font(.system(.caption2, design: .monospaced).italic())
                    .foregroundStyle(Color.black)
            }
            TextField(placeholder, text: $text)
                .font(font)
                .multilineTextAlignment(.center)
                .submitLabel(.done)
                .focused($focused)
                .onSubmit { isEditing = false }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.plain)
                .foregroundStyle(Color.black)
                .tint(Color.indigo)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { focused = true }
        .onChange(of: focused) { _, newValue in
            if !newValue {
                isEditing = false
                NotificationCenter.default.post(
                    name: .requestCanvasFocus,
                    object: nil
                )
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isEditing = false }
            }
        }
    }

    private var displayView: some View {
        VStack(spacing: 2) {
            if let stereotype {
                Text(stereotype)
                    .font(.system(.caption2, design: .monospaced).italic())
                    .foregroundStyle(Color.black)
            }
            Text(text.isEmpty ? placeholder : text)
                .font(font)
                .foregroundStyle(text.isEmpty
                                 ? Color.black.opacity(0.4)
                                 : Color.black)
                .lineLimit(1)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture {
            if editable {
                onBeginEdit?()
                isEditing = true
            }
        }
    }
}

struct ClassBoxBody: View {
    @Binding var title: String
    @Binding var body1Ratio: CGFloat
    let editable: Bool
    var onBeginEdit: (() -> Void)? = nil

    var body: some View {
        GeometryReader { proxy in
            let totalBody = max(0, proxy.size.height - 42 - 2)
            let body1H = totalBody * body1Ratio
            let body2H = totalBody - body1H

            VStack(spacing: 0) {
                EditableTitle(
                    text: $title,
                    placeholder: "ClassName",
                    font: .system(.subheadline, design: .monospaced).weight(.bold),
                    stereotype: nil,
                    editable: editable,
                    onBeginEdit: onBeginEdit
                )
                .frame(maxWidth: .infinity, minHeight: 42, maxHeight: 42)
                .background(Color.white.opacity(0.7))

                divider
                Color.clear.frame(height: body1H)
                divider
                Color.clear.frame(height: body2H)
            }
        }
        .overlay(Rectangle().stroke(Color.black, lineWidth: 1.5))
    }

    private var divider: some View {
        Rectangle().fill(Color.black).frame(height: 1)
    }
}

struct InterfaceBoxBody: View {
    @Binding var title: String
    let editable: Bool
    var onBeginEdit: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            EditableTitle(
                text: $title,
                placeholder: "Interface",
                font: .system(.subheadline, design: .monospaced).weight(.bold),
                stereotype: "«interface»",
                editable: editable,
                onBeginEdit: onBeginEdit
            )
            .frame(maxWidth: .infinity, minHeight: 54, maxHeight: 54)
            .background(Color.white.opacity(0.7))

            Rectangle().fill(Color.black).frame(height: 1)
            Color.clear.frame(maxHeight: .infinity)
        }
        .overlay(Rectangle().stroke(Color.black, lineWidth: 1.5))
    }
}

struct EnumBoxBody: View {
    @Binding var title: String
    let editable: Bool
    var onBeginEdit: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            EditableTitle(
                text: $title,
                placeholder: "EnumName",
                font: .system(.subheadline, design: .monospaced).weight(.bold),
                stereotype: "«enumeration»",
                editable: editable,
                onBeginEdit: onBeginEdit
            )
            .frame(maxWidth: .infinity, minHeight: 54, maxHeight: 54)
            .background(Color.white.opacity(0.7))

            Rectangle().fill(Color.black).frame(height: 1)
            Color.clear.frame(maxHeight: .infinity)
        }
        .overlay(Rectangle().stroke(Color.black, lineWidth: 1.5))
    }
}

struct LineBody: View {
    let arrow: Bool
    let dashed: Bool

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Path { path in
                    let y = geo.size.height / 2
                    let endX = arrow ? max(0, geo.size.width - 14) : geo.size.width
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: endX, y: y))
                }
                .stroke(Color.black, style: StrokeStyle(
                    lineWidth: 2,
                    lineCap: .round,
                    dash: dashed ? [7, 4] : []
                ))

                if arrow {
                    Path { path in
                        let y = geo.size.height / 2
                        let x = geo.size.width
                        path.move(to: CGPoint(x: x, y: y))
                        path.addLine(to: CGPoint(x: x - 14, y: y - 7))
                        path.addLine(to: CGPoint(x: x - 14, y: y + 7))
                        path.closeSubpath()
                    }
                    .fill(Color.black)
                }
            }
        }
    }
}
