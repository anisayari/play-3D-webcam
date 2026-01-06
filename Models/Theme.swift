import SwiftUI

enum Theme {
    static let bg = Color.white
    static let fg = Color.black
    static let muted = Color.black.opacity(0.6)
    static let line = Color.black
    static let fontBody = Font.custom("Avenir Next", size: 14)
    static let fontTitle = Font.custom("Avenir Next", size: 18).weight(.bold)
    static let fontHeadline = Font.custom("Avenir Next", size: 15).weight(.semibold)
    static let fontSubheadline = Font.custom("Avenir Next", size: 13)
    static let fontCaption = Font.custom("Avenir Next", size: 11)
}
