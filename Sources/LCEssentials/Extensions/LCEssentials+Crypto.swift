//  
// Copyright (c) 2025 Loverde Co.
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
//import CryptoKit
//
//struct AESUtils {
//    
//    // MARK: - Métodos Existente (AES Key Generation)
//    static func generateAESKeyFrom(_ characters: String) -> String {
//        let binaryData = Data(characters.utf8)
//        let hexString = binaryData.map { String(format: "%02hhx", $0) }.joined()
//        return Data(hexString.utf8).base64EncodedString()
//    }
//    
//    static func degenerateAESKeyFrom(_ base64Encoded: String) -> String? {
//        guard let debaseData = Data(base64Encoded: base64Encoded),
//              let hexString = String(data: debaseData, encoding: .utf8) else {
//            return nil
//        }
//        var binaryData = Data()
//        for i in stride(from: 0, to: hexString.count, by: 2) {
//            let start = hexString.index(hexString.startIndex, offsetBy: i)
//            let end = hexString.index(start, offsetBy: 2, limitedBy: hexString.endIndex) ?? hexString.endIndex
//            let byteString = String(hexString[start..<end])
//            if let byte = UInt8(byteString, radix: 16) {
//                binaryData.append(byte)
//            }
//        }
//        return String(data: binaryData, encoding: .utf8)
//    }
//    
//    // MARK: - Métodos OTP (Novos)
//    static func generateOTPEncodedKey(from originalBase64: String) -> String? {
//        guard let originalData = originalBase64.data(using: .utf8) else { return nil }
//        
//        // Gera um pad (OTP) aleatório do mesmo tamanho que originalData
//        var pad = Data(count: originalData.count)
//        let result = pad.withUnsafeMutableBytes {
//            SecRandomCopyBytes(kSecRandomDefault, originalData.count, $0.baseAddress!)
//        }
//        guard result == errSecSuccess else { return nil }
//        
//        // Aplica XOR entre originalData e pad
//        let xorResult = zip(originalData, pad).map { $0 ^ $1 }
//        
//        // Combina pad + xorResult e codifica em Base64
//        let combinedData = pad + Data(xorResult)
//        return combinedData.base64EncodedString()
//    }
//    
//    static func verifyOTPAndDecode(_ otpEncoded: String) -> String? {
//        guard let combinedData = Data(base64Encoded: otpEncoded) else { return nil }
//        
//        // Divide pad e xorResult (metade para cada)
//        let halfLength = combinedData.count / 2
//        guard halfLength > 0 else { return nil }
//        
//        let pad = combinedData[0..<halfLength]
//        let xorResult = combinedData[halfLength..<combinedData.count]
//        
//        // Aplica XOR novamente para obter o original
//        let originalData = zip(pad, xorResult).map { $0 ^ $1 }
//        
//        return String(data: Data(originalData), encoding: .utf8)
//    }
//}



//// 1. Gera a chave AES original (como exemplo)
//let originalKey = "chave_secreta"
//let base64Original = AESUtils.generateAESKeyFrom(originalKey) // "NjEyMzQ1Njc4OQ=="
//
//// 2. Gera a versão OTP (diferente a cada execução)
//if let otpEncoded = AESUtils.generateOTPEncodedKey(from: base64Original) {
//    print("OTP Encoded (Swift): \(otpEncoded)") // Ex: "qKior6mqq6ytrq+vsLGys7S1tre4ubq7vL2+v8DBwsPExcY="
//    
//    // 3. Decodifica o OTP para obter o Base64 original
//    if let decodedBase64 = AESUtils.verifyOTPAndDecode(otpEncoded) {
//        print("Decoded Base64 (Swift): \(decodedBase64)") // Deve ser igual a base64Original
//        
//        // 4. Degenera a chave original
//        if let originalKeyDecoded = AESUtils.degenerateAESKeyFrom(decodedBase64) {
//            print("Chave Original Recuperada (Swift): \(originalKeyDecoded)") // "chave_secreta"
//        }
//    }
//}
