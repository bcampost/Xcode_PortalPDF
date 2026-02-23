import SwiftUI

struct ContentView: View {

    @StateObject private var store = LocalPDFStore()
    @State private var searchText = ""
    @State private var showImporter = false

    var filtered: [LocalPDF] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if query.isEmpty {
            return store.documents
        }
        return store.documents.filter {
            $0.title.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if filtered.isEmpty {
                    ContentUnavailableView(
                        "Sin PDFs",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text("Carga documentos con el botón +")
                    )
                } else {
                    ForEach(filtered) { doc in
                        NavigationLink {
                            DocumentDetailView(document: doc)
                        } label: {
                            HStack {
                                Image(systemName: "doc.richtext")
                                Text(doc.title)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.map { filtered[$0] }.forEach(store.delete)
                    }
                }
            }
            .navigationTitle("Portal PDF")
            .searchable(text: $searchText)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showImporter) {
                PDFImporter { urls in
                    try? store.importPDFs(from: urls)
                    showImporter = false
                }
            }
        }
    }
}

struct DocumentDetailView: View {
    let document: LocalPDF

    var body: some View {
        PDFViewer(url: document.url)
            .navigationTitle(document.title)
            .navigationBarTitleDisplayMode(.inline)
    }
}
