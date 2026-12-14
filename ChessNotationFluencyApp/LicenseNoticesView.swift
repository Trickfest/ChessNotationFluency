import SwiftUI

struct LicenseNoticesView: View {
    private let build = ApplicationBuildIdentity.current

    // Opt in per release, never point an unpublished build at a different revision.
    private let publishedSourceTag = "v2.0.0-b10"

    var body: some View {
        List {
            Section("Chess Notation Fluency \(build.canonicalDescription)") {
                Text("© 2026 Mark Harris. Chess Notation Fluency is available under the MIT License. Third-party materials retain their own terms.")
                source
                document("App, SwiftChessTools, OtterEmbedded and ArasanEmbedded · MIT", "MIT")
            }

            Section("Otter") {
                Text("OtterEmbedded 1.0.0 uses Peargent Labs’ Otter model and policy vocabulary to play by notation. Both are bundled for offline use.")
                document("Otter model and policy · MIT", "Otter-LICENSE")
                document("ONNX Runtime 1.24.2 · MIT", "ONNXRuntime-MIT")
                document("ONNX Runtime third-party notices", "ONNXRuntime-Notices")
                document("Additional runtime notices", "Runtime-Supplement")
                document("Eigen source information · MPL 2.0", "Eigen-SOURCE")
                if let url = URL(string: "https://github.com/eigen-mirror/eigen/tree/1d8b82b0740839c0de7f1242a3585e3390ff5f33") {
                    Link("Eigen source code", destination: url)
                }
            }

            Section("Arasan") {
                Text("ArasanEmbedded 1.8.0 provides optional position scores with Jon Dart’s Arasan engine and its bundled network.")
                document("Arasan engine and network · MIT", "Arasan")
                document("Fathom tablebase probing · MIT", "Fathom")
                Text("Selected Syzygy endgame tables by Ronald de Man, provided by the Lichess tablebase mirror.")
            }

            Section("Board and games") {
                document("SwiftChessTools 1.5.0, ChessKit, ChessboardKit and artwork", "SwiftChessTools")
                Text("The Lichess game scores and opening names, and Sashite Merida piece images, are available under CC0.")
                document("CC0 1.0 Universal", "CC0")
            }
        }
        .navigationTitle("Licenses & Source")
        .accessibilityIdentifier("license-notices")
    }

    @ViewBuilder
    private var source: some View {
        let tag = "v\(build.marketingVersion)-b\(build.buildNumber)"
        if tag == publishedSourceTag,
           let url = URL(string: "https://github.com/Trickfest/ChessNotationFluency/tree/\(tag)") {
            Link("Source for this build", destination: url)
                .accessibilityIdentifier("license-build-source")
        } else {
            Text("Private build. The source for this build hasn’t been published.")
                .accessibilityIdentifier("license-source-status")
                .foregroundStyle(.secondary)
        }
    }

    private func document(_ title: String, _ name: String) -> some View {
        NavigationLink {
            LicenseDocument(title: title, name: name)
        } label: {
            Text(verbatim: title)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("license-\(name)")
    }
}

private struct LicenseDocument: View {
    let title: String
    let name: String
    @State private var paragraphs: [String]?

    private var noticeURL: URL? {
        if name == "Otter-LICENSE" {
            guard let bundle = Bundle.main.url(forResource: "OtterEmbedded_OtterEmbedded", withExtension: "bundle") else { return nil }
            return Bundle(url: bundle)?.url(forResource: name, withExtension: "txt")
        }
        return Bundle.main.url(forResource: "CNF-\(name)", withExtension: "txt")
    }

    var body: some View {
        ScrollView {
            if let paragraphs {
                // The runtime notices span thousands of lines. Lay out only visible paragraphs.
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(paragraphs.indices, id: \.self) { index in
                        Text(verbatim: paragraphs[index])
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
                .padding()
                .frame(maxWidth: 760, alignment: .leading)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(title)
        .task {
            guard let url = noticeURL,
                  let text = try? String(contentsOf: url, encoding: .utf8) else {
                paragraphs = ["This notice couldn’t be opened."]
                return
            }
            paragraphs = text.components(separatedBy: "\n\n")
        }
    }
}
