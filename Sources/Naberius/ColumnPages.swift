import AppKit
import NaberiusCore

/// Each page has two native views over the same text storage and selection.
final class ColumnPages: NSView {
    private(set) var editors: [NativeTextView]
    private var columnSize = NSSize.zero
    private var left: CGFloat = 0
    private var top: CGFloat = 0
    private var gutter: CGFloat = 0
    private var pageHeight: CGFloat = 0
    private let pageGap: CGFloat = 18
    private var layoutScheduled = false
    override var isFlipped: Bool { true }
    var pageStride: CGFloat { pageHeight + pageGap }
    private var manager: NSLayoutManager? { editors.first?.layoutManager }

    init(first: NativeTextView) {
        editors = [first]
        super.init(frame: .zero)
        first.removeFromSuperview()
        first.autoresizingMask = []
        first.isVerticallyResizable = false
        first.textContainerInset = .zero
        first.textContainer?.exclusionPaths = []
        first.pageMode = false
        addSubview(first)
    }
    required init?(coder: NSCoder) { nil }

    func resize(width: CGFloat, template: DocumentTemplate) {
        let layout = template.effectiveLayout
        let points: CGFloat = 72 / 25.4 * 1.25
        let gutter = layout.columnSeparationMM * points
        let left = (layout.marginLeftMM ?? template.marginMM) * points
        let right = (layout.marginRightMM ?? template.marginMM) * points
        let available = max(40, width - gutter - 210)
        let marginScale = min(1, available / (left + right))
        let top = (layout.marginTopMM ?? template.marginMM) * points
        let bottom = (layout.marginBottomMM ?? template.marginMM) * points
        let paperHeight = template.paper == "legalpaper" ? 1008.0 : (template.paper == "letterpaper" ? 792.0 : 841.89)
        let pageHeight = paperHeight * 1.25
        let size = NSSize(width: (width - gutter - (left + right) * marginScale) / 2,
                          height: pageHeight - top - bottom)
        guard columnSize != size || self.left != left * marginScale || self.top != top ||
                self.gutter != gutter || self.pageHeight != pageHeight else { return }
        columnSize = size
        self.left = left * marginScale
        self.top = top
        self.gutter = gutter
        self.pageHeight = pageHeight
        if editors.count == 1 { appendColumn() }
        for (index, editor) in editors.enumerated() { place(editor, index: index) }
        resizeCanvas(width: width)
        scheduleLayout()
    }

    private func place(_ editor: NativeTextView, index: Int) {
        let x = left + CGFloat(index % 2) * (columnSize.width + gutter)
        let y = top + CGFloat(index / 2) * pageStride
        editor.frame = NSRect(origin: NSPoint(x: x, y: y), size: columnSize)
        if editor.textContainer?.size != columnSize { editor.textContainer?.size = columnSize }
    }

    private func appendColumn() {
        guard let first = editors.first, let manager else { return }
        let container = NSTextContainer(size: columnSize)
        container.widthTracksTextView = false
        container.heightTracksTextView = false
        manager.addTextContainer(container)
        let editor = NativeTextView(frame: .zero, textContainer: container)
        editor.session = first.session
        editor.pageMode = false
        editor.textContainerInset = .zero
        editor.isVerticallyResizable = false
        editor.isHorizontallyResizable = false
        editor.setAccessibilityLabel(L10n.text("Contenido del documento"))
        update(editor, from: first)
        let index = editors.count
        editors.append(editor)
        place(editor, index: index)
        addSubview(editor)
    }

    private func update(_ editor: NativeTextView, from first: NativeTextView) {
        editor.backgroundColor = first.backgroundColor
        editor.insertionPointColor = first.insertionPointColor
        editor.isContinuousSpellCheckingEnabled = first.isContinuousSpellCheckingEnabled
        editor.isAutomaticSpellingCorrectionEnabled = first.isAutomaticSpellingCorrectionEnabled
        editor.isAutomaticQuoteSubstitutionEnabled = first.isAutomaticQuoteSubstitutionEnabled
        editor.isAutomaticDashSubstitutionEnabled = first.isAutomaticDashSubstitutionEnabled
        editor.isAutomaticLinkDetectionEnabled = first.isAutomaticLinkDetectionEnabled
    }

