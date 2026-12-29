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
#if canImport(Security)
import Security
#endif
#if canImport(UIKit)
import UIKit
#endif

/// Enumeration defining common HTTP methods.
public enum httpMethod: String {
    /// The POST method.
    case post = "POST"
    /// The GET method.
    case get = "GET"
    /// The PUT method.
    case put = "PUT"
    /// The PATCH method.
    case patch = "PATCH"
    /// The DELETE method.
    case delete = "DELETE"
}

/// Loverde Co.: API entry point for simple requests.
///
/// An `actor`, so callers are never forced onto the main thread. It performs
/// network requests with various configurations, handling different HTTP
/// methods, typed request bodies, multipart uploads, and certificate-based
/// authentication.
@available(iOS 13.0.0, *)
public actor API {

    /// Client-certificate data (`.p12`) for mutual-TLS, if configured.
    private var certData: Data?
    /// Password for `certData`, if any.
    private var certPassword: String?

    /// Session configuration used to build `URLSession`s. `nil` in production
    /// (the shared session / a dedicated cert session is used); injected by
    /// tests to register a stub `URLProtocol`.
    private let sessionConfiguration: URLSessionConfiguration?

    /// The default error used when an unexpected issue occurs during a request.
    nonisolated static var defaultError: NSError {
        NSError.createErrorWith(code: LCEssentials.DEFAULT_ERROR_CODE,
                                description: LCEssentials.DEFAULT_ERROR_MSG,
                                reasonForError: LCEssentials.DEFAULT_ERROR_MSG)
    }

    /// The delay in seconds before retrying a persistent connection request.
    public private(set) var persistConnectionDelay: Double = 3

    /// Default HTTP headers for requests.
    ///
    /// By default, it includes "Accept", "Content-Type", and "Accept-Encoding" headers.
    nonisolated let defaultHeaders: [String: String] = ["Accept": "application/json",
                                                        "Content-Type": "application/json; charset=UTF-8",
                                                        "Accept-Encoding": "gzip"]

    /// The shared singleton instance of `API`.
    public static let shared = API()

    private init() {
        self.sessionConfiguration = nil
    }

    /// Test-only. Builds an isolated instance whose `URLSession`s use
    /// `configuration` — register a stub `URLProtocol` on it. Never call from
    /// production code; `shared` state is untouched.
    init(testConfiguration configuration: URLSessionConfiguration) {
        self.sessionConfiguration = configuration
    }

    /// `true` when a client certificate has been supplied via ``setupCertification(certData:password:)``.
    var hasClientCertificateConfigured: Bool { certData != nil }

    /// Overrides ``persistConnectionDelay``.
    public func setPersistConnectionDelay(_ seconds: Double) {
        persistConnectionDelay = seconds
    }
    
    /// Maximum number of extra attempts made when `persistConnection` is set and
    /// the server keeps returning a 4xx. Bounds what was previously an unbounded
    /// recursion on a permanent client error.
    public static let maxPersistRetries = 3

    /// Performs an asynchronous network request and decodes the JSON response.
    ///
    /// - Parameters:
    ///   - url: The URL string. `{name}` placeholders are filled from `pathParams`.
    ///   - method: The HTTP method (`.get`, `.post`, `.put`, `.delete`, `.patch`).
    ///   - body: Optional typed request body (``JSONBody``, ``FormURLEncodedBody``,
    ///     ``RawBody``, or any ``HTTPBody``). Its `Content-Type` and
    ///     `Content-Length` are set automatically.
    ///   - pathParams: Values substituted into `{name}` placeholders in `url`.
    ///   - headers: Custom headers, merged over the defaults (custom wins).
    ///   - debug: Print request/response debug logs. Defaults to `true`.
    ///   - timeoutInterval: Request timeout in seconds. Defaults to `30`.
    ///   - networkServiceType: `URLRequest.NetworkServiceType`. Defaults to `.default`.
    ///   - persistConnection: Retry (bounded by ``maxPersistRetries``) on a 4xx.
    /// - Returns: `T` decoded from the response body, or the raw string when `T == String`.
    /// - Throws: `URLError` for transport failures, an `NSError` carrying the HTTP
    ///   status for non-2xx responses, or `DecodingError` on a malformed body.
    public func request<T: Decodable & Sendable>(
        url: String,
        method: httpMethod,
        body: (any HTTPBody)? = nil,
        pathParams: [String: String] = [:],
        headers: [String: String] = [:],
        debug: Bool = true,
        timeoutInterval: TimeInterval = 30,
        networkServiceType: URLRequest.NetworkServiceType = .default,
        persistConnection: Bool = false
    ) async throws -> T {
        let resolvedURL = try makeURL(url, pathParams: pathParams)
        var urlRequest = buildRequest(url: resolvedURL, method: method, headers: headers,
                                      timeout: timeoutInterval, serviceType: networkServiceType)
        if let body {
            try Self.attach(body: body, to: &urlRequest)
        }
        return try await send(urlRequest, method: method, debug: debug,
                              persistConnection: persistConnection, retriesLeft: Self.maxPersistRetries)
    }

    /// Sends a fully-built request, handles the response, and applies bounded
    /// `persistConnection` retries.
    private func send<T: Decodable & Sendable>(
        _ urlRequest: URLRequest,
        method: httpMethod,
        debug: Bool,
        persistConnection: Bool,
        retriesLeft: Int
    ) async throws -> T {
        if debug { API.requestLOG(method: method, request: urlRequest) }

        let (session, mustInvalidate) = makeSession()
        defer { if mustInvalidate { session.finishTasksAndInvalidate() } }

        let (data, response) = try await session.data(for: urlRequest)
        let code = (response as? HTTPURLResponse)?.statusCode ?? LCEssentials.DEFAULT_ERROR_CODE

        switch Self.classify(code: code, data: data, method: method, request: urlRequest, debug: debug) {
        case .success:
            return try Self.decodeResponse(data)
        case .clientError where persistConnection && retriesLeft > 0:
            printError(title: "INTERNET CONNECTION ERROR", msg: "WILL PERSIST (\(retriesLeft) left)")
            return try await send(urlRequest, method: method, debug: debug,
                                  persistConnection: persistConnection, retriesLeft: retriesLeft - 1)
        case .clientError, .otherError:
            throw Self.friendlyError(code: code, data: data)
        }
    }

    // MARK: - Request building

    func makeURL(_ template: String, pathParams: [String: String]) throws -> URL {
        guard let url = URL(string: template.replaceURL(pathParams)) else { throw API.defaultError }
        return url
    }

    func buildRequest(url: URL,
                              method: httpMethod,
                              headers: [String: String],
                              timeout: TimeInterval,
                              serviceType: URLRequest.NetworkServiceType) -> URLRequest {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.httpMethod = method.rawValue
        request.timeoutInterval = timeout
        request.networkServiceType = serviceType
        defaultHeaders.merging(headers) { _, custom in custom }
            .forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        return request
    }

    /// Sets the body plus its `Content-Type` and `Content-Length`. The body's own
    /// content type wins over any set through `headers`.
    private static func attach(body: any HTTPBody, to request: inout URLRequest) throws {
        let (data, contentType) = try body.encoded()
        request.httpBody = data
        request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        request.setValue("\(data.count)", forHTTPHeaderField: "Content-Length")
    }

    // MARK: - Response handling

    enum ResponseDisposition { case success, clientError, otherError }

    static func classify(code: Int, data: Data, method: httpMethod,
                                 request: URLRequest, debug: Bool) -> ResponseDisposition {
        let error = (200..<300).contains(code) ? nil : URLError(URLError.Code(rawValue: code))
        if debug {
            API.responseLOG(method: method, request: request, data: data, statusCode: code, error: error)
        }
        switch code {
        case 200..<300: return .success
        case 400..<500: return .clientError
        default:        return .otherError
        }
    }

    static func decodeResponse<T: Decodable & Sendable>(_ data: Data) throws -> T {
        if T.self == String.self, let string = String(data: data, encoding: .utf8) as? T {
            return string
        }
        do {
            return try JSONDecoder.decode(data: data)
        } catch {
            printError(title: "JSONDecoder", msg: error.localizedDescription)
            throw error
        }
    }

    static func friendlyError(code: Int, data: Data) -> NSError {
        let urlError = URLError(URLError.Code(rawValue: code))
        return NSError.createErrorWith(code: code,
                                       description: urlError.localizedDescription,
                                       reasonForError: data.prettyJson ?? "")
    }

    /// Sets up client certificate data and an optional password for authentication.
    ///
    /// - Parameters:
    ///   - certData: The `Data` representation of the client certificate (e.g., a .p12 file).
    ///   - password: The password for the certificate, if required. Defaults to an empty string.
    public func setupCertification(certData: Data, password: String = "") {
        self.certData = certData
        self.certPassword = password
    }

    /// Builds the `URLSession` for one request.
    ///
    /// - A test configuration (if injected) always wins, carrying the cert
    ///   delegate when one is configured.
    /// - Otherwise a dedicated, delegate-backed session is created only when a
    ///   client certificate is configured, and must be invalidated afterwards.
    /// - The common no-cert case reuses `URLSession.shared`.
    ///
    /// - Returns: the session and whether the caller must invalidate it.
    func makeSession() -> (session: URLSession, mustInvalidate: Bool) {
        #if canImport(Security)
        let delegate: URLSessionDelegateHandler? = certData != nil
            ? URLSessionDelegateHandler(certData: certData, password: certPassword)
            : nil
        #else
        let delegate: URLSessionDelegate? = nil
        #endif

        if let configuration = sessionConfiguration {
            return (URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil), true)
        }
        if delegate != nil {
            return (URLSession(configuration: .default, delegate: delegate, delegateQueue: nil), true)
        }
        return (URLSession.shared, false)
    }

}

