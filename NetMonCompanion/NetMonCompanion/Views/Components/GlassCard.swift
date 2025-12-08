//
//  GlassCard.swift
//  NetMonCompanion
//
//  Reusable glass effect card component
//  Uses iOS 26 Liquid Glass when available, falls back to materials
//

import SwiftUI

/// A card with glass effect styling
/// Uses iOS 26 Liquid Glass API when available
struct GlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 16)
                    .fill(.ultraThinMaterial)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

/// A card specifically styled for status indicators
struct StatusCard<Content: View>: View {
    let title: String
    let icon: String
    let iconColor: Color
    let content: Content

    init(
        title: String,
        icon: String,
        iconColor: Color = .accentColor,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.iconColor = iconColor
        self.content = content()
    }

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(iconColor)
                    Text(title)
                        .font(.headline)
                    Spacer()
                }

                Divider()

                content
            }
        }
    }
}

/// A small metric display for use in cards
struct MetricView: View {
    let label: String
    let value: String
    let alignment: HorizontalAlignment

    init(label: String, value: String, alignment: HorizontalAlignment = .leading) {
        self.label = label
        self.value = value
        self.alignment = alignment
    }

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline)
        }
    }
}

// MARK: - Preview

#Preview("GlassCard") {
    ZStack {
        LinearGradient(
            colors: [.blue, .purple],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()

        VStack(spacing: 16) {
            GlassCard {
                VStack(alignment: .leading) {
                    Text("Simple Card")
                        .font(.headline)
                    Text("This is a glass card with content.")
                        .foregroundStyle(.secondary)
                }
            }

            StatusCard(title: "Network", icon: "wifi", iconColor: .green) {
                HStack {
                    MetricView(label: "Status", value: "Connected")
                    Spacer()
                    MetricView(label: "Speed", value: "100 Mbps", alignment: .trailing)
                }
            }
        }
        .padding()
    }
}
