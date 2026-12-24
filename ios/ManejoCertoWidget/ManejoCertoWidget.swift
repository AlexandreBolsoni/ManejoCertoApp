import SwiftUI
import WidgetKit

/// Espelho Swift do contrato `WidgetSnapshotV1` gravado pelo Flutter (`home_widget`)
/// no App Group `group.br.app.manejocerto.manejoCerto`.
struct ManejoCertoWidgetSnapshot: Codable {
    let schemaVersion: Int?
    let status: String?
    let locationLabel: String?
    let conditionText: String?
    let tempDisplay: String?
    let highLowDisplay: String?
    let humidityDisplay: String?
    let windDisplay: String?
    let rainDisplay: String?
    let deltaTDisplay: String?
    let managementSummary: String?
    let managementTone: String?
    let activeAlertsCount: Int?
    let topAlertTitle: String?
    let lastUpdatedLabel: String?
    let isOffline: Bool?
    let deepLinkUri: String?
    let alertDeepLinkUri: String?

    static let fallbackEmpty = ManejoCertoWidgetSnapshot(
        schemaVersion: 1,
        status: "empty",
        locationLabel: "Manejo Certo",
        conditionText: "Configure seu local",
        tempDisplay: "--",
        highLowDisplay: "",
        humidityDisplay: "--",
        windDisplay: "--",
        rainDisplay: "--",
        deltaTDisplay: "--",
        managementSummary: "Abra o app para selecionar sua propriedade.",
        managementTone: "neutral",
        activeAlertsCount: 0,
        topAlertTitle: "",
        lastUpdatedLabel: "Aguardando sincronização",
        isOffline: false,
        deepLinkUri: "manejocerto://widget?route=/hoje",
        alertDeepLinkUri: "manejocerto://widget?route=/alertas"
    )
}

struct ManejoCertoEntry: TimelineEntry {
    let date: Date
    let snapshot: ManejoCertoWidgetSnapshot
}

struct ManejoCertoProvider: TimelineProvider {
    private let appGroupId = "group.br.app.manejocerto.manejoCerto"
    private let storageKey = "mc_widget_snapshot_v1"

    func placeholder(in context: Context) -> ManejoCertoEntry {
        ManejoCertoEntry(date: Date(), snapshot: .fallbackEmpty)
    }

    func getSnapshot(in context: Context, completion: @escaping (ManejoCertoEntry) -> Void) {
        completion(ManejoCertoEntry(date: Date(), snapshot: loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ManejoCertoEntry>) -> Void) {
        let entry = ManejoCertoEntry(date: Date(), snapshot: loadSnapshot())
        // Releitura periodica segura; offline preserva o ultimo snapshot valido.
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadSnapshot() -> ManejoCertoWidgetSnapshot {
        guard
            let defaults = UserDefaults(suiteName: appGroupId),
            let rawJson = defaults.string(forKey: storageKey),
            let data = rawJson.data(using: .utf8),
            let decoded = try? JSONDecoder().decode(ManejoCertoWidgetSnapshot.self, from: data)
        else {
            return .fallbackEmpty
        }
        return decoded
    }
}

struct ManejoCertoWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ManejoCertoEntry

    private var accentColor: Color {
        switch entry.snapshot.managementTone {
        case "good":
            return Color(red: 0.133, green: 0.773, blue: 0.369) // #22C55E
        case "caution":
            return Color(red: 0.961, green: 0.620, blue: 0.043) // #F59E0B
        case "alert":
            return Color(red: 0.937, green: 0.267, blue: 0.267) // #EF4444
        default:
            return Color(red: 0.580, green: 0.639, blue: 0.722)
        }
    }

    private var targetURL: URL {
        URL(string: entry.snapshot.deepLinkUri ?? "manejocerto://widget?route=/hoje")!
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.snapshot.locationLabel ?? "Manejo Certo")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)
                Spacer()
                if (entry.snapshot.activeAlertsCount ?? 0) > 0 {
                    Text("\(entry.snapshot.activeAlertsCount ?? 0)")
                        .font(.caption2.weight(.heavy))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(red: 0.961, green: 0.620, blue: 0.043))
                        .foregroundStyle(.black)
                        .clipShape(Capsule())
                }
            }

            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(entry.snapshot.tempDisplay ?? "--")
                    .font(.system(size: family == .systemSmall ? 34 : 38, weight: .bold))
                    .foregroundStyle(.white)
                if family != .systemSmall {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.snapshot.conditionText ?? "")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                            .lineLimit(1)
                        Text(entry.snapshot.highLowDisplay ?? "")
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.72))
                    }
                }
            }

            if family != .systemSmall {
                HStack(spacing: 12) {
                    Label(entry.snapshot.humidityDisplay ?? "--", systemImage: "humidity")
                    Label(entry.snapshot.windDisplay ?? "--", systemImage: "wind")
                    Label("ΔT \(entry.snapshot.deltaTDisplay ?? "--")", systemImage: "thermometer")
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.86))
                .lineLimit(1)

                Text(entry.snapshot.managementSummary ?? "")
                    .font(.caption2)
                    .foregroundStyle(accentColor)
                    .lineLimit(family == .systemLarge ? 3 : 2)
            } else {
                Text(entry.snapshot.conditionText ?? "")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            HStack {
                Text(entry.snapshot.lastUpdatedLabel ?? "")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white.opacity(0.68))
                    .lineLimit(1)
                Spacer()
                if entry.snapshot.isOffline == true {
                    Text("Offline")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color(red: 0.961, green: 0.620, blue: 0.043))
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .widgetURL(targetURL)
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: [
                    Color(red: 0.055, green: 0.094, blue: 0.145),
                    Color(red: 0.094, green: 0.133, blue: 0.188),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }
}

struct ManejoCertoWidget: Widget {
    let kind: String = "ManejoCertoWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ManejoCertoProvider()) { entry in
            ManejoCertoWidgetView(entry: entry)
        }
        .configurationDisplayName("Manejo Certo")
        .description("Condição atual, Delta-T (Stull), alertas e manejo offline.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
