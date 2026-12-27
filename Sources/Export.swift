import Photos

@MainActor func export(_ assets: [PHAsset], folder: String, progress: (String) -> Void) async -> String {
    let fm = FileManager.default
    let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(folder)
    try? fm.removeItem(at: dir)
    do { try fm.createDirectory(at: dir, withIntermediateDirectories: true) }
    catch { return "Impossibile creare la cartella" }
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyyMMdd_HHmmss"
    var errors = 0
    for (i, a) in assets.enumerated() {
        progress("Esporto \(i + 1) di \(assets.count)…")
        let all = PHAssetResource.assetResources(for: a)
        // versione modificata se esiste, altrimenti originale
        func pick(_ edited: PHAssetResourceType, _ original: PHAssetResourceType) -> PHAssetResource? {
            all.first { $0.type == edited } ?? all.first { $0.type == original }
        }
        let wanted = [pick(.fullSizePhoto, .photo), pick(.fullSizeVideo, .video), pick(.fullSizePairedVideo, .pairedVideo)]
        for r in wanted.compactMap({ $0 }) {
            let ext = (r.originalFilename as NSString).pathExtension
            let url = dir.appendingPathComponent("\(f.string(from: a.creationDate ?? .distantPast))_\(i).\(ext)")
            let o = PHAssetResourceRequestOptions(); o.isNetworkAccessAllowed = true
            do { try await PHAssetResourceManager.default().writeData(for: r, toFile: url, options: o) }
            catch { errors += 1 }
        }
    }
    return errors == 0 ? "Fatto: cartella \(folder) pronta" : "Finito con \(errors) errori: riprova"
}
