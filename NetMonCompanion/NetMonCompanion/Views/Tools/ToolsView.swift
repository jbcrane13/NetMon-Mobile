//
//  ToolsView.swift
//  NetMonCompanion
//
//  Grid of network diagnostic tools
//

import SwiftUI

struct ToolsView: View {
    @State private var selectedTool: ToolType?

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(ToolType.allCases) { tool in
                    ToolCard(tool: tool)
                        .onTapGesture {
                            selectedTool = tool
                        }
                        .accessibilityIdentifier("tools_card_\(tool.rawValue.lowercased().replacingOccurrences(of: " ", with: "_"))")
                }
            }
            .padding()
        }
        .navigationTitle("Tools")
        .sheet(item: $selectedTool) { tool in
            NavigationStack {
                ToolRunnerView(tool: tool)
            }
        }
        .accessibilityIdentifier("tools_grid")
    }
}

// MARK: - Tool Card

struct ToolCard: View {
    let tool: ToolType

    var body: some View {
        GlassCard {
            VStack(spacing: 12) {
                Image(systemName: tool.icon)
                    .font(.largeTitle)
                    .foregroundStyle(.cyan)

                Text(tool.rawValue)
                    .font(.headline)

                Text(tool.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Tool Runner View

struct ToolRunnerView: View {
    let tool: ToolType
    @Environment(\.dismiss) private var dismiss

    @State private var host: String = ""
    @State private var isRunning = false
    @State private var results: [String] = []

    var body: some View {
        VStack(spacing: 0) {
            // Input section
            VStack(spacing: 12) {
                HStack {
                    TextField("Host or IP address", text: $host)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("\(tool.rawValue.lowercased())_textfield_host")

                    Button {
                        runTool()
                    } label: {
                        Image(systemName: isRunning ? "stop.fill" : "play.fill")
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(host.isEmpty && !isRunning)
                    .accessibilityIdentifier("\(tool.rawValue.lowercased())_button_run")
                }
            }
            .padding()
            .background(.bar)

            Divider()

            // Results section
            if results.isEmpty && !isRunning {
                ContentUnavailableView(
                    "No Results",
                    systemImage: tool.icon,
                    description: Text("Enter a host and tap play to run \(tool.rawValue.lowercased())")
                )
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(results.indices, id: \.self) { index in
                            Text(results[index])
                                .font(.system(.body, design: .monospaced))
                                .textSelection(.enabled)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityIdentifier("\(tool.rawValue.lowercased())_results")
            }

            if isRunning {
                ProgressView()
                    .padding()
            }
        }
        .navigationTitle(tool.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") {
                    dismiss()
                }
                .accessibilityIdentifier("toolRunner_button_done")
            }

            ToolbarItem(placement: .topBarLeading) {
                if !results.isEmpty {
                    Button {
                        results.removeAll()
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityIdentifier("toolRunner_button_clear")
                }
            }
        }
    }

    private func runTool() {
        if isRunning {
            isRunning = false
            return
        }

        guard !host.isEmpty else { return }

        isRunning = true
        results.removeAll()

        // Simulate tool execution
        Task {
            results.append("Starting \(tool.rawValue) to \(host)...")

            for i in 1...5 {
                try? await Task.sleep(nanoseconds: 500_000_000)

                guard isRunning else { break }

                switch tool {
                case .ping:
                    let time = Double.random(in: 5...50)
                    results.append("Reply from \(host): time=\(String(format: "%.1f", time))ms seq=\(i)")
                case .traceroute:
                    results.append("\(i)  \(host)  \(String(format: "%.1f", Double.random(in: 1...20)))ms")
                case .dnsLookup:
                    results.append("A record: \(host) -> 192.168.1.\(Int.random(in: 1...254))")
                case .portScanner:
                    let port = [22, 80, 443, 8080, 3389][i - 1]
                    let status = Bool.random() ? "open" : "closed"
                    results.append("Port \(port): \(status)")
                default:
                    results.append("Result \(i) for \(host)")
                }
            }

            results.append("")
            results.append("\(tool.rawValue) complete.")
            isRunning = false
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ToolsView()
    }
}

#Preview("Tool Runner") {
    NavigationStack {
        ToolRunnerView(tool: .ping)
    }
}
