import SwiftUI

/// The Bundu floor: the Mzizi spacing minimums nothing may go under.
///
/// Every value reads from the generated `MziziRoles`, so a registry change
/// arrives by replacing `MziziTokens.swift`, never by editing a number here.
/// The floor is a minimum: a layout may take more air where it needs it,
/// never less.
enum Floor {
    /// Content to its container edge (14).
    static let inset = MziziRoles.spacingInsetFloor

    /// A label to its field, and the rhythm inside a row (7).
    static let gap = MziziRoles.spacingLabelGap

    /// Between two controls, and an icon to its label (9).
    static let controlGap = MziziRoles.spacingControlBetween

    /// Between sibling items: cards, groups (14).
    static let itemGap = MziziRoles.spacingCardGap

    /// The screen edge every tab shares, so all cards line up (17).
    static let page = MziziRoles.spacingPageX

    /// Minimum touch target for any control (45).
    static let hitRegion = MziziRoles.spacingTouch

    /// Corner radius of a card (14).
    static let cardRadius = MziziRoles.radiusCard

    /// The inset every form row keeps, applied once by the app shell.
    static let rowInsets = EdgeInsets(top: gap, leading: inset, bottom: gap, trailing: inset)
}
