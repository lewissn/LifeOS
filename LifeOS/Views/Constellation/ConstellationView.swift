import SwiftUI
import SwiftData

struct ConstellationView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ThemeTag.frequency, order: .reverse) private var themes: [ThemeTag]
    @Query(sort: \DreamEntry.createdAt, order: .reverse) private var dreams: [DreamEntry]

    @State private var engine = ConstellationEngine()
    @State private var selectedNode: ConstellationEngine.Node?
    @State private var parallaxOffset: CGSize = .zero

    var body: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                closeBar
                constellationCanvas
                if let node = selectedNode { detailPanel(node) }
            }
        }
        .onAppear { buildGraph() }
    }

    // MARK: - Close

    private var closeBar: some View {
        HStack {
            Text("constellation")
                .font(LifeOS.Typography.micro)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(1.5)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.caption)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .frame(width: 32, height: 32)
            }
        }
        .padding(.horizontal, LifeOS.Spacing.xl)
        .padding(.top, LifeOS.Spacing.sm)
    }

    // MARK: - Canvas

    private var constellationCanvas: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)

            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { _ in
                Canvas { context, size in
                    engine.step(bounds: size)

                    for edge in engine.edges {
                        guard let source = engine.nodes.first(where: { $0.id == edge.sourceID }),
                              let target = engine.nodes.first(where: { $0.id == edge.targetID })
                        else { continue }

                        let sourcePoint = displaced(source.position, by: parallaxOffset)
                        let targetPoint = displaced(target.position, by: parallaxOffset)

                        var path = Path()
                        path.move(to: sourcePoint)
                        path.addLine(to: targetPoint)

                        context.stroke(
                            path,
                            with: .color(LifeOS.Colors.divider.opacity(Double(edge.weight) * 0.3)),
                            lineWidth: 0.5
                        )
                    }

                    for node in engine.nodes {
                        let point = displaced(node.position, by: parallaxOffset)
                        let isSelected = selectedNode?.id == node.id
                        let radius = node.radius * (isSelected ? 1.3 : 1.0)

                        let rect = CGRect(
                            x: point.x - radius,
                            y: point.y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )

                        context.fill(
                            Circle().path(in: rect),
                            with: .color(node.color.opacity(node.opacity))
                        )

                        if radius > 5 {
                            let textPoint = CGPoint(x: point.x, y: point.y + radius + 10)
                            context.draw(
                                Text(node.label)
                                    .font(LifeOS.Typography.micro)
                                    .foregroundColor(LifeOS.Colors.textSecondary.opacity(node.opacity * 0.7)),
                                at: textPoint
                            )
                        }
                    }
                }
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            parallaxOffset = CGSize(
                                width: value.translation.width * 0.05,
                                height: value.translation.height * 0.05
                            )
                        }
                        .onEnded { _ in
                            withAnimation(LifeOS.Motion.slow) {
                                parallaxOffset = .zero
                            }
                        }
                )
                .onTapGesture { location in
                    handleTap(at: location)
                }
            }
        }
    }

    // MARK: - Detail Panel

    private func detailPanel(_ node: ConstellationEngine.Node) -> some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            LifeOS.HairlineDivider()

            HStack {
                Circle()
                    .fill(node.color)
                    .frame(width: 8, height: 8)
                Text(node.label)
                    .font(LifeOS.Typography.headline)
                    .foregroundStyle(LifeOS.Colors.textPrimary)
                Spacer()
                Button {
                    withAnimation(LifeOS.Motion.standard) { selectedNode = nil }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2)
                        .foregroundStyle(LifeOS.Colors.textSecondary)
                }
            }

            let associatedDreams = dreams.filter { dream in
                dream.themes.contains { $0.id == node.themeID }
            }.prefix(3)

            ForEach(Array(associatedDreams), id: \.id) { dream in
                Text(dream.condensedText ?? dream.text.prefix(80) + "...")
                    .font(LifeOS.Typography.caption)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .lineLimit(2)
            }
        }
        .padding(.horizontal, LifeOS.Spacing.xl)
        .padding(.vertical, LifeOS.Spacing.md)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Logic

    private func buildGraph() {
        var nodes: [ConstellationEngine.Node] = []
        var edges: [ConstellationEngine.Edge] = []

        let maxFreq = themes.map(\.frequency).max() ?? 1
        let now = Date.now

        for theme in themes {
            let normalizedSize = CGFloat(theme.frequency) / CGFloat(max(maxFreq, 1))
            let radius = 4 + normalizedSize * 16

            let daysSinceCreated = now.timeIntervalSince(theme.createdAt) / 86400
            let recencyWeight = max(0.2, 1.0 - (daysSinceCreated / 90))

            let node = ConstellationEngine.Node(
                id: UUID(),
                themeID: theme.id,
                position: .zero,
                radius: radius,
                color: toneColor(for: theme.name),
                opacity: recencyWeight,
                label: theme.name
            )
            nodes.append(node)
        }

        for dream in dreams {
            let dreamThemeIDs = Set(dream.themes.map(\.id))
            let matchingNodes = nodes.filter { dreamThemeIDs.contains($0.themeID) }

            for i in 0..<matchingNodes.count {
                for j in (i + 1)..<matchingNodes.count {
                    if let existing = edges.firstIndex(where: {
                        ($0.sourceID == matchingNodes[i].id && $0.targetID == matchingNodes[j].id) ||
                        ($0.sourceID == matchingNodes[j].id && $0.targetID == matchingNodes[i].id)
                    }) {
                        edges[existing].weight += 0.2
                    } else {
                        edges.append(ConstellationEngine.Edge(
                            sourceID: matchingNodes[i].id,
                            targetID: matchingNodes[j].id,
                            weight: 0.3
                        ))
                    }
                }
            }
        }

        engine.nodes = nodes
        engine.edges = edges
        engine.randomizePositions(in: CGSize(width: 350, height: 500))
    }

    private func handleTap(at location: CGPoint) {
        let threshold: CGFloat = 30

        let tapped = engine.nodes.min(by: { a, b in
            distance(a.position, location) < distance(b.position, location)
        })

        if let tapped, distance(tapped.position, location) < threshold {
            withAnimation(LifeOS.Motion.standard) {
                selectedNode = selectedNode?.id == tapped.id ? nil : tapped
            }
        } else {
            withAnimation(LifeOS.Motion.standard) {
                selectedNode = nil
            }
        }
    }

    private func displaced(_ point: CGPoint, by offset: CGSize) -> CGPoint {
        CGPoint(x: point.x + offset.width, y: point.y + offset.height)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))
    }

    private func toneColor(for themeName: String) -> Color {
        let hash = abs(themeName.hashValue)
        let hue = Double(hash % 360) / 360.0
        return Color(hue: hue, saturation: 0.25, brightness: 0.65)
    }
}

