import Foundation

struct Document: Identifiable {
    let id = UUID()
    let title: String
    let fileName: String
    let category: String?

    var url: URL? {
        Bundle.main.url(forResource: fileName, withExtension: "pdf")
    }
}//
//  Document.swift
//  PortalPDF
//
//  Created by Alberto Campos Terrones on 22/02/26.
//

