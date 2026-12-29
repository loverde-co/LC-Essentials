import Foundation
import LCEssentials

/// Protocol seam for DI, mirroring `FeatureControlEvaluating`.
public protocol FeatureControlNotifying: Sendable {
    func list(status: FeatureControlNotificationStatus, limit: Int, cursor: String?) async throws
        -> (items: [FeatureControlNotification], nextCursor: String?)
    func markRead(id: String) async throws
    func markAllRead() async throws
}

/// JWT-only — the OpenAPI fragment declares `security: [bearerAuth]` for every
/// notifications route, no module-token alternative. Configure `configuration.auth`
/// with `FeatureControlBearerAuth`; anything else gets a `401` from the server,
/// surfaced as `FeatureControlError.unauthorized`.
public actor FeatureControlNotificationsClient: FeatureControlNotifying {
    private let configuration: FeatureControlConfiguration
    private let api: API

    public init(configuration: FeatureControlConfiguration, api: API = .shared) {
        self.configuration = configuration
        self.api = api
    }

    public func list(status: FeatureControlNotificationStatus = .all, limit: Int = 20, cursor: String? = nil) async throws
        -> (items: [FeatureControlNotification], nextCursor: String?) {
        var headers: [String: String] = [:]
        await configuration.auth.authorize(&headers)

        var query = "?status=\(status.rawValue)&limit=\(limit)"
        if let cursor, let encodedCursor = cursor.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            query += "&cursor=\(encodedCursor)"
        }
        do {
            let envelope: FeatureControlNotificationListEnvelope = try await api.request(
                url: configuration.baseURL + configuration.notificationsPath + query,
                method: .get,
                headers: headers,
                debug: false,
                timeoutInterval: configuration.requestTimeout
            )
            guard !envelope.error else {
                throw FeatureControlError.server(code: "UNKNOWN", status: 200)
            }
            return (envelope.result.items, envelope.result.nextCursor)
        } catch let error as FeatureControlError {
            throw error
        } catch {
            throw FeatureControlErrorMapper.map(error)
        }
    }

    public func markRead(id: String) async throws {
        var headers: [String: String] = [:]
        await configuration.auth.authorize(&headers)

        let encodedId = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
        do {
            let _: String = try await api.request(
                url: configuration.baseURL + configuration.notificationsPath + "/\(encodedId)/read",
                method: .post,
                headers: headers,
                debug: false,
                timeoutInterval: configuration.requestTimeout
            )
        } catch {
            throw FeatureControlErrorMapper.map(error)
        }
    }

    public func markAllRead() async throws {
        var headers: [String: String] = [:]
        await configuration.auth.authorize(&headers)

        do {
            let _: String = try await api.request(
                url: configuration.baseURL + configuration.notificationsPath + "/read-all",
                method: .post,
                headers: headers,
                debug: false,
                timeoutInterval: configuration.requestTimeout
            )
        } catch {
            throw FeatureControlErrorMapper.map(error)
        }
    }
}
