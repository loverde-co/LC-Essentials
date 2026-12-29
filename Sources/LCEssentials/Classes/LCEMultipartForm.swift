//
// Copyright (c) 2020 Loverde Co.
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.


import Foundation

/// A `multipart/form-data` body builder.
///
/// Text fields and small in-memory blobs are held as `Data`; on-disk files are
/// referenced by `URL` and streamed straight into the serialised body, so a
/// large upload never becomes fully resident in memory.
public struct MultipartForm: Sendable {

    /// Where a part's content comes from.
    public enum Source: Sendable {
        case data(Data)
        case file(URL)
    }

    struct Part: Sendable {
        let name: String
        let filename: String?
        let mimeType: String?
        let source: Source
        /// `true` → plain form field: no `filename` / `Content-Type` header lines.
        let isField: Bool
    }

    /// Error thrown while serialising the body.
    public enum SerializationError: Error {
        case cannotCreateTempFile(URL)
        case cannotOpenOutput(URL)
        case cannotOpenInput(URL)
        case writeFailed(underlying: Error?)
        case readFailed(URL)
    }

    private(set) var parts: [Part] = []
    public let boundary: String

    private static let chunkSize = 64 * 1024
    private static let crlf = "\r\n"

    /// - Parameter boundary: multipart boundary token. Defaults to a random value.
    public init(boundary: String = "LCEssentials-\(UUID().uuidString)") {
        self.boundary = boundary
    }

    // MARK: - Building

    /// Appends a plain text field.
    public mutating func field(_ name: String, _ value: String) {
        parts.append(Part(name: name, filename: nil, mimeType: nil,
                          source: .data(Data(value.utf8)), isField: true))
    }

    /// Appends an in-memory file part.
    public mutating func file(_ name: String, data: Data, filename: String, mime: String? = nil) {
        parts.append(Part(name: name, filename: filename,
                          mimeType: mime ?? Self.mimeType(for: filename),
                          source: .data(data), isField: false))
    }

    /// Appends an on-disk file part. The file is streamed at serialisation time.
    public mutating func file(_ name: String, url: URL, filename: String? = nil, mime: String? = nil) {
        let resolvedName = filename ?? url.lastPathComponent
        parts.append(Part(name: name, filename: resolvedName,
                          mimeType: mime ?? Self.mimeType(for: resolvedName),
                          source: .file(url), isField: false))
    }

    // MARK: - Serialisation

    /// Writes the whole body to a temporary file.
    ///
    /// - Returns: the temp file URL (caller must delete it once the upload
    ///   finishes) and the `multipart/form-data; boundary=…` content type.
    public func serialize() throws -> (fileURL: URL, contentType: String) {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("lce-multipart-\(UUID().uuidString).tmp")

        guard FileManager.default.createFile(atPath: fileURL.path, contents: nil) else {
            throw SerializationError.cannotCreateTempFile(fileURL)
        }
        guard let output = OutputStream(url: fileURL, append: false) else {
            throw SerializationError.cannotOpenOutput(fileURL)
        }
        output.open()
        defer { output.close() }

        for part in parts {
            try write(Data(header(for: part).utf8), to: output)
            switch part.source {
            case .data(let data):
                try write(data, to: output)
            case .file(let url):
                try stream(fileAt: url, to: output)
            }
            try write(Data(Self.crlf.utf8), to: output)
        }
        try write(Data("--\(boundary)--\(Self.crlf)".utf8), to: output)

        return (fileURL, "multipart/form-data; boundary=\(boundary)")
    }

    private func header(for part: Part) -> String {
        var header = "--\(boundary)\(Self.crlf)"
        header += "Content-Disposition: form-data; name=\"\(part.name)\""
        if let filename = part.filename, !part.isField {
            header += "; filename=\"\(filename)\""
        }
        header += Self.crlf
        if !part.isField, let mime = part.mimeType {
            header += "Content-Type: \(mime)\(Self.crlf)"
        }
        header += Self.crlf
        return header
    }

    private func write(_ data: Data, to output: OutputStream) throws {
        guard !data.isEmpty else { return }
        var bytesRemaining = data
        while !bytesRemaining.isEmpty {
            let written = bytesRemaining.withUnsafeBytes { raw -> Int in
                guard let base = raw.bindMemory(to: UInt8.self).baseAddress else { return -1 }
                return output.write(base, maxLength: bytesRemaining.count)
            }
            guard written > 0 else {
                throw SerializationError.writeFailed(underlying: output.streamError)
            }
            bytesRemaining.removeFirst(written)
        }
    }

    private func stream(fileAt url: URL, to output: OutputStream) throws {
        guard let input = InputStream(url: url) else {
            throw SerializationError.cannotOpenInput(url)
        }
        input.open()
        defer { input.close() }

        var buffer = [UInt8](repeating: 0, count: Self.chunkSize)
        while input.hasBytesAvailable {
            let read = input.read(&buffer, maxLength: buffer.count)
            if read == 0 { break }
            guard read > 0 else { throw SerializationError.readFailed(url) }
            try write(Data(buffer[0..<read]), to: output)
        }
    }

    // MARK: - MIME

    /// Best-effort MIME type from a file name's extension.
    /// Falls back to `application/octet-stream`.
    public static func mimeType(for path: String) -> String {
        let ext = (path as NSString).pathExtension.lowercased()
        return mimeTypes[ext] ?? "application/octet-stream"
    }

    private static let mimeTypes: [String: String] = [
        "jpg": "image/jpeg", "jpeg": "image/jpeg", "png": "image/png", "gif": "image/gif",
        "pdf": "application/pdf", "txt": "text/plain", "html": "text/html", "htm": "text/html",
        "json": "application/json", "xml": "application/xml", "zip": "application/zip",
        "mp3": "audio/mpeg", "mp4": "video/mp4", "mov": "video/quicktime",
        "doc": "application/msword",
        "docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        "xls": "application/vnd.ms-excel",
        "xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        "ppt": "application/vnd.ms-powerpoint",
        "pptx": "application/vnd.openxmlformats-officedocument.presentationml.presentation"
    ]
}
