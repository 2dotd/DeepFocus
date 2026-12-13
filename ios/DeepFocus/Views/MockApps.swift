import SwiftUI

/// Demo catalog shown when Screen Time access isn't available (e.g. a free
/// Personal Team build). iOS never lets apps read the installed-app list, so
/// these are fixed examples: selecting them does NOT block anything.
enum SampleAppCategory: String, CaseIterable, Identifiable {
    case social = "Social"
    case entertainment = "Entertainment"
    case games = "Games"
    case messaging = "Messaging"
    case shopping = "Shopping"
    case news = "News & Reading"
    case browsers = "Browsers"
    case productivity = "Productivity"

    var id: String { rawValue }

    var title: LocalizedStringKey { LocalizedStringKey(rawValue) }

    var systemImage: String {
        switch self {
        case .social: return "person.2.fill"
        case .entertainment: return "play.tv.fill"
        case .games: return "gamecontroller.fill"
        case .messaging: return "bubble.left.and.bubble.right.fill"
        case .shopping: return "bag.fill"
        case .news: return "newspaper.fill"
        case .browsers: return "globe"
        case .productivity: return "checklist"
        }
    }
}

struct SampleApp: Identifiable, Hashable {
    let id: String
    let name: String
    let systemImage: String
    let color: Color
    let category: SampleAppCategory

    static let catalog: [SampleApp] = [
        // Social
        SampleApp(id: "tiktok", name: "TikTok", systemImage: "music.note", color: .black, category: .social),
        SampleApp(id: "instagram", name: "Instagram", systemImage: "camera.fill", color: .pink, category: .social),
        SampleApp(id: "facebook", name: "Facebook", systemImage: "person.2.fill", color: .blue, category: .social),
        SampleApp(id: "x", name: "X", systemImage: "xmark", color: .black, category: .social),
        SampleApp(id: "threads", name: "Threads", systemImage: "at", color: .black, category: .social),
        SampleApp(id: "reddit", name: "Reddit", systemImage: "bubble.left.and.bubble.right.fill", color: .orange, category: .social),
        SampleApp(id: "snapchat", name: "Snapchat", systemImage: "camera.viewfinder", color: .yellow, category: .social),
        SampleApp(id: "pinterest", name: "Pinterest", systemImage: "pin.fill", color: .red, category: .social),
        SampleApp(id: "linkedin", name: "LinkedIn", systemImage: "briefcase.fill", color: .blue, category: .social),
        // Entertainment
        SampleApp(id: "youtube", name: "YouTube", systemImage: "play.rectangle.fill", color: .red, category: .entertainment),
        SampleApp(id: "netflix", name: "Netflix", systemImage: "tv.fill", color: .red, category: .entertainment),
        SampleApp(id: "spotify", name: "Spotify", systemImage: "waveform", color: .green, category: .entertainment),
        SampleApp(id: "twitch", name: "Twitch", systemImage: "video.fill", color: .purple, category: .entertainment),
        SampleApp(id: "disneyplus", name: "Disney+", systemImage: "sparkles.tv.fill", color: .indigo, category: .entertainment),
        SampleApp(id: "primevideo", name: "Prime Video", systemImage: "play.circle.fill", color: .cyan, category: .entertainment),
        // Games
        SampleApp(id: "roblox", name: "Roblox", systemImage: "gamecontroller.fill", color: .gray, category: .games),
        SampleApp(id: "pubg", name: "PUBG Mobile", systemImage: "scope", color: .orange, category: .games),
        SampleApp(id: "liendquan", name: "Liên Quân Mobile", systemImage: "shield.lefthalf.filled", color: .blue, category: .games),
        SampleApp(id: "freefire", name: "Free Fire", systemImage: "flame.fill", color: .orange, category: .games),
        SampleApp(id: "candycrush", name: "Candy Crush", systemImage: "circle.hexagongrid.fill", color: .pink, category: .games),
        SampleApp(id: "genshin", name: "Genshin Impact", systemImage: "wind", color: .teal, category: .games),
        // Messaging
        SampleApp(id: "messenger", name: "Messenger", systemImage: "bolt.horizontal.circle.fill", color: .blue, category: .messaging),
        SampleApp(id: "zalo", name: "Zalo", systemImage: "message.fill", color: .blue, category: .messaging),
        SampleApp(id: "whatsapp", name: "WhatsApp", systemImage: "phone.bubble.fill", color: .green, category: .messaging),
        SampleApp(id: "telegram", name: "Telegram", systemImage: "paperplane.fill", color: .cyan, category: .messaging),
        SampleApp(id: "discord", name: "Discord", systemImage: "headphones", color: .indigo, category: .messaging),
        // Shopping
        SampleApp(id: "shopee", name: "Shopee", systemImage: "bag.fill", color: .orange, category: .shopping),
        SampleApp(id: "lazada", name: "Lazada", systemImage: "cart.fill", color: .blue, category: .shopping),
        SampleApp(id: "tiki", name: "Tiki", systemImage: "shippingbox.fill", color: .cyan, category: .shopping),
        SampleApp(id: "amazon", name: "Amazon", systemImage: "cart.circle.fill", color: .orange, category: .shopping),
        // News & Reading
        SampleApp(id: "vnexpress", name: "VnExpress", systemImage: "newspaper.fill", color: .red, category: .news),
        SampleApp(id: "medium", name: "Medium", systemImage: "text.book.closed.fill", color: .black, category: .news),
        SampleApp(id: "news", name: "Apple News", systemImage: "n.square.fill", color: .red, category: .news),
        // Browsers
        SampleApp(id: "safari", name: "Safari", systemImage: "safari.fill", color: .blue, category: .browsers),
        SampleApp(id: "chrome", name: "Chrome", systemImage: "globe", color: .teal, category: .browsers),
        SampleApp(id: "coccoc", name: "Cốc Cốc", systemImage: "globe.asia.australia.fill", color: .green, category: .browsers),
        // Productivity
        SampleApp(id: "notion", name: "Notion", systemImage: "doc.text.fill", color: .black, category: .productivity),
        SampleApp(id: "slack", name: "Slack", systemImage: "number", color: .purple, category: .productivity),
        SampleApp(id: "gmail", name: "Gmail", systemImage: "envelope.fill", color: .red, category: .productivity),
        SampleApp(id: "calendar", name: "Calendar", systemImage: "calendar", color: .red, category: .productivity),
    ]