#if canImport(Security)
/// A custom `URLSessionDelegate` handler for managing URL session challenges,
/// particularly for client and server trust authentication.
///
/// Immutable after `init`, so it is safe to hand to `URLSession` and have its
/// challenge callback invoked on any thread. The auth logic touches only the
/// Security framework, which is thread-safe.
@available(iOS 13.0.0, *)
private final class URLSessionDelegateHandler: NSObject, URLSessionDelegate, @unchecked Sendable {

    private let certData: Data?
    private let certPass: String?

    /// Initializes a new `URLSessionDelegateHandler` instance.
    ///
    /// - Parameters:
    ///   - certData: Optional `Data` for the client certificate.
    ///   - password: Optional password for the client certificate.
    init(certData: Data? = nil, password: String? = nil) {
        self.certData = certData
        self.certPass = password
        super.init()
    }

    /// Handles URL session authentication challenges.
    ///
    /// This method is responsible for providing client certificates for client certificate
    /// authentication and validating server trust for server authentication.
    ///
    /// - Parameters:
    ///   - session: The URL session that issued the challenge.
    ///   - challenge: The authentication challenge.
    /// - Returns: A tuple containing the disposition for the challenge and the credential to use.
    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodClientCertificate {
            // Load the client certificate
            guard let identity = getIdentity() else {
                return (URLSession.AuthChallengeDisposition.performDefaultHandling, nil)
            }

            // Create the URLCredential with the identity
            let credential = URLCredential(identity: identity, certificates: nil, persistence: .forSession)
            return (URLSession.AuthChallengeDisposition.useCredential, credential)
        } else if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust {
            // Validate the server certificate
            if let serverTrust = challenge.protectionSpace.serverTrust {
                let serverCredential = URLCredential(trust: serverTrust)
                return (URLSession.AuthChallengeDisposition.useCredential, serverCredential)
            } else {
                return (URLSession.AuthChallengeDisposition.cancelAuthenticationChallenge, nil)
            }
        } else {
            return (URLSession.AuthChallengeDisposition.performDefaultHandling, nil)
        }
    }
    
    /// Retrieves the `SecIdentity` from the provided certificate data and password.
    ///
    /// - Returns: A `SecIdentity` object if the certificate is successfully imported, otherwise `nil`.
    private func getIdentity() -> SecIdentity? {
        guard let certData = self.certData else { return nil }
        // Specify the password used when exporting the .p12
        let options: [String: Any] = [kSecImportExportPassphrase as String: self.certPass ?? ""]
        var items: CFArray?

        // Import the .p12 certificate to get the identity
        let status = SecPKCS12Import(certData as CFData, options as CFDictionary, &items)

        guard status == errSecSuccess,
              let items,
              CFArrayGetCount(items) > 0,
              let itemPtr = CFArrayGetValueAtIndex(items, 0) else {
            printError(title: "Certificate", msg: "Failed to import client identity from .p12 (status: \(status))")
            return nil
        }

        // Read the identity straight out of the CF result via typed `Unmanaged`
        // bridging — no `as!`. `SecPKCS12Import` boxes a CoreFoundation ref that
        // Swift will not let us downcast without a force operation.
        let itemDict = Unmanaged<CFDictionary>.fromOpaque(itemPtr).takeUnretainedValue()
        let identityKey = Unmanaged.passUnretained(kSecImportItemIdentity).toOpaque()
        guard let identityPtr = CFDictionaryGetValue(itemDict, identityKey) else {
            printError(title: "Certificate", msg: "Imported .p12 contained no client identity")
            return nil
        }
        let identity = Unmanaged<SecIdentity>.fromOpaque(identityPtr).takeUnretainedValue()
        guard CFGetTypeID(identity) == SecIdentityGetTypeID() else {
            printError(title: "Certificate", msg: "Imported .p12 entry is not a SecIdentity")
            return nil
        }
        return identity
    }
    
    /// Checks if the provided data is a valid PKCS#12 (P12) certificate with the given password.
    ///
    /// - Parameters:
    ///   - data: The `Data` representation of the certificate.
    ///   - password: The password for the certificate.
    /// - Returns: `true` if the data is a valid P12 certificate with the given password, otherwise `false`.
    private func isPKCS12(data: Data, password: String) -> Bool {
        let options: [String: Any] = [kSecImportExportPassphrase as String: password]
        
        var items: CFArray?
        let status = SecPKCS12Import(data as CFData, options as CFDictionary, &items)
        
        return status == errSecSuccess
    }
}
#endif

extension Error {
    /// Returns the status code of the error, if available.
    public var statusCode: Int {
        get{
            return self._code
        }
    }
}

#endif
