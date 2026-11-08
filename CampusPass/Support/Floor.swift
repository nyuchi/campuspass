import SwiftUI

/// The Bundu floor — the Mzizi spacing minimums nothing may go under.
///
/// One source of truth for layout rhythm, beside the colour tokens in
/// `Brand`. Views stop inventing their own insets and gaps: the app shell
/// applies `rowInsets` to every form row, and each view reads its spacing
/// from here.
///
/// - `inset` 14 — content to its container edge (screen, card, list row).
/// - `gap` 7 — between adjacent controls, a label and its field, and
///   sibling items in a list or grid.
/// - `hitRegion` 49 — minimum interactive target for any tappable control.
///
/// The floor is a minimum: a layout may take more air where it genuinely
/// needs it (a hero card, a scanner footer clearing a gradient), never
/// less. Typographic lockups (a title over its subtitle) follow text
/// leading, not these gaps.
enum Floor {
    /// Text/content to its container edge.
    static let inset: CGFloat = 14

    /// Between adjacent interactive controls; a label and its field;
    /// sibling items.
    static let gap: CGFloat = 7

    /// Minimum hit region for any interactive element.
    static let hitRegion: CGFloat = 49

    /// The list-row inset every form row keeps: `inset` to the leading and
    /// trailing edges, `gap` of vertical rhythm inside the row. Applied
    /// once by the app shell — individual rows never repeat it.
    static let rowInsets = EdgeInsets(top: gap, leading: inset, bottom: gap, trailing: inset)
}
