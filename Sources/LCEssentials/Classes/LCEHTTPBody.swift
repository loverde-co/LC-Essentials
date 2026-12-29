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

/// A request payload plus the `Content-Type` it implies.
///
/// Adopt this to teach `API.request` a new body encoding without changing `API`.
public protocol HTTPBody: Sendable {
    /// - Returns: the encoded bytes and the `Content-Type` header value to send with them.
    func encoded() throws -> (data: Data, contentType: String)
}

// MARK: - JSON

/// JSON-encodes an `Encodable` payload.
public struct JSONBody<Payload: Encodable & Sendable>: HTTPBody {

    public let payload: Payload
    private let encoder: @Sendable () -> JSONEncoder

    /// - Parameters:
    ///   - payload: the value to encode.
    ///   - encoderProvider: builds the `JSONEncoder` to use. Defaults to a plain encoder.
    public init(_ payload: Payload,
                encoderProvider: @escaping @Sendable () -> JSONEncoder = { JSONEncoder() }) {
        self.payload = payload
        self.encoder = encoderProvider
    }

    public func encoded() throws -> (data: Data, contentType: String) {
        (try encoder().encode(payload), "application/json; charset=UTF-8")
    }
}

// MARK: - Form URL Encoded

/// `application/x-www-form-urlencoded` body. Every value is percent-escaped —
/// nothing is silently dropped for containing reserved characters.
public struct FormURLEncodedBody: HTTPBody {

    public let fields: [String: String]

    public init(_ fields: [String: String]) {
        self.fields = fields
    }

    public func encoded() throws -> (data: Data, contentType: String) {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")   // RFC 3986 unreserved

        let pairs: [String] = fields.map { key, value in
            let k = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let v = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
            return "\(k)=\(v)"
        }
        let body = Data(pairs.joined(separator: "&").utf8)
        return (body, "application/x-www-form-urlencoded; charset=UTF-8")
    }
}

// MARK: - Raw

/// A pre-encoded body with an explicit content type.
public struct RawBody: HTTPBody {

    public let data: Data
    public let contentType: String

    public init(data: Data, contentType: String) {
        self.data = data
        self.contentType = contentType
    }

    public func encoded() throws -> (data: Data, contentType: String) {
        (data, contentType)
    }
}

// MARK: - Factories

/// JSON body from any `Encodable & Sendable` value.
public func jsonBody<T: Encodable & Sendable>(_ value: T) -> JSONBody<T> {
    JSONBody(value)
}

/// Form-url-encoded body from a string dictionary.
public func formBody(_ fields: [String: String]) -> FormURLEncodedBody {
    FormURLEncodedBody(fields)
}

public extension HTTPBody where Self == FormURLEncodedBody {
    /// Call-site sugar for `request(body: .form([...]))`.
    static func form(_ fields: [String: String]) -> FormURLEncodedBody {
        FormURLEncodedBody(fields)
    }
}
