import Foundation

struct ApplicationBuildIdentity: Equatable, Sendable {
    struct DevelopmentIdentity: Equatable, Sendable {
        let generatedAt: Date
        let token: String

        var compactDescription: String {
            "\(generatedAt.formatted(date: .abbreviated, time: .standard)) · \(token)"
        }

        var fullDescription: String {
            "\(generatedAt.formatted(date: .abbreviated, time: .standard)) · \(token)"
        }
    }

    static let current = ApplicationBuildIdentity(bundle: .main)

    let marketingVersion: String
    let buildNumber: String
    let development: DevelopmentIdentity?

    var canonicalDescription: String {
        "\(marketingVersion) (\(buildNumber))"
    }

    init(bundle: Bundle) {
        marketingVersion = bundle.object(
            forInfoDictionaryKey: "CFBundleShortVersionString"
        ) as? String ?? "Unknown"
        buildNumber = bundle.object(
            forInfoDictionaryKey: "CFBundleVersion"
        ) as? String ?? "Unknown"
        development = Self.loadDevelopmentIdentity(from: bundle)
    }

    private static func loadDevelopmentIdentity(
        from bundle: Bundle
    ) -> DevelopmentIdentity? {
        guard
            let resourceURL = bundle.url(
                forResource: "DevelopmentBuildIdentity",
                withExtension: "plist"
            ),
            let data = try? Data(contentsOf: resourceURL),
            let payload = try? PropertyListDecoder().decode(
                DevelopmentIdentityPayload.self,
                from: data
            ),
            let generatedAt = ISO8601DateFormatter().date(from: payload.generatedAt),
            !payload.token.isEmpty
        else {
            return nil
        }

        return DevelopmentIdentity(
            generatedAt: generatedAt,
            token: payload.token
        )
    }
}

private struct DevelopmentIdentityPayload: Decodable {
    let generatedAt: String
    let token: String
}
