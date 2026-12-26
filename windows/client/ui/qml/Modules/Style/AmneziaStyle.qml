pragma Singleton

import QtQuick
import QtCore as Core

QtObject {
    id: style
    readonly property bool windows: Qt.platform.os === "windows"
    readonly property bool expressive: windows || Qt.platform.os === "android"
    property Core.Settings preferences: Core.Settings {
        category: "AlzheimerAppearance"
        property string windowsUsage: "{}"
        property int paletteIndex: 1
        property bool lightMode: false
        property bool reduceMotion: false
        property bool useTcpProbe: true
        property bool measureLatency: false
        property string locationsJson: "{}"
        property string flagsJson: "{}"
    }
    signal editLocation(string account, string code, string label, string icon)
    property bool editorVisible: false
    property bool selectingImage: false
    property var dashboard: ({})
    readonly property string systemAccent: dashboard.monet || "#C9B4FF"
    readonly property var palette: ["#FDBA74", "#C9B4FF", "#9DCAFF", "#9DE5BA", "#FFA986", systemAccent]
    readonly property int selected: Math.min(palette.length - 1, Math.max(0, preferences.paletteIndex))
    readonly property bool light: expressive && preferences.lightMode
    readonly property bool motion: !expressive || (!preferences.reduceMotion && !dashboard.reduceMotion)
    readonly property color accent: light ? Qt.darker(palette[selected], 2.22) : palette[selected]
    readonly property color companion: ["#B1F5D2", "#CCFF91", "#A5F3E5", "#E7EE97", "#FFDB83", "#C3F5DB"][selected]
    readonly property bool dark: selected === 0
    function settingsMap(raw) {
        try {
            const parsed = JSON.parse(raw)
            if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) return parsed
        } catch (error) {}
        return {}
    }
    readonly property var flags: settingsMap(preferences.flagsJson)

    readonly property var locations: settingsMap(preferences.locationsJson)
    readonly property color plumBase: !light && selected === 1 ? "#241022" : color.bgBase
    readonly property color plumPanel: !light && selected === 1 ? "#48233C" : color.bgSurfaceAlt
    readonly property color plumFill: light ? accent : selected === 1 ? "#7045B2" : Qt.darker(accent, 2.35)
    function localInfo(id, code) {
        return (locations[id] || {})[code] || {}
    }
    function changeLocation(id, code, value) {
        if (!id || !code) return
        const next = Object.assign({}, locations)
        const group = Object.assign({}, next[id] || {})
        if (value) group[code] = value
        else delete group[code]
        if (Object.keys(group).length) next[id] = group
        else delete next[id]
        preferences.locationsJson = JSON.stringify(next)

    }
    readonly property int overrideCount: Object.keys(locations).reduce((sum, id) => sum + Object.keys(locations[id] || {}).length, 0) + Object.keys(flags).length
    function resetOverrides() {
        preferences.locationsJson = "{}"
        preferences.flagsJson = "{}"

    }
    function usageTime(ms) {
        const s = Math.max(0, Math.floor(ms / 1000))
        const ru = LanguageUiController.currentLanguageName === "Русский"
        if (s < 60) return s + (ru ? " с" : " s")
        if (s < 3600) return Math.floor(s / 60) + (ru ? " мин " : " min ") + s % 60 + (ru ? " с" : " s")
        return Math.floor(s / 3600) + (ru ? " ч " : " h ") + Math.floor(s / 60) % 60 + (ru ? " мин" : " min")
    }
    function setFlag(id, code) {
        if (!id) return
        const next = Object.assign({}, flags)
        if (code) next[id] = code
        else delete next[id]
        preferences.flagsJson = JSON.stringify(next)
    }

    function tone(base, opacity) {
        return Qt.tint(base, Qt.alpha(accent, opacity))
    }

    property QtObject color: QtObject {
        readonly property color transparent: 'transparent'

        readonly property color textPrimary: style.light ? '#261E30' : style.expressive ? (style.tone('#FFFFFF', 0.14)) : '#FAFAFA'
        readonly property color textSecondary: style.light ? '#413749' : style.expressive ? (style.tone('#EBEBF2', 0.17)) : '#E4E4E7'
        readonly property color textTertiary: style.light ? '#56495D' : style.expressive ? (style.tone('#C0C0C7', 0.25)) : '#A1A1AA'
        readonly property color textQuaternary: style.light ? '#65576A' : style.expressive ? '#A89EBA' : '#86868F'
        readonly property color textInverted: style.light ? '#FFFFFF' : style.expressive ? '#1C1931' : '#09090B'
        readonly property color textAccent: style.expressive ? (style.accent) : '#FDBA74'
        readonly property color textInfoInverse: '#0369A1'
        readonly property color textStaticWhite: '#FFFFFF'

        readonly property color bgBase: style.light ? '#FFFAFF' : style.expressive ? (style.dark ? '#101012' : style.selected === 1 ? '#241022' : style.tone('#09090F', 0.045)) : '#101012'
        readonly property color bgSurface: style.light ? '#F5EFF9' : style.expressive ? (style.selected === 1 ? '#34192D' : style.tone('#101014', 0.075)) : '#18181B'
        readonly property color bgSurfaceAlt: style.light ? '#EDE4F6' : style.expressive ? (style.selected === 1 ? '#48233C' : style.tone('#16161B', 0.10)) : '#1F1F23'
        readonly property color bgSheet: style.light ? '#F7F1FA' : style.expressive ? (style.tone('#141419', 0.11)) : '#313136'
        readonly property color bgPanel: style.light ? '#E7DDEF' : style.expressive ? (style.tone('#1E1E25', 0.14)) : '#3F3F46'
        readonly property color bgPanelAlt: style.light ? '#D9CFE2' : style.expressive ? '#504462' : '#52525B'
        readonly property color bgOverlay: '#8009090B'
        readonly property color bgStateLayer: style.light ? '#14240A35' : '#14FAFAFA'
        readonly property color bgStateLayerPressed: style.light ? '#28240A35' : '#1AFAFAFA'
        readonly property color bgStateLayerAccent: style.expressive ? (Qt.alpha(style.accent, 0.11)) : '#14FDBA74'
        readonly property color bgSurfaceInverse: '#E4E4E7'
        readonly property color bgSurfaceInverseAlt: '#D4D4D8'
        readonly property color bgControlTrack: style.light ? '#DEDAE9' : style.expressive ? '#39304D' : '#1F1F23'
        readonly property color bgField: style.light ? '#FDF9FF' : style.expressive ? (style.tone('#15151A', 0.12)) : '#1F1F23'
        readonly property color bgSelected: style.light ? '#DCD0EB' : style.expressive ? (style.tone('#17161D', 0.30)) : '#1F1F23'
        readonly property color bgAccentSubtle: style.expressive ? (Qt.alpha(style.accent, 0.19)) : '#4DD97706'
        readonly property color bgStaticWhite: '#FFFFFF'

        readonly property color bgAction: style.expressive ? (style.accent) : '#E4E4E7'
        readonly property color bgActionHover: style.expressive ? (Qt.lighter(style.accent, 1.1)) : '#D4D4D8'
        readonly property color bgActionPress: style.expressive ? (Qt.darker(style.accent, 1.13)) : '#A1A1AA'

        readonly property color borderFaint: style.light ? '#CBBAD9' : style.expressive ? style.tone('#302832', 0.26) : '#313136'
        readonly property color borderSoft: style.light ? '#BCA8CD' : style.expressive ? style.tone('#362E3C', 0.34) : '#3F3F46'
        readonly property color borderMedium: style.light ? '#BBAAC8' : style.expressive ? (style.tone('#33333B', 0.24)) : '#52525B'
        readonly property color borderBold: style.light ? '#877398' : style.expressive ? '#AB9BC3' : '#A1A1AA'
        readonly property color borderEmphasis: style.light ? '#524161' : style.expressive ? '#E6DBFA' : '#E4E4E7'
        readonly property color borderAccent: style.expressive ? (style.accent) : '#FDBA74'
        readonly property color borderField: style.expressive ? '#77698C' : '#52525B'
        readonly property color borderFocus: style.light ? '#62467A' : style.expressive ? (style.accent) : '#E4E4E7'

        readonly property color accentLight: style.expressive ? (style.accent) : '#FDBA74'
        readonly property color accentDefault: style.expressive ? (style.accent) : '#F59E0B'
        readonly property color accentDark: style.expressive ? (Qt.darker(style.accent, 1.48)) : '#D97706'
        readonly property color accentDeep: style.expressive ? (Qt.darker(style.accent, 2.6)) : '#78350F'

        readonly property color statusDestructive: style.light ? '#A61F39' : '#F87171'
        readonly property color statusWarning: style.light ? '#855400' : '#EAB308'
        readonly property color statusSuccess: style.light ? '#226339' : style.expressive ? (style.companion) : '#4ADE80'

        readonly property color promoRecommendation: '#A78BFA'
        readonly property color promoUpdate: '#38BDF8'
        readonly property color promoOverlay: '#148B5CF6'
        readonly property color promoPink: '#DB2777'
        readonly property color promoPinkDeep: '#9D174D'

        readonly property color iconDefault: style.light ? '#372942' : style.expressive ? '#E6DFF3' : '#E4E4E7'
        readonly property color iconSecondary: style.light ? '#52435E' : style.expressive ? '#CBC2DD' : '#A1A1AA'
        readonly property color iconTertiary: style.expressive ? '#504462' : '#3F3F46'
        readonly property color iconInverted: style.light ? '#FFFFFF' : style.expressive ? '#1C1931' : '#09090B'

        readonly property color shadowLayer1: '#26000000'
        readonly property color shadowLayer2: '#4D000000'
        readonly property color shadowGlow: style.expressive ? (style.accent) : '#FBB751'
    }
}
