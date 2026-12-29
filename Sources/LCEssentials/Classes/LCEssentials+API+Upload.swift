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
#if os(iOS) || os(watchOS)

@available(iOS 13.0.0, *)
public extension API {

    /// Uploads a `multipart/form-data` body and decodes the JSON response.
    ///
    /// The body is serialised to a temporary file and streamed from disk, so a
    /// large file never becomes fully resident in memory. The temp file is
    /// always removed before returning, on success and on throw.
    ///
    /// - Parameters:
    ///   - url: The URL string. `{name}` placeholders are filled from `pathParams`.
    ///   - method: The HTTP method. Defaults to `.post`.
    ///   - form: The multipart body (see ``MultipartForm``).
    ///   - pathParams: Values substituted into `{name}` placeholders in `url`.
    ///   - headers: Custom headers, merged over the defaults (custom wins). The
    ///     `Content-Type` is always set to the multipart type.
    ///   - debug: Print request/response debug logs. Defaults to `true`.
    ///   - timeoutInterval: Request timeout in seconds. Defaults to `120`.
    ///   - networkServiceType: `URLRequest.NetworkServiceType`. Defaults to `.default`.
    /// - Returns: `T` decoded from the response body.
    /// - Throws: `URLError` for transport failures, an `NSError` carrying the HTTP
    ///   status for non-2xx responses, or `DecodingError` on a malformed body.
    func upload<T: Decodable & Sendable>(
        url: String,
        method: httpMethod = .post,
        form: MultipartForm,
        pathParams: [String: String] = [:],
        headers: [String: String] = [:],
        debug: Bool = true,
        timeoutInterval: TimeInterval = 120,
        networkServiceType: URLRequest.NetworkServiceType = .default
    ) async throws -> T {
        try await runUpload(url: url, method: method, form: form, pathParams: pathParams,
                            headers: headers, debug: debug, timeout: timeoutInterval,
                            serviceType: networkServiceType, progressDelegate: nil)
    }

    /// Multipart upload that reports progress.
    ///
    /// Same as ``upload(url:method:form:pathParams:headers:debug:timeoutInterval:networkServiceType:)``
    /// but calls `onProgress` with a fraction in `0.0...1.0` as bytes are sent,
    /// then `1.0` once the body has been fully transmitted.
    ///
    /// - Parameter onProgress: invoked on an arbitrary queue; hop to the main
    ///   actor yourself before touching UI.
    func upload<T: Decodable & Sendable>(
        url: String,
        method: httpMethod = .post,
        form: MultipartForm,
        pathParams: [String: String] = [:],
        headers: [String: String] = [:],
        debug: Bool = true,
        timeoutInterval: TimeInterval = 120,
        networkServiceType: URLRequest.NetworkServiceType = .default,
        onProgress: @escaping @Sendable (Double) -> Void
    ) async throws -> T {
        let result: T = try await runUpload(url: url, method: method, form: form,
                                            pathParams: pathParams, headers: headers, debug: debug,
                                            timeout: timeoutInterval, serviceType: networkServiceType,
                                            progressDelegate: UploadProgressDelegate(onProgress: onProgress))
        onProgress(1.0)
        return result
    }
}

// MARK: - Shared internals

@available(iOS 13.0.0, *)
extension API {

    private func runUpload<T: Decodable & Sendable>(
        url: String,
        method: httpMethod,
        form: MultipartForm,
        pathParams: [String: String],
        headers: [String: String],
        debug: Bool,
        timeout: TimeInterval,
        serviceType: URLRequest.NetworkServiceType,
        progressDelegate: UploadProgressDelegate?
    ) async throws -> T {
        let prepared = try buildUploadRequest(url: url, method: method, form: form,
                                              pathParams: pathParams, headers: headers,
                                              timeout: timeout, serviceType: serviceType)
        defer { try? FileManager.default.removeItem(at: prepared.bodyFile) }

        if debug { API.requestLOG(method: method, request: prepared.request) }
        let (session, mustInvalidate) = makeSession()
        defer { if mustInvalidate { session.finishTasksAndInvalidate() } }

        let (data, response) = try await session.upload(for: prepared.request,
                                                        fromFile: prepared.bodyFile,
                                                        delegate: progressDelegate)
        return try API.finishUpload(data: data, response: response,
                                    method: method, request: prepared.request, debug: debug)
    }

    private func buildUploadRequest(
        url: String,
        method: httpMethod,
        form: MultipartForm,
        pathParams: [String: String],
        headers: [String: String],
        timeout: TimeInterval,
        serviceType: URLRequest.NetworkServiceType
    ) throws -> (request: URLRequest, bodyFile: URL) {
        let resolvedURL = try makeURL(url, pathParams: pathParams)
        var request = buildRequest(url: resolvedURL, method: method, headers: headers,
                                   timeout: timeout, serviceType: serviceType)
        let serialized = try form.serialize()
        request.setValue(serialized.contentType, forHTTPHeaderField: "Content-Type")
        return (request, serialized.fileURL)
    }

    fileprivate static func finishUpload<T: Decodable & Sendable>(
        data: Data,
        response: URLResponse,
        method: httpMethod,
        request: URLRequest,
        debug: Bool
    ) throws -> T {
        let code = (response as? HTTPURLResponse)?.statusCode ?? LCEssentials.DEFAULT_ERROR_CODE
        switch classify(code: code, data: data, method: method, request: request, debug: debug) {
        case .success:
            return try decodeResponse(data)
        case .clientError, .otherError:
            throw friendlyError(code: code, data: data)
        }
    }
}

/// Forwards `URLSession` upload progress to a `@Sendable` closure. Immutable
/// after `init`, safe to hand to `URLSession` as a task delegate.
@available(iOS 13.0.0, *)
private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {

    private let onProgress: @Sendable (Double) -> Void

    init(onProgress: @escaping @Sendable (Double) -> Void) {
        self.onProgress = onProgress
        super.init()
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didSendBodyData bytesSent: Int64,
                    totalBytesSent: Int64,
                    totalBytesExpectedToSend: Int64) {
        guard totalBytesExpectedToSend > 0 else { return }
        let fraction = Double(totalBytesSent) / Double(totalBytesExpectedToSend)
        onProgress(min(max(fraction, 0), 1))
    }
}
#endif
