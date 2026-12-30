import SwiftUI
import Photos
import AVFoundation

@main struct FotoSwipeApp: App {
    @StateObject var lib = Library()
    init() { try? AVAudioSession.sharedInstance().setCategory(.playback) }
    var body: some Scene { WindowGroup { MonthsView().environmentObject(lib) } }
}

struct Month: Identifiable { let id: String; let assets: [PHAsset] }

@MainActor final class Library: NSObject, ObservableObject, PHPhotoLibraryChangeObserver {
    @Published var months: [Month] = []
    @Published var denied = false
    @Published var trash = Set(UserDefaults.standard.stringArray(forKey: "trash") ?? []) {
        didSet { UserDefaults.standard.set(Array(trash), forKey: "trash") } }
    @Published var kept = Set(UserDefaults.standard.stringArray(forKey: "kept") ?? []) {
        didSet { UserDefaults.standard.set(Array(kept), forKey: "kept") } }

    @Published var onPC = Set(UserDefaults.standard.stringArray(forKey: "onPC") ?? []) {
        didSet { UserDefaults.standard.set(Array(onPC), forKey: "onPC") } }
    func reviewed(_ m: Month) -> Bool { m.assets.allSatisfy { kept.contains($0.localIdentifier) || trash.contains($0.localIdentifier) } }

    func start() async {
        let s = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard s == .authorized || s == .limited else { denied = true; return }
        PHPhotoLibrary.shared().register(self)
        reload()
    }
    func reload() {
        let o = PHFetchOptions()
        o.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM"
        var groups: [String: [PHAsset]] = [:]
        PHAsset.fetchAssets(with: o).enumerateObjects { a, _, _ in
            groups[f.string(from: a.creationDate ?? .distantPast), default: []].append(a)
        }
        months = groups.keys.sorted(by: >).map { Month(id: $0, assets: groups[$0]!.reversed()) }
    }
    nonisolated func photoLibraryDidChange(_ c: PHChange) { Task { @MainActor in self.reload() } }

    func delete(_ assets: [PHAsset]) async {
        do {
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.deleteAssets(assets as NSArray) }
            trash.subtract(assets.map(\.localIdentifier))
        } catch { }
    }
}

func title(_ id: String) -> String {
    let p = id.split(separator: "-")
    let f = DateFormatter(); f.locale = Locale(identifier: "it_IT")
    return "\(f.standaloneMonthSymbols[Int(p[1])! - 1].capitalized) \(p[0])"
}

struct Backdrop: View {
    var body: some View {
        LinearGradient(colors: [Color.indigo.opacity(0.35), Color(.systemBackground), Color.pink.opacity(0.2)],
            startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
    }
}

struct MonthsView: View {
    @EnvironmentObject var lib: Library
    @State private var status = ""
    @State private var busy = false
    func exportYear(_ year: String) async {
        busy = true; UIApplication.shared.isIdleTimerDisabled = true
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.removeItem(at: docs.appendingPathComponent(year))
        var bad = 0
        for m in lib.months.filter({ $0.id.hasPrefix(year) }) {
            let r = await export(m.assets, folder: "\(year)/\(m.id)") { status = "\(title(m.id)): \($0)" }
            if !r.hasPrefix("Fatto") { bad += 1 }
        }
        status = bad == 0 ? "Fatto: cartella \(year) pronta" : "\(bad) mesi con errori: riprova"
        busy = false; UIApplication.shared.isIdleTimerDisabled = false
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if lib.denied { Text("Consenti l'accesso in Impostazioni > FotoSwipe > Foto") }
                    ForEach(Array(Set(lib.months.map { String($0.id.prefix(4)) })).sorted(by: >), id: \.self) { year in
                        HStack {
                            Text(year).font(.title2.bold())
                            Spacer()
                            Button { Task { await exportYear(year) } } label: { Label("Salva anno", systemImage: "square.and.arrow.down") }.disabled(busy)
                        }.padding(.top)
                        ForEach(lib.months.filter { $0.id.hasPrefix(year) }) { m in row(m) }
                    }
                    Text("Tieni premuto un mese per segnarlo come salvato sul PC").font(.footnote).foregroundStyle(.secondary)
                }.padding()
            }
            .background(Backdrop())
            .navigationTitle("Le mie foto")
            .safeAreaInset(edge: .bottom) {
                if !status.isEmpty { Text(status).font(.footnote).padding(10).background(.regularMaterial, in: Capsule()) }
            }
        }
        .task { await lib.start() }
    }
    func row(_ m: Month) -> some View {
        NavigationLink { MonthView(id: m.id) } label: {
            HStack(spacing: 14) {
                if let a = m.assets.first {
                    Thumb(asset: a).id(a.localIdentifier).frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                VStack(alignment: .leading) {
                    Text(title(m.id)).font(.headline)
                    Text("\(m.assets.count) elementi").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                if lib.reviewed(m) { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green) }
                if lib.onPC.contains(m.id) { Image(systemName: "desktopcomputer").foregroundStyle(.blue) }
            }
            .font(.title3).padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(lib.onPC.contains(m.id) ? "Togli \"salvato sul PC\"" : "Segna come salvato sul PC") {
                if lib.onPC.remove(m.id) == nil { lib.onPC.insert(m.id) }
            }
        }
    }
}
