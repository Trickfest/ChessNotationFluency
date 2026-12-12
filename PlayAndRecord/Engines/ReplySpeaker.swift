import AVFAudio
import SwiftUI

@MainActor
protocol ReplySpeaking: AnyObject {
    func speak(_ phrase: String)
    func stop()
}

@MainActor
final class ReplySpeaker: ReplySpeaking {
    private var synthesizer: AVSpeechSynthesizer?

    func speak(_ phrase: String) {
        stop()
        #if os(iOS)
        let voiceOver = UIAccessibility.isVoiceOverRunning
        #else
        let voiceOver = NSWorkspace.shared.isVoiceOverEnabled
        #endif
        if voiceOver {
            AccessibilityNotification.Announcement(phrase).post()
            return
        }
        let speaker = synthesizer ?? AVSpeechSynthesizer()
        synthesizer = speaker
        let utterance = AVSpeechUtterance(string: phrase)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        speaker.speak(utterance)
    }

    func stop() {
        synthesizer?.stopSpeaking(at: .immediate)
    }
}
