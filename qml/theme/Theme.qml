pragma Singleton
import QtQuick

QtObject {
    id: theme

    // --- Balanced Cool-Mist Frosted Backdrop (gives white glass buttons crisp contrast) ---
    readonly property color bgMeshTopLeft: "#DCE2EC"
    readonly property color bgMeshMid: "#E4E9F1"
    readonly property color bgMeshBottomRight: "#D4DBE6"

    // Subtle Soft-White & Mist Blooms (gentle depth without dark muddy patches)
    readonly property color orbViolet: "#66CBD5E1"       // Soft silver-slate mist
    readonly property color orbAzure: "#8CFFFFFF"        // Pure frosted white bloom
    readonly property color orbCyan: "#73E2E8F0"         // Cool ice highlight

    // --- White Frosted Glass Surface Fills ---
    readonly property color glassSurface: "#8CFFFFFF"         // 55% crisp white frosted button/card
    readonly property color glassSurfaceElevated: "#B8FFFFFF" // 72% elevated / hover white frost
    readonly property color glassSurfaceSubtle: "#52FFFFFF"   // 32% recessed track / subtle container
    readonly property color glassModalFill: "#E0FFFFFF"       // 88% high-legibility frosted modal
    readonly property color glassDockFill: "#7AFFFFFF"        // 48% floating bottom dock

    // Backward-compatible aliases
    readonly property color neuBase: "#8CFFFFFF"
    readonly property color neuDarkShadow: "#290F172A"
    readonly property color neuLightShadow: "#FFFFFFFF"
    readonly property color surfaceCard: "#8CFFFFFF"
    readonly property color surfaceHint: "#59FFFFFF"

    // --- Directional Specular Rim & Hairline Borders ---
    readonly property color specularTopLeft: "#FFFFFFFF"      // Pure crisp white light catch
    readonly property color specularMid: "#99FFFFFF"          // Mid-edge refraction
    readonly property color specularBottomRight: "#5994A3B8"  // Subtle bottom-right edge

    readonly property color borderDefault: "#80CBD5E1"
    readonly property color borderSubtle: "#99FFFFFF"
    readonly property color borderFocus: "#2563EB"

    // --- Soft Ambient Shadows ---
    readonly property color ambientShadow: "#260F172A"
    readonly property color modalShadow: "#380F172A"

    // --- High-Contrast Typography ---
    readonly property color textPrimary: "#0F172A"
    readonly property color textSecondary: "#1E293B"
    readonly property color textBody: "#1E293B"
    readonly property color textMuted: "#334155"
    readonly property color textSubtle: "#475569"
    readonly property color textPlaceholder: "#64748B"

    // --- Semantic Status & Crypto Accents ---
    readonly property color dangerHover: "#DC2626"
    readonly property color dangerBg: "#26EF4444"
    readonly property color dangerBorder: "#80FCA5A5"

    readonly property color successText: "#15803D"
    readonly property color successBg: "#2622C55E"
    readonly property color successBorder: "#8086EFAC"

    readonly property color warningText: "#B45309"
    readonly property color warningBg: "#2EF59E0B"
    readonly property color warningBorder: "#80FCD34D"

    // PQ (Post-Quantum / Storage) Accents
    readonly property color pqAccent: "#6D28D9"
    readonly property color pqBadgeBg: "#268B5CF6"
    readonly property color pqPillBg: "#218B5CF6"
    readonly property color pqPillBorder: "#80C4B5FD"
    readonly property color pqPillText: "#5B21B6"

    // X25519 (Sharing / Classic) Accents
    readonly property color x25519Accent: "#1D4ED8"
    readonly property color x25519BadgeBg: "#263B82F6"
    readonly property color x25519PillBg: "#213B82F6"
    readonly property color x25519PillBorder: "#8093C5FD"
    readonly property color x25519PillText: "#1E40AF"

    // --- Radii ---
    readonly property int radiusWindow: 20
    readonly property int radiusCard: 16
    readonly property int radiusButton: 13
    readonly property int radiusInput: 11
    readonly property int radiusSmall: 9

    // --- Material Symbols Font ---
    readonly property FontLoader materialFont: FontLoader {
        source: Qt.resolvedUrl("../../fonts/MaterialSymbolsRounded_28pt-Light.ttf")
        onStatusChanged: {
            if (status === FontLoader.Error) {
                console.error("Failed to load MaterialSymbolsRounded_28pt-Light.ttf! Check filename in fonts/ folder.")
            }
        }
    }

    readonly property string materialFontFamily: materialFont.name

    // --- App UI Variable Font ---
    readonly property FontLoader robotoFont: FontLoader {
        source: Qt.resolvedUrl("../../fonts/JetBrainsMono-VariableFont_wght.ttf")
        onStatusChanged: {
            if (status === FontLoader.Error) {
                console.error("Failed to load JetBrainsMono variable font! Check filename in fonts/ folder.")
            }
        }
    }

    readonly property string fontFamily: robotoFont.name
}
