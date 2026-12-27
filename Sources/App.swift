import SwiftUI
import Photos

@main struct FotoSwipeApp: App {
    @StateObject var lib = Library()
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
        months = groups.keys.sorted(by: >).map { Month(id: $0, assets: groups[$0]!) }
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

struct MonthsView: View {
    @EnvironmentObject var lib: Library
    var body: some View {
        NavigationStack {
            List {
                if lib.denied { Text("Consenti l'accesso in Impostazioni > FotoSwipe > Foto") }
                ForEach(Array(Set(lib.months.map { String($0.id.prefix(4)) })).sorted(by: >), id: \.self) { year in
                    Section(year) {
                        ForEach(lib.months.filter { $0.id.hasPrefix(year) }) { m in
                            NavigationLink { MonthView(id: m.id) } label: {
                                HStack { Text(title(m.id)); Spacer(); Text("\(m.assets.count)").foregroundStyle(.secondary) }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Le mie foto")
        }
        .task { await lib.start() }
    }
}
