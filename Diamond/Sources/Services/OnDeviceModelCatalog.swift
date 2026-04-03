import Foundation

// MARK: - On-Device Model Catalog

struct OnDeviceModelCatalog {

    struct ResolvedBackend: Sendable {
        let requested: LocalModelBackend
        let activeLabel: String
        let assetURL: URL?
    }

    func resolve(preferredBackend: LocalModelBackend) -> ResolvedBackend {
        switch preferredBackend {
        case .gemma4Preferred:
            if let assetURL = locateModelAsset(matching: ["gemma4", "gemma-4", "gemma_4"]) {
                return ResolvedBackend(
                    requested: preferredBackend,
                    activeLabel: "gemma4-coreml-asset",
                    assetURL: assetURL
                )
            }
        case .coreMLPreferred:
            if let assetURL = locateModelAsset(matching: ["diamond-text", "diamond-nl", "enrichment"]) {
                return ResolvedBackend(
                    requested: preferredBackend,
                    activeLabel: "coreml-asset",
                    assetURL: assetURL
                )
            }
        case .appleNaturalLanguage:
            break
        }

        return ResolvedBackend(
            requested: preferredBackend,
            activeLabel: "apple-natural-language",
            assetURL: nil
        )
    }

    private func locateModelAsset(matching fragments: [String]) -> URL? {
        let lowercasedFragments = fragments.map { $0.lowercased() }
        let candidateURLs = modelSearchRoots.flatMap { root in
            (try? FileManager.default.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            )) ?? []
        }

        return candidateURLs.first { url in
            let filename = url.lastPathComponent.lowercased()
            let isModelAsset = filename.hasSuffix(".mlmodelc") || filename.hasSuffix(".mlpackage") || filename.hasSuffix(".mlmodel")
            return isModelAsset && lowercasedFragments.contains(where: filename.contains)
        }
    }

    private var modelSearchRoots: [URL] {
        var urls: [URL] = []

        if let bundleResourceURL = Bundle.main.resourceURL {
            urls.append(bundleResourceURL)
        }

        if let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            urls.append(applicationSupport.appendingPathComponent("Diamond/Models", isDirectory: true))
            urls.append(applicationSupport)
        }

        return urls
    }
}