// MARK: - Constellation Engine

@Observable
class ConstellationEngine {

    struct Node: Identifiable {
        let id: UUID
        let themeID: UUID
        var position: CGPoint
        var velocity: CGPoint = .zero
        let radius: CGFloat
        let color: Color
        let opacity: Double
        let label: String
    }

    struct Edge: Identifiable {
        let id = UUID()
        let sourceID: UUID
        let targetID: UUID
        var weight: Float = 0.3
    }

    var nodes: [Node] = []
    var edges: [Edge] = []

    private let repulsion: CGFloat = 800
    private let attraction: CGFloat = 0.003
    private let damping: CGFloat = 0.92
    private let centerGravity: CGFloat = 0.002
    private let maxVelocity: CGFloat = 1.5

    func randomizePositions(in size: CGSize) {
        for i in nodes.indices {
            nodes[i].position = CGPoint(
                x: CGFloat.random(in: size.width * 0.2...size.width * 0.8),
                y: CGFloat.random(in: size.height * 0.2...size.height * 0.8)
            )
        }
    }

    func step(bounds: CGSize) {
        guard nodes.count > 1 else { return }

        let center = CGPoint(x: bounds.width / 2, y: bounds.height / 2)

        for i in nodes.indices {
            var force = CGPoint.zero

            // Repulsion from other nodes
            for j in nodes.indices where i != j {
                let dx = nodes[i].position.x - nodes[j].position.x
                let dy = nodes[i].position.y - nodes[j].position.y
                let dist = max(sqrt(dx * dx + dy * dy), 1)
                let f = repulsion / (dist * dist)
                force.x += (dx / dist) * f
                force.y += (dy / dist) * f
            }

            // Attraction along edges
            for edge in edges {
                let otherID: UUID?
                if edge.sourceID == nodes[i].id { otherID = edge.targetID }
                else if edge.targetID == nodes[i].id { otherID = edge.sourceID }
                else { otherID = nil }

                if let otherID, let other = nodes.first(where: { $0.id == otherID }) {
                    let dx = other.position.x - nodes[i].position.x
                    let dy = other.position.y - nodes[i].position.y
                    force.x += dx * attraction * CGFloat(edge.weight)
                    force.y += dy * attraction * CGFloat(edge.weight)
                }
            }

            // Gravity toward center
            force.x += (center.x - nodes[i].position.x) * centerGravity
            force.y += (center.y - nodes[i].position.y) * centerGravity

            // Update velocity with damping
            nodes[i].velocity.x = (nodes[i].velocity.x + force.x) * damping
            nodes[i].velocity.y = (nodes[i].velocity.y + force.y) * damping

            // Clamp velocity
            let speed = sqrt(nodes[i].velocity.x * nodes[i].velocity.x + nodes[i].velocity.y * nodes[i].velocity.y)
            if speed > maxVelocity {
                let scale = maxVelocity / speed
                nodes[i].velocity.x *= scale
                nodes[i].velocity.y *= scale
            }
        }

        // Apply velocities
        for i in nodes.indices {
            nodes[i].position.x += nodes[i].velocity.x
            nodes[i].position.y += nodes[i].velocity.y

            // Keep in bounds with padding
            let pad: CGFloat = 40
            nodes[i].position.x = max(pad, min(bounds.width - pad, nodes[i].position.x))
            nodes[i].position.y = max(pad, min(bounds.height - pad, nodes[i].position.y))
        }
    }
}
