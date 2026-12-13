import SwiftUI

struct LicenseNoticesView: View {
    private let build = ApplicationBuildIdentity.current

    // Opt in per release, never point an unpublished build at a different revision.
    // The tag's release page must provide the complete source, not just GitHub's ZIP.
    private let publishedSourceTag: String? = nil

    var body: some View {
        List {
            Section("Chess Notation Fluency \(build.canonicalDescription)") {
                Text("© 2026 Mark Harris. You can modify and redistribute the 2.0 app under the GNU Affero General Public License, version 3 only. It comes without warranty, to the extent allowed by law.")
                source
                document("GNU Affero General Public License v3", "AGPL-3.0")
                document("1.x and SwiftChessTools · MIT", "MIT")
            }

            Section("Otter") {
                Text("OtterEmbedded 1.0.0 uses Peargent Labs’ Otter model and policy vocabulary to play by notation. Both are bundled for offline use.")
                document("Otter model and policy · MIT", "Otter-LICENSE")
                document("ONNX Runtime 1.24.2 · MIT", "ONNXRuntime-MIT")
                document("Microsoft Objective-C bindings · MIT", "ONNXBindings-MIT")
                document("ONNX Runtime third-party notices", "ONNXRuntime-Notices")
            }

            Section("Stockfish") {
                Text("© 2004–2026 The Stockfish developers. StockfishEmbedded 1.17.1 provides optional position scores under the GNU GPL v3. The engine is derived from Glaurung 2.1.")
                document("GNU General Public License v3", "GPL-3.0")
                document("Stockfish authors", "Stockfish-Authors")
                Text("The NNUE network is dedicated to the public domain under CC0. Stockfish credits Leela Chess Zero for training data under the Open Database License.")
                Link("Leela Chess Zero training data", destination: URL(string: "https://storage.lczero.org/files/training_data")!)
                Link("Open Database License", destination: URL(string: "https://opendatacommons.org/licenses/odbl/1-0/")!)
            }

            Section("Board and games") {
                document("SwiftChessTools 1.5.0, ChessKit, ChessboardKit and artwork", "SwiftChessTools")
                Text("The Lichess game scores and Sashite Merida piece images are available under CC0.")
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
           let url = URL(string: "https://github.com/Trickfest/ChessNotationFluency/releases/tag/\(tag)") {
            Link("Source for this build", destination: url)
                .accessibilityIdentifier("license-build-source")
            Text("For the app, engines, models and build instructions, download the free file ending in -source.tar.gz, not GitHub’s automatic ZIP. It includes Eigen’s source under the Mozilla Public License 2.0.")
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
