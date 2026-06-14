//
//  HistoryView.swift
//  Sketch2Code
//

import SwiftUI
import UIKit

struct HistoryView: View {
    let store: HistoryStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if store.items.isEmpty {
                    ContentUnavailableView(
                        "No history yet",
                        systemImage: "photo.on.rectangle",
                        description: Text("Sketches you send are saved here. The 2 most recent are kept.")
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(store.items) { item in
                                HistoryCard(item: item)
                            }
                        }
                        .padding()
                    }
                    .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !store.items.isEmpty {
                        Button("Clear", role: .destructive) {
                            store.clearAll()
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}

private struct HistoryCard: View {
    let item: HistoryStore.Item

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let image = UIImage(contentsOfFile: item.url.path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.quaternary)
                    .frame(height: 160)
                    .overlay(Text("Image unavailable").foregroundStyle(.secondary))
            }
            HStack {
                Image(systemName: "clock")
                    .foregroundStyle(.secondary)
                Text(item.date, style: .date)
                Text(item.date, style: .time)
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}
