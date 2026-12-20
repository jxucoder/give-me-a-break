import CryptoKit
import Foundation

/// Only the reviewed, self-contained scene can run. No arbitrary downloaded HTML.
enum CompanionTheme {
    static let digest = "19ca376074465dbbbe7d30c7d5552748d230bfaf83f4a51ea1a5c203bf0e38ef"
    static let byteCount = 34_147_456
    static let file = URL.applicationSupportDirectory
        .appending(path: "PrivateThemes/companions.html")

    static func verified(_ data: Data) -> Bool {
        data.count == byteCount && SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == digest
    }

    static func scene() -> Data? {
        #if APP_STORE
        return nil
        #else
        guard let data = try? Data(contentsOf: file), verified(data) else { return nil }
        return data
        #endif
    }

    #if !APP_STORE
    // A short-lived code contains the Workers subdomain, expiry and signature.
    static func request(code: String) throws -> URLRequest {
        let parts = code.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].wholeMatch(of: #/[a-z0-9-]{1,63}/#) != nil,
              parts[1].wholeMatch(of: #/[0-9]{10}/#) != nil,
              parts[2].wholeMatch(of: #/[a-f0-9]{64}/#) != nil,
              let url = URL(string: "https://give-me-a-break-themes.\(parts[0]).workers.dev/v1/companions")
        else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 60)
        request.setValue("Bearer \(parts[1]).\(parts[2])", forHTTPHeaderField: "Authorization")
        return request
    }

    private final class NoRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    static func install(code: String) async throws {
        let request = try request(code: code)
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        let (temp, response) = try await session.download(for: request, delegate: NoRedirects())
        defer { try? FileManager.default.removeItem(at: temp) }
        guard (response as? HTTPURLResponse)?.statusCode == 200,
              response.url == request.url,
              response.expectedContentLength == byteCount
        else { throw URLError(.badServerResponse) }
        let data = try Data(contentsOf: temp, options: .mappedIfSafe)
        guard verified(data) else { throw URLError(.cannotDecodeContentData) }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try data.write(to: file, options: .atomic)
    }
    #endif
}
