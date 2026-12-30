import QtQuick
import QtQuick.Shapes
import qs.config

// Line icons from the design, drawn on a 24 x 24 grid.
Item {
    id: root

    required property string name
    property real size: 17
    property color color: Theme.text
    property real weight: 1.9
    property bool slashed: false

    readonly property var paths: ({
            apps: { fill: "M6.2 4h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2H6.2A2.2 2.2 0 0 1 4 8.800V6.200A2.2 2.2 0 0 1 6.2 4ZM15.2 4h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2h-2.6a2.2 2.2 0 0 1-2.2-2.2V6.200A2.2 2.2 0 0 1 15.2 4ZM6.2 13h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2H6.2A2.2 2.2 0 0 1 4 17.800v-2.6A2.2 2.2 0 0 1 6.2 13ZM15.2 13h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2h-2.6a2.2 2.2 0 0 1-2.2-2.2v-2.6A2.2 2.2 0 0 1 15.2 13Z" },
            clock: { line: "M12 3.500a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17ZM12 7.500V12l3 2" },
            cpu: { line: "M9 6.500h6a2.5 2.5 0 0 1 2.5 2.500v6a2.5 2.5 0 0 1-2.5 2.500H9A2.5 2.5 0 0 1 6.5 15V9A2.5 2.5 0 0 1 9 6.500ZM10 3.500v3M14 3.500v3M10 17.500v3M14 17.500v3M3.5 10h3M3.5 14h3M17.5 10h3M17.5 14h3" },
            memory: { line: "M3.5 7.500h17v8.500h-17ZM8 10.300v3M12 10.300v3M16 10.300v3M7 19v-3M12 19v-3M17 19v-3" },
            headphones: { line: "M4 15v-2.500a8 8 0 0 1 16 0V15", fill: "M5.3 13.500h.4a1.8 1.8 0 0 1 1.8 1.800v2.900a1.8 1.8 0 0 1-1.8 1.800h-.4a1.8 1.8 0 0 1-1.8-1.800v-2.900a1.8 1.8 0 0 1 1.8-1.800ZM18.3 13.500h.4a1.8 1.8 0 0 1 1.8 1.800v2.900a1.8 1.8 0 0 1-1.8 1.800h-.4a1.8 1.8 0 0 1-1.8-1.800v-2.900a1.8 1.8 0 0 1 1.8-1.800Z" },
            speaker: { line: "M4.5 9.500v5h3.500l4.5 4V5.500l-4.5 4ZM16 9a4.5 4.5 0 0 1 0 6M18.5 6.500a8 8 0 0 1 0 11" },
            mic: { line: "M6 11.500a6 6 0 0 0 12 0M12 17.500v3", fill: "M12 3.500a3 3 0 0 1 3 3v4.500a3 3 0 0 1-6 0V6.500a3 3 0 0 1 3-3Z" },
            chat: { line: "M4 12a7.5 7 0 1 1 3.8 6.100L4 19.500l1.2-3.300A6.8 6.8 0 0 1 4 12ZM9 12h.01M12 12h.01M15 12h.01" },
            wifi: { line: "M3 9.500a13 13 0 0 1 18 0M6.3 13a8.3 8.3 0 0 1 11.4 0M9.5 16.400a3.7 3.7 0 0 1 5 0", fill: "M12 18.700a.8.8 0 1 0 0 1.600.8.8 0 0 0 0-1.600Z" },
            bluetooth: { line: "M7 7.500l10 9L12 21V3l5 4.500-10 9" },
            battery: { line: "M5.5 7.500H16a3 3 0 0 1 3 3V14a3 3 0 0 1-3 3H5.500a3 3 0 0 1-3-3v-3.500a3 3 0 0 1 3-3ZM21.5 10.800v3" },
            bell: { line: "M6 16.500V11a6 6 0 0 1 12 0v5.500l1.5 1.500h-15ZM10 20.500a2.3 2.3 0 0 0 4 0" },
            power: { line: "M12 3.500v8M7 6.500a7.5 7.5 0 1 0 10 0" },
            window: { line: "M6 5h12a2.5 2.5 0 0 1 2.5 2.500v9A2.5 2.5 0 0 1 18 19H6a2.5 2.5 0 0 1-2.5-2.500v-9A2.5 2.5 0 0 1 6 5ZM3.5 9.500h17" }
        })
    readonly property var glyph: paths[name] ?? {}

    implicitWidth: Theme.px(size)
    implicitHeight: Theme.px(size)

    Shape {
        width: 24
        height: 24
        scale: root.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: (root.glyph.line ?? "") + (root.slashed ? "M4.5 4.500l15 15" : "")
            }
        }

        ShapePath {
            strokeWidth: -1
            fillColor: root.color
            PathSvg {
                path: root.glyph.fill ?? ""
            }
        }
    }
}
