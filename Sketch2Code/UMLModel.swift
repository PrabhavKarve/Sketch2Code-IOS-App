//
//  UMLModel.swift
//  Sketch2Code
//

import SwiftUI
import Observation

enum UMLKind: Hashable, CaseIterable {
    case classBox
    case interfaceBox
    case enumBox
    case lineSolid
    case lineSolidArrow
    case lineDotted
    case lineDottedArrow

    var defaultSize: CGSize {
        switch self {
        case .classBox: return CGSize(width: 200, height: 200)
        case .interfaceBox: return CGSize(width: 200, height: 170)
        case .enumBox: return CGSize(width: 200, height: 170)
        case .lineSolid, .lineSolidArrow, .lineDotted, .lineDottedArrow:
            return CGSize(width: 200, height: 30)
        }
    }

    var titleBarHeight: CGFloat {
        switch self {
        case .classBox: return 42
        case .interfaceBox, .enumBox: return 54
        default: return 0
        }
    }

    var isLine: Bool {
        switch self {
        case .lineSolid, .lineSolidArrow, .lineDotted, .lineDottedArrow: return true
        default: return false
        }
    }

    var displayLabel: String {
        switch self {
        case .classBox: return "Class"
        case .interfaceBox: return "Interface"
        case .enumBox: return "Enum"
        case .lineSolid: return "Line"
        case .lineSolidArrow: return "Arrow"
        case .lineDotted: return "Dashed"
        case .lineDottedArrow: return "Dash→"
        }
    }
}

struct UMLElement: Identifiable, Hashable {
    let id: UUID = UUID()
    var kind: UMLKind
    var title: String = ""
    var position: CGPoint
    var size: CGSize
    var rotation: Angle = .zero
    /// Class boxes only: fraction of the body area used by the upper sub-body (attributes). 0…1.
    var body1Ratio: CGFloat = 0.5
}

@Observable
final class UMLStore {
    var elements: [UMLElement] = []
    private var history: [[UMLElement]] = []
    private let maxHistory: Int = 50
    private var addCount: Int = 0

    var canUndo: Bool { !history.isEmpty }

    /// Push the current state onto the undo stack. Call this BEFORE any user-initiated mutation.
    func beginEdit() {
        history.append(elements)
        if history.count > maxHistory {
            history.removeFirst()
        }
    }

    func undo() {
        guard let last = history.popLast() else { return }
        elements = last
    }

    func add(_ kind: UMLKind, at point: CGPoint) {
        beginEdit()
        let offset = CGFloat(addCount % 6) * 18 - 45
        let pos = CGPoint(x: point.x + offset, y: point.y + offset)
        elements.append(UMLElement(
            kind: kind,
            position: pos,
            size: kind.defaultSize
        ))
        addCount += 1
    }

    func remove(id: UUID) {
        beginEdit()
        elements.removeAll { $0.id == id }
    }

    func clear() {
        beginEdit()
        elements.removeAll()
    }
}
