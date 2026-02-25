import SwiftUI
import SwiftData

struct DreamEntryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ThemeTag.frequency, order: .reverse) private var allThemes: [ThemeTag]

    @State private var dreamText = ""
    @State private var suggestedThemes: [String] = []
    @State private var selectedThemes: Set<String> = []
    @State private var isCondensing = false
    @State private var isSuggestingThemes = false
    @State private var condensedPreview: String?
    @State private var hasSaved = false

    private let aiEngine = AIExpressionEngine()

    var body: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: LifeOS.Spacing.xl) {
                    header
                    textEditor
                    if !dreamText.isEmpty { actionRow }
                    if condensedPreview != nil { condensedSection }
                    if !suggestedThemes.isEmpty { themesSection }
                    if hasSaved { savedConfirmation }
                    Spacer(minLength: LifeOS.Spacing.section)
                }
                .padding(.horizontal, LifeOS.Spacing.xl)
                .padding(.top, LifeOS.Spacing.xxl)
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.sm) {
            Text("dream")
                .font(LifeOS.Typography.largeTitle)
                .foregroundStyle(LifeOS.Colors.textPrimary)

            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                .font(LifeOS.Typography.caption)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(0.8)
        }
    }

    // MARK: - Text Editor

    private var textEditor: some View {
        ZStack(alignment: .topLeading) {
            if dreamText.isEmpty {
                Text("what stayed with you...")
                    .font(LifeOS.Typography.body)
                    .foregroundStyle(LifeOS.Colors.textSecondary.opacity(0.5))
                    .padding(.top, 8)
                    .padding(.leading, 4)
            }

            TextEditor(text: $dreamText)
                .font(LifeOS.Typography.body)
                .foregroundStyle(LifeOS.Colors.textPrimary)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 160)
                .tint(LifeOS.Colors.accent)
        }
        .padding(LifeOS.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(LifeOS.Colors.surface)
        )
    }

    // MARK: - Actions

    private var actionRow: some View {
        HStack(spacing: LifeOS.Spacing.md) {
            asyncButton("condense", isLoading: isCondensing) {
                await condenseDream()
            }

            asyncButton("themes", isLoading: isSuggestingThemes) {
                await suggestThemes()
            }

            Spacer()

            if condensedPreview != nil || !selectedThemes.isEmpty {
                Button { saveDream() } label: {
                    Text("save")
                        .font(LifeOS.Typography.caption)
                        .foregroundStyle(LifeOS.Colors.textPrimary)
                        .tracking(1)
                        .padding(.horizontal, LifeOS.Spacing.md)
                        .padding(.vertical, LifeOS.Spacing.sm)
                        .background(Capsule().fill(LifeOS.Colors.accent.opacity(0.3)))
                }
            }
        }
    }

    private func asyncButton(_ label: String, isLoading: Bool, action: @escaping () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            HStack(spacing: LifeOS.Spacing.xs) {
                if isLoading {
                    ProgressView()
                        .tint(LifeOS.Colors.accent)
                        .scaleEffect(0.5)
                }
                Text(label)
                    .font(LifeOS.Typography.caption)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .tracking(1)
            }
            .padding(.horizontal, LifeOS.Spacing.md)
            .padding(.vertical, LifeOS.Spacing.sm)
            .background(Capsule().stroke(LifeOS.Colors.divider, lineWidth: 0.5))
        }
        .disabled(isLoading)
    }

    // MARK: - Condensed Preview

    private var condensedSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.sm) {
            LifeOS.HairlineDivider()

            Text(condensedPreview ?? "")
                .font(LifeOS.Typography.body)
                .foregroundStyle(LifeOS.Colors.accentLight)
                .italic()
                .lineSpacing(4)
                .transition(.opacity)
        }
    }

    // MARK: - Themes

    private var themesSection: some View {
        VStack(alignment: .leading, spacing: LifeOS.Spacing.md) {
            LifeOS.HairlineDivider()

            Text("themes")
                .font(LifeOS.Typography.micro)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(1.5)

            FlowLayout(spacing: LifeOS.Spacing.sm) {
                ForEach(suggestedThemes, id: \.self) { theme in
                    themeChip(theme)
                }
            }
        }
    }

    private func themeChip(_ theme: String) -> some View {
        let isSelected = selectedThemes.contains(theme)
        return Button {
            withAnimation(LifeOS.Motion.quick) {
                if isSelected {
                    selectedThemes.remove(theme)
                } else {
                    selectedThemes.insert(theme)
                }
            }
        } label: {
            Text(theme)
                .font(LifeOS.Typography.caption)
                .foregroundStyle(isSelected ? LifeOS.Colors.textPrimary : LifeOS.Colors.textSecondary)
                .padding(.horizontal, LifeOS.Spacing.md)
                .padding(.vertical, LifeOS.Spacing.xs + 2)
                .background(
                    Capsule()
                        .fill(isSelected ? LifeOS.Colors.accent.opacity(0.25) : Color.clear)
                )
                .overlay(
                    Capsule()
                        .stroke(isSelected ? LifeOS.Colors.accent : LifeOS.Colors.divider, lineWidth: 0.5)
                )
        }
    }

    // MARK: - Saved

    private var savedConfirmation: some View {
        HStack {
            Spacer()
            Text("saved")
                .font(LifeOS.Typography.micro)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(1.5)
            Spacer()
        }
        .transition(.opacity)
    }

    // MARK: - Logic

    private func condenseDream() async {
        guard !dreamText.isEmpty, aiEngine.isAvailable else { return }
        isCondensing = true
        defer { isCondensing = false }

        do {
            condensedPreview = try await aiEngine.condenseDream(dreamText)
        } catch {
            condensedPreview = nil
        }
    }

    private func suggestThemes() async {
        guard !dreamText.isEmpty, aiEngine.isAvailable else { return }
        isSuggestingThemes = true
        defer { isSuggestingThemes = false }

        do {
            suggestedThemes = try await aiEngine.suggestThemes(for: dreamText)
            selectedThemes = Set(suggestedThemes)
        } catch {
            suggestedThemes = []
        }
    }

    private func saveDream() {
        let themeTags: [ThemeTag] = selectedThemes.map { name in
            if let existing = allThemes.first(where: { $0.name.lowercased() == name.lowercased() }) {
                existing.frequency += 1
                return existing
            }
            return ThemeTag(name: name)
        }

        let entry = DreamEntry(
            text: dreamText,
            condensedText: condensedPreview,
            themes: themeTags
        )

        modelContext.insert(entry)
        try? modelContext.save()

        withAnimation(LifeOS.Motion.standard) {
            hasSaved = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            dreamText = ""
            condensedPreview = nil
            suggestedThemes = []
            selectedThemes = []
            hasSaved = false
        }
    }
}

// MARK: - Flow Layout

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }

            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }

        return (CGSize(width: maxX, height: y + rowHeight), positions)
    }
}