    static func apps(for ids: Set<String>) -> [SampleApp] {
        catalog.filter { ids.contains($0.id) }
    }

    static func apps(in category: SampleAppCategory) -> [SampleApp] {
        catalog.filter { $0.category == category }
    }
}

/// Mimics Apple's FamilyActivityPicker: categories you can expand, select
/// whole, or search across.
struct SampleAppPickerList: View {
    @Binding var selectedIDs: Set<String>
    @State private var searchText = ""
    @State private var expanded: Set<SampleAppCategory> = [.social, .entertainment]

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        List {
            Section {
                Label {
                    Text("Demo list. Real installed apps appear here once Screen Time access is granted.")
                        .font(.footnote)
                } icon: {
                    Image(systemName: "info.circle.fill").foregroundStyle(.orange)
                }
            }

            if query.isEmpty {
                ForEach(SampleAppCategory.allCases) { category in
                    categorySection(category)
                }
            } else {
                let results = SampleApp.catalog.filter { $0.name.localizedCaseInsensitiveContains(query) }
                Section("Results") {
                    if results.isEmpty {
                        Text("No apps match \"\(query)\"").foregroundStyle(.secondary)
                    }
                    ForEach(results) { app in appRow(app) }
                }
            }
        }
        .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search apps")
        .safeAreaInset(edge: .bottom) {
            if !selectedIDs.isEmpty {
                HStack {
                    Text("\(selectedIDs.count) selected").font(.subheadline.weight(.semibold))
                    Spacer()
                    Button("Clear", role: .destructive) { selectedIDs.removeAll() }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.bar)
            }
        }
    }

    @ViewBuilder
    private func categorySection(_ category: SampleAppCategory) -> some View {
        let apps = SampleApp.apps(in: category)
        let ids = Set(apps.map(\.id))
        let selectedInCategory = ids.intersection(selectedIDs).count
        let isExpanded = expanded.contains(category)

        Section {
            HStack(spacing: 12) {
                Button {
                    if selectedInCategory == ids.count {
                        selectedIDs.subtract(ids)
                    } else {
                        selectedIDs.formUnion(ids)
                    }
                } label: {
                    Image(systemName: checkIcon(selected: selectedInCategory, total: ids.count))
                        .font(.title3)
                        .foregroundStyle(selectedInCategory > 0 ? .indigo : .secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Select all \(Text(category.title))"))

                Image(systemName: category.systemImage)
                    .foregroundStyle(.indigo)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.title).font(.body.weight(.medium))
                    Text(selectedInCategory > 0 ? LocalizedStringKey("\(selectedInCategory) of \(ids.count) selected") : "\(ids.count) apps")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    if isExpanded { expanded.remove(category) } else { expanded.insert(category) }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Collapse" : "Expand")
            }

            if isExpanded {
                ForEach(apps) { app in appRow(app).padding(.leading, 28) }
            }
        }
    }

    private func appRow(_ app: SampleApp) -> some View {
        let isSelected = selectedIDs.contains(app.id)
        return Button {
            if isSelected { selectedIDs.remove(app.id) } else { selectedIDs.insert(app.id) }
        } label: {
            HStack(spacing: 12) {
                SampleAppIcon(app: app, size: 32)
                Text(app.name).foregroundStyle(.primary)
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .indigo : .secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func checkIcon(selected: Int, total: Int) -> String {
        if selected == 0 { return "circle" }
        return selected == total ? "checkmark.circle.fill" : "minus.circle.fill"
    }
}

struct SampleAppIcon: View {
    let app: SampleApp
    var size: CGFloat = 32

    var body: some View {
        Image(systemName: app.systemImage)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(app.color.gradient, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
    }
}
