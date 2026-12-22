import SwiftUI

struct NativeWorkBoardView: View {
    let language: NativeShellLocale
    @State private var board: NativeWorkBoard?
    @State private var failed = false
    @State private var query = ""
    @State private var group: String?
    @State private var status: NativeWorkBoard.Status?

    var body: some View {
        VEKAIDSignatureList {
            if let board {
                Section {
                    Text(copy(.historical)).foregroundStyle(.secondary)
                    LabeledContent(copy(.date), value: board.observed)
                    Picker(copy(.area), selection: $group) {
                        Text(copy(.all)).tag(String?.none)
                        ForEach(board.groups, id: \.self) { Text(verbatim: $0).tag(Optional($0)) }
                    }
                    Picker(copy(.state), selection: $status) {
                        Text(copy(.all)).tag(NativeWorkBoard.Status?.none)
                        Text(copy(.open)).tag(Optional(NativeWorkBoard.Status.open))
                        Text(copy(.merged)).tag(Optional(NativeWorkBoard.Status.merged))
                    }
                }
                let rows = board.filtered(query: query, group: group, status: status)
                Section {
                    if rows.isEmpty { Text(copy(.empty)).foregroundStyle(.secondary) }
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verbatim: "#\(row.n) · \(row.title)").font(.headline)
                            Text(verbatim: row.group + " · " + row.branch)
                                .font(.subheadline).foregroundStyle(.secondary)
                            Text(copy(row.status == .merged ? .merged : .open))
                                .font(.caption.weight(.medium))
                        }
                        .padding(.vertical, 4)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native-work-board-entry-\(row.n)")
                    }
                }
            } else if failed {
                Text(copy(.unavailable)).foregroundStyle(.secondary)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(copy(.title)).navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: Text(copy(.search)))
        .task {
            do { board = try NativeWorkBoard.local() }
            catch { failed = true }
        }
    }

    private func copy(_ key: NativeWorkBoardCopy.Key) -> String {
        NativeWorkBoardCopy.text(key, language.identifier)
    }
}
