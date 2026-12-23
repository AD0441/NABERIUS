import Foundation

/// A derived snapshot for a render pass. Never stored in .nab or shared across edits.
public struct DocumentIndex: Sendable {
    public let nodesByID: [UUID: AcademicNode]
    public let assetsByID: [UUID: Asset]
    public let orderedNodes: [AcademicNode]
    private let numbers: [UUID: Int]
    private let headings: [UUID: String]

    public init(_ document: NabDocument) {
        // Match first-occurrence lookup even before archive validation rejects duplicates.
        let nodes = Dictionary(document.nodes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        nodesByID = nodes
        assetsByID = Dictionary(document.assets.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var ordered: [AcademicNode] = []
        ordered.reserveCapacity(document.nodes.count)
        var counters: [NodeKind: Int] = [:]
        var numbers: [UUID: Int] = [:]
        var headings: [UUID: String] = [:]
        var seenBlocks = Set<UUID>()
        for block in document.blocks {
            if seenBlocks.insert(block.id).inserted, block.style.headingLevel != nil {
                headings[block.id] = block.text
            }
            for run in block.runs {
                guard let id = run.nodeID, let node = nodes[id] else { continue }
                ordered.append(node)
                guard node.kind != .equation || (node.numbered && !node.inline) else { continue }
                counters[node.kind, default: 0] += 1
                // Repeated placements count, but a target keeps its first ordinal.
                if numbers[id] == nil { numbers[id] = counters[node.kind] }
            }
        }
        orderedNodes = ordered
        self.numbers = numbers
        self.headings = headings
    }

    public func heading(for id: UUID) -> String? { headings[id] }

    public func number(of id: UUID) -> Int? { numbers[id] }

    public func crossReference(_ id: UUID?) -> String {
        guard let id else { return L10n.text("⚠ Destino no encontrado") }
        if let heading = headings[id] { return heading }
        guard let node = nodesByID[id], let number = numbers[id] else {
            return L10n.text("⚠ Destino no encontrado")
        }
        let name = switch node.kind {
        case .figure: L10n.text("Figura")
        case .table: L10n.text("Tabla")
        case .equation: L10n.text("Ecuación")
        default: L10n.text("Elemento")
        }
        return "\(name) \(number)"
    }
}
