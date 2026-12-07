import WidgetKit
import SwiftUI

/// Widget « séance du jour » — équivalent de ProgrammeWidget.java.
/// Lit la préférence « widget_json » écrite par seance.js :
/// tableau de 7 entrées, index 0 = dimanche … 6 = samedi, {n: nom, h: horaire, e: icône, c: couleur}.

struct SeanceEntry: TimelineEntry {
    let date: Date
    let nom: String
    let emoji: String
    let horaire: String
    let couleur: Color
}

enum SeanceStore {
    static let seances = ["Gainage & Récupération", "Dos & Gainage", "Abdos & Obliques",
                          "Circuit Métabolique Haut du Corps", "Haut du Corps",
                          "Circuit Haut du Corps", "Full Body + Mobilité"]
    static let emojis = ["🌿", "A", "B", "C", "D", "E", "F"]
    static let horaires = ["~40 min", "~25 min", "~20 min", "~25 min", "~25 min", "~20 min", "~35 min"]
    static let couleurs = ["#66BB6A", "#5C6BC0", "#26A69A", "#7E57C2", "#EF5350", "#FF7043", "#F9A825"]

    static func entry(for date: Date) -> SeanceEntry {
        let jour = Calendar.current.component(.weekday, from: date) - 1   // 0 = dimanche
        var nom = seances[jour], emoji = emojis[jour], horaire = horaires[jour]
        var couleur = Color(hex: couleurs[jour]) ?? .green

        if let js = SharedPrefs.get("widget_json"),
           let data = js.data(using: .utf8),
           let arr = try? JSONSerialization.jsonObject(with: data) as? [Any],
           jour < arr.count,
           let o = arr[jour] as? [String: Any] {
            if let v = o["n"] as? String { nom = v }
            if let v = o["e"] as? String { emoji = v }
            if let v = o["h"] as? String { horaire = v }
            if let v = o["c"] as? String, let c = Color(hex: v) { couleur = c }
        }
        return SeanceEntry(date: date, nom: nom, emoji: emoji, horaire: horaire, couleur: couleur)
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SeanceEntry { SeanceStore.entry(for: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (SeanceEntry) -> Void) {
        completion(SeanceStore.entry(for: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SeanceEntry>) -> Void) {
        let now = Date()
        let cal = Calendar.current
        let demain = cal.startOfDay(for: cal.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86_400))
        let entries = [SeanceStore.entry(for: now), SeanceStore.entry(for: demain)]
        completion(Timeline(entries: entries, policy: .after(demain)))
    }
}

struct SeanceWidgetView: View {
    let entry: SeanceEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Group {
                if family == .systemSmall {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.emoji).font(.system(size: 26, weight: .bold))
                        titres
                    }
                } else {
                    HStack(spacing: 10) {
                        Text(entry.emoji).font(.system(size: 28, weight: .bold))
                        titres
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .center)

            Rectangle().fill(.white.opacity(0.27)).frame(height: 1)
            Text("▶ Ouvrir").font(.system(size: 12, weight: .bold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(entry.couleur, for: .widget)
    }

    private var titres: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.nom)
                .font(.system(size: 16, weight: .bold))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Text(entry.horaire)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.8))
        }
    }
}

struct SeanceWidget: Widget {
    let kind = "SeanceWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            SeanceWidgetView(entry: entry)
        }
        .configurationDisplayName("Séance du jour")
        .description("La séance paramétrée pour aujourd'hui.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct SeanceWidgetBundle: WidgetBundle {
    var body: some Widget { SeanceWidget() }
}

extension Color {
    /// "#RRGGBB" ou "#AARRGGBB" (comme Color.parseColor sur Android)
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        guard s.hasPrefix("#") else { return nil }
        s.removeFirst()
        guard let v = UInt64(s, radix: 16) else { return nil }
        let a, r, g, b: UInt64
        switch s.count {
        case 6: (a, r, g, b) = (255, (v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff)
        case 8: (a, r, g, b) = ((v >> 24) & 0xff, (v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff)
        default: return nil
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255,
                  opacity: Double(a) / 255)
    }
}
