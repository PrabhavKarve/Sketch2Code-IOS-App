//
//  HistoryStore.swift
//  Sketch2Code
//

import Foundation
import Observation

@Observable
final class HistoryStore {
    struct Item: Identifiable, Hashable {
        let id: String
        let url: URL
        let date: Date
    }

    private let limit: Int = 2
    private let directoryURL: URL

    private(set) var items: [Item] = []

    init(limit: Int = 2) {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        directoryURL = docs.appendingPathComponent("history", isDirectory: true)
        try? FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        refresh()
    }

    func add(imageData: Data) {
        let stamp = Int(Date().timeIntervalSince1970 * 1000)
        let url = directoryURL.appendingPathComponent("sketch-\(stamp).png")
        try? imageData.write(to: url, options: .atomic)
        refresh()
    }

    func clearAll() {
        for item in items {
            try? FileManager.default.removeItem(at: item.url)
        }
        refresh()
    }

    private func refresh() {
        let keys: [URLResourceKey] = [.contentModificationDateKey]
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: keys
        )) ?? []

        let mapped: [Item] = files.compactMap { url in
            guard url.pathExtension.lowercased() == "png" else { return nil }
            let date = (try? url.resourceValues(forKeys: Set(keys)).contentModificationDate) ?? .distantPast
            return Item(id: url.lastPathComponent, url: url, date: date)
        }.sorted { $0.date > $1.date }

        for old in mapped.dropFirst(limit) {
            try? FileManager.default.removeItem(at: old.url)
        }
        items = Array(mapped.prefix(limit))
    }
}
