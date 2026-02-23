import Foundation
import Combine


struct LocalPDF: Identifiable, Hashable {
    let id: String          // estable: path o filename
    let title: String
    let url: URL
    let source: Source

    enum Source: String {
        case bundled
        case imported
    }
}

final class LocalPDFStore: ObservableObject {
    @Published private(set) var documents: [LocalPDF] = []

    private let importedFolderName = "ImportedPDFs"

    init() {
        reload()
    }

    // MARK: - Public API

    func reload() {
        let bundled = loadBundledPDFs()
        let imported = loadImportedPDFs()
        documents = (bundled + imported).sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    func importPDFs(from pickedURLs: [URL]) throws {
        let destFolder = try ensureImportedFolder()

        for src in pickedURLs {
            // Si viene de iCloud/Archivos, puede requerir startAccessingSecurityScopedResource
            let needsScoped = src.startAccessingSecurityScopedResource()
            defer { if needsScoped { src.stopAccessingSecurityScopedResource() } }

            let safeName = sanitizedFileName(src.deletingPathExtension().lastPathComponent)
            let ext = src.pathExtension.isEmpty ? "pdf" : src.pathExtension

            // Evitar colisiones: si ya existe, agrega sufijo
            var dest = destFolder.appendingPathComponent("\(safeName).\(ext)")
            dest = uniqueURLIfNeeded(dest)

            // Copiar al sandbox para acceso local permanente
            try FileManager.default.copyItem(at: src, to: dest)
        }

        reload()
    }

    // MARK: - Bundled PDFs (opcionales)

    private func loadBundledPDFs() -> [LocalPDF] {
        // Si usas PDFs en el bundle, los puedes listar así:
        // (si no usas bundle PDFs, puedes devolver [])
        guard let urls = Bundle.main.urls(forResourcesWithExtension: "pdf", subdirectory: "Docs") else {
            return []
        }
        return urls.map { url in
            let title = url.deletingPathExtension().lastPathComponent
            return LocalPDF(
                id: "bundle:\(title)",
                title: title,
                url: url,
                source: .bundled
            )
        }
    }

    // MARK: - Imported PDFs

    private func loadImportedPDFs() -> [LocalPDF] {
        guard let folder = try? ensureImportedFolder() else { return [] }
        let fm = FileManager.default

        guard let items = try? fm.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        let pdfs = items.filter { $0.pathExtension.lowercased() == "pdf" }
        return pdfs.map { url in
            let title = url.deletingPathExtension().lastPathComponent
            return LocalPDF(
                id: "import:\(url.lastPathComponent)",
                title: title,
                url: url,
                source: .imported
            )
        }
    }

    private func ensureImportedFolder() throws -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let folder = docs.appendingPathComponent(importedFolderName, isDirectory: true)

        if !FileManager.default.fileExists(atPath: folder.path) {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        return folder
    }

    private func sanitizedFileName(_ name: String) -> String {
        // Quita caracteres raros para que sea un filename seguro
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_ ")
        return name.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }.reduce("") { $0 + String($1) }
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "  ", with: " ")
    }

    private func uniqueURLIfNeeded(_ url: URL) -> URL {
        let fm = FileManager.default
        if !fm.fileExists(atPath: url.path) { return url }

        let base = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        let dir = url.deletingLastPathComponent()

        var i = 2
        while true {
            let candidate = dir.appendingPathComponent("\(base) (\(i)).\(ext)")
            if !fm.fileExists(atPath: candidate.path) { return candidate }
            i += 1
        }
    }
}
