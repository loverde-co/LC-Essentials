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

enum Base64LogTruncation {
    static let lineWidth = 76
    static let maxLines = 3
    static let placeholder = "... too big to show ..."
    static let pattern = "\"((?:data:[A-Za-z0-9.+-]+\\\\?/[A-Za-z0-9.+-]+;base64,)?[A-Za-z0-9+/=\\\\]+)\""
}

extension String {

    var truncatedBase64ForLog: String {
        guard let regex = try? NSRegularExpression(pattern: Base64LogTruncation.pattern) else { return self }
        let limit = Base64LogTruncation.lineWidth * Base64LogTruncation.maxLines
        var result = self as NSString
        let matches = regex.matches(in: self, range: NSRange(location: 0, length: result.length))
        for match in matches.reversed() {
            let content = result.substring(with: match.range(at: 1))
            guard content.utf16.count > limit else { continue }
            let head = content.prefix(Base64LogTruncation.lineWidth)
            let tail = content.suffix(Base64LogTruncation.lineWidth)
            let replacement = "\"\(head)\n\(Base64LogTruncation.placeholder)\n\(tail)\""
            result = result.replacingCharacters(in: match.range, with: replacement) as NSString
        }
        return result as String
    }
}