    func updateEditors() {
        guard let first = editors.first else { return }
        for editor in editors.dropFirst() { update(editor, from: first) }
    }

    private func resizeCanvas(width: CGFloat) {
        let pageCount = (editors.count + 1) / 2
        setFrameSize(NSSize(width: width, height: CGFloat(pageCount) * pageStride - pageGap))
        needsDisplay = true
    }

    private func appendPage() {
        appendColumn()
        appendColumn()
        resizeCanvas(width: frame.width)
    }

    func didCompleteLayout(in container: NSTextContainer?, atEnd: Bool) {
        guard atEnd || container == nil || container === editors.last?.textContainer else { return }
        scheduleLayout()
    }

    private func scheduleLayout() {
        guard !layoutScheduled else { return }
        layoutScheduled = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            guard self.superview != nil else { self.layoutScheduled = false; return }
            self.reconcilePages()
            self.layoutScheduled = false
        }
    }

    func reconcilePages() {
        guard let manager, let last = editors.last?.textContainer else { return }
        let range = manager.glyphRange(for: last)
        if range.length > 0, NSMaxRange(range) < manager.numberOfGlyphs {
            appendPage()
            return
        }
        let lastUsed = editors.lastIndex {
            guard let container = $0.textContainer else { return false }
            return manager.glyphRange(for: container).length > 0 ||
                container === manager.extraLineFragmentTextContainer
        } ?? 0
        let needed = max(2, (lastUsed / 2 + 1) * 2)
        guard needed < editors.count else { return }
        let first = editors[0]
        let selection = first.selectedRange()
        let focused = window?.firstResponder as? NativeTextView
        let removesFocus = focused.map { editors.dropFirst(needed).contains($0) } ?? false
        for index in (needed..<editors.count).reversed() {
            let editor = editors.removeLast()
            editor.finishEquationEditing()
            editor.finishTableEditing()
            editor.removeFromSuperview()
            manager.removeTextContainer(at: index)
        }
        resizeCanvas(width: frame.width)
        let target = editor(for: selection.location) ?? first
        if first.session?.editor?.superview == nil { first.session?.editor = target }
        if removesFocus { target.revealRange(selection) }
    }

    func editor(for character: Int) -> NativeTextView? {
        guard let manager, let length = manager.textStorage?.length, length > 0 else { return editors.first }
        let glyph = manager.glyphIndexForCharacter(at: max(0, min(character, length - 1)))
        while let container = editors.last?.textContainer {
            let range = manager.glyphRange(for: container)
            guard range.length > 0, NSMaxRange(range) <= glyph else { break }
            appendPage()
        }
        if character == length, let end = manager.extraLineFragmentTextContainer?.textView as? NativeTextView { return end }
        return manager.textContainer(forGlyphAt: glyph, effectiveRange: nil)?.textView as? NativeTextView ?? editors.first
    }

    func returnFirstEditor() -> NativeTextView? {
        guard let first = editors.first, let manager else { return nil }
        for index in (1..<editors.count).reversed() {
            editors[index].finishEquationEditing()
            editors[index].finishTableEditing()
            editors[index].removeFromSuperview()
            manager.removeTextContainer(at: index)
        }
        editors = [first]
        first.removeFromSuperview()
        first.isVerticallyResizable = true
        first.autoresizingMask = [.width]
        return first
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.underPageBackgroundColor.setFill()
        dirtyRect.fill()
        guard pageStride > 0 else { return }
        let start = max(0, Int(dirtyRect.minY / pageStride))
        let end = min((editors.count + 1) / 2 - 1, Int(dirtyRect.maxY / pageStride))
        guard start <= end else { return }
        NSColor.textBackgroundColor.setFill()
        for page in start...end {
            NSRect(x: 0, y: CGFloat(page) * pageStride, width: bounds.width, height: pageHeight).fill()
        }
    }
}
