import Accessibility
import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// VoiceOver presentation helpers for notation and automatic board playback.
enum SANAccessibility {
    private static let embeddedSANExpression = try? NSRegularExpression(
        pattern: #"(?<![A-Za-z0-9])(?:O-O-O|O-O|[KQRBN](?:[a-h]|[1-8]|[a-h][1-8])?x?[a-h][1-8]|[a-h](?:x[a-h])?[1-8](?:=[QRBN])?)[+#]?(?![A-Za-z0-9])"#
    )

    static func notation(_ san: String) -> Text {
        Text(attributedNotation(san))
    }

    static func text(markingSANIn value: String) -> Text {
        Text(attributedText(markingSANIn: value))
    }

    static func phrase(
        prefix: String,
        san: String,
        suffix: String = ""
    ) -> Text {
        Text(attributedPhrase(prefix: prefix, san: san, suffix: suffix))
    }

    static func attributedNotation(_ san: String) -> AttributedString {
        var notation = AttributedString(san)
        notation.accessibilitySpeechSpellsOutCharacters = true
        notation.accessibilitySpeechIncludesPunctuation = true
        return notation
    }

    static func attributedPhrase(
        prefix: String,
        san: String,
        suffix: String = ""
    ) -> AttributedString {
        var phrase = AttributedString(prefix)
        phrase.append(attributedNotation(san))
        phrase.append(AttributedString(suffix))
        return phrase
    }

    static func attributedText(markingSANIn value: String) -> AttributedString {
        guard let embeddedSANExpression else { return AttributedString(value) }

        let source = value as NSString
        let matches = embeddedSANExpression.matches(
            in: value,
            range: NSRange(location: 0, length: source.length)
        )
        guard !matches.isEmpty else { return AttributedString(value) }

        var result = AttributedString()
        var cursor = 0
        for match in matches {
            if match.range.location > cursor {
                result.append(
                    AttributedString(
                        source.substring(
                            with: NSRange(
                                location: cursor,
                                length: match.range.location - cursor
                            )
                        )
                    )
                )
            }
            result.append(attributedNotation(source.substring(with: match.range)))
            cursor = match.range.location + match.range.length
        }

        if cursor < source.length {
            result.append(
                AttributedString(
                    source.substring(
                        with: NSRange(location: cursor, length: source.length - cursor)
                    )
                )
            )
        }
        return result
    }

    #if canImport(UIKit)
    static func attributedUIKitValue(_ san: String) -> NSAttributedString? {
        guard !san.isEmpty else { return nil }
        return NSAttributedString(
            string: san,
            attributes: [
                .accessibilitySpeechSpellOut: true,
                .accessibilitySpeechPunctuation: true,
            ]
        )
    }
    #endif
}

struct TrainingMoveAccessibilityAnnouncement: Equatable, Identifiable {
    let id: UInt64
    let text: String
}
