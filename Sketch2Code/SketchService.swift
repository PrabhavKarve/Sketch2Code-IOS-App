//
//  SketchService.swift
//  Sketch2Code
//

import Foundation

struct SketchService {
    let baseURL: String

    struct RunResponse: Decodable {
        let run_id: String
    }

    enum ServiceError: LocalizedError {
        case invalidURL
        case badStatus(Int)

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "Invalid server URL"
            case .badStatus(let code): return "Server returned status \(code)"
            }
        }
    }

    func upload(imageData: Data) async throws -> String {
        guard let url = URL(string: trimmed(baseURL) + "/run") else {
            throw ServiceError.invalidURL
        }

        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        let lineBreak = "\r\n"
        body.append("--\(boundary)\(lineBreak)".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"image\"; filename=\"diagram.png\"\(lineBreak)".data(using: .utf8)!)
        body.append("Content-Type: image/png\(lineBreak)\(lineBreak)".data(using: .utf8)!)
        body.append(imageData)
        body.append("\(lineBreak)--\(boundary)--\(lineBreak)".data(using: .utf8)!)
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 {
            throw ServiceError.badStatus(http.statusCode)
        }
        return try JSONDecoder().decode(RunResponse.self, from: data).run_id
    }

    func stream(runID: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    guard let url = URL(string: trimmed(baseURL) + "/stream/" + runID) else {
                        continuation.finish(throwing: ServiceError.invalidURL)
                        return
                    }
                    var request = URLRequest(url: url)
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
                    request.timeoutInterval = 3600

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                        continuation.finish(throwing: ServiceError.badStatus(http.statusCode))
                        return
                    }

                    for try await line in bytes.lines {
                        try Task.checkCancellation()
                        guard line.hasPrefix("data: ") else { continue }
                        let raw = String(line.dropFirst(6))
                        if raw == "__DONE__" {
                            continuation.finish()
                            return
                        }
                        let unescaped = raw.replacingOccurrences(of: "\\n", with: "\n")
                        continuation.yield(unescaped)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    private func trimmed(_ url: String) -> String {
        var s = url.trimmingCharacters(in: .whitespacesAndNewlines)
        while s.hasSuffix("/") { s.removeLast() }
        return s
    }
}
