//
//  OutputView.swift
//  Sketch2Code
//

import SwiftUI

struct OutputView: View {
    let imageData: Data

    @AppStorage("serverURL") private var serverURL: String = ""
    @State private var lines: [String] = []
    @State private var status: Status = .running

    enum Status: Equatable {
        case running
        case done
        case error(String)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                            Text(line)
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(.green)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id(idx)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding()
                }
                .onChange(of: lines.count) { _, _ in
                    withAnimation(.easeOut(duration: 0.15)) {
                        proxy.scrollTo("bottom", anchor: .bottom)
                    }
                }
            }

            statusBar
        }
        .navigationTitle("Output")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(Color.black, for: .navigationBar)
        .task {
            await run()
        }
    }

    @ViewBuilder
    private var statusBar: some View {
        HStack(spacing: 10) {
            switch status {
            case .running:
                ProgressView().tint(.green)
                Text("Running…")
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(.green)
            case .done:
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Done")
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(.green)
            case .error(let msg):
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Text("Error: \(msg)")
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(.red)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.black.opacity(0.85))
    }

    private func run() async {
        lines = []
        status = .running
        let service = SketchService(baseURL: serverURL)
        do {
            let runID = try await service.upload(imageData: imageData)
            for try await line in service.stream(runID: runID) {
                lines.append(line)
            }
            status = .done
        } catch is CancellationError {
            // Navigated away; ignore.
        } catch {
            status = .error(error.localizedDescription)
        }
    }
}
