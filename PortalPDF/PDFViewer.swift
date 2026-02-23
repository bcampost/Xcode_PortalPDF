import SwiftUI
import PDFKit

struct PDFViewer: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        pdfView.usePageViewController(true, withViewOptions: nil)
        pdfView.backgroundColor = .systemBackground

        if let doc = PDFDocument(url: url) {
            pdfView.document = doc
        } else {
            print("❌ No se pudo abrir el PDF:", url)
        }
        return pdfView
    }

    func updateUIView(_ uiView: PDFView, context: Context) {}
}
