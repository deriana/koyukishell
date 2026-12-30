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
    property int bars: 3 // wifi only: how many arcs to draw

    readonly property var paths: ({
            apps: { fill: "M6.2 4h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2H6.2A2.2 2.2 0 0 1 4 8.800V6.200A2.2 2.2 0 0 1 6.2 4ZM15.2 4h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2h-2.6a2.2 2.2 0 0 1-2.2-2.2V6.200A2.2 2.2 0 0 1 15.2 4ZM6.2 13h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2H6.2A2.2 2.2 0 0 1 4 17.800v-2.6A2.2 2.2 0 0 1 6.2 13ZM15.2 13h2.6a2.2 2.2 0 0 1 2.2 2.2v2.6a2.2 2.2 0 0 1-2.2 2.2h-2.6a2.2 2.2 0 0 1-2.2-2.2v-2.6A2.2 2.2 0 0 1 15.2 13Z" },
            record: { line: "M12 3.500a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17Z", fill: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8Z" },
            drop: { line: "M12 3.500c3.500 4 6 6.800 6 10.200a6 6 0 0 1-12 0c0-3.400 2.500-6.200 6-10.200ZM9 14a3 3 0 0 0 3 3" },
            smile: { line: "M12 3.500a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17ZM8.500 14a4 4 0 0 0 7 0M9 9.500h.01M15 9.500h.01" },
            clock: { line: "M12 3.500a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17ZM12 7.500V12l3 2" },
            cpu: { line: "M9 6.500h6a2.5 2.5 0 0 1 2.5 2.500v6a2.5 2.5 0 0 1-2.5 2.500H9A2.5 2.5 0 0 1 6.5 15V9A2.5 2.5 0 0 1 9 6.500ZM10 3.500v3M14 3.500v3M10 17.500v3M14 17.500v3M3.5 10h3M3.5 14h3M17.5 10h3M17.5 14h3" },
            memory: { line: "M3.5 7.500h17v8.500h-17ZM8 10.300v3M12 10.300v3M16 10.300v3M7 19v-3M12 19v-3M17 19v-3" },
            headphones: { line: "M4 15v-2.500a8 8 0 0 1 16 0V15", fill: "M5.3 13.500h.4a1.8 1.8 0 0 1 1.8 1.800v2.900a1.8 1.8 0 0 1-1.8 1.800h-.4a1.8 1.8 0 0 1-1.8-1.800v-2.900a1.8 1.8 0 0 1 1.8-1.800ZM18.3 13.500h.4a1.8 1.8 0 0 1 1.8 1.800v2.900a1.8 1.8 0 0 1-1.8 1.800h-.4a1.8 1.8 0 0 1-1.8-1.800v-2.900a1.8 1.8 0 0 1 1.8-1.800Z" },
            speaker: { line: "M4.5 9.500v5h3.500l4.5 4V5.500l-4.5 4ZM16 9a4.5 4.5 0 0 1 0 6M18.5 6.500a8 8 0 0 1 0 11" },
            mic: { line: "M6 11.500a6 6 0 0 0 12 0M12 17.500v3", fill: "M12 3.500a3 3 0 0 1 3 3v4.500a3 3 0 0 1-6 0V6.500a3 3 0 0 1 3-3Z" },
            chat: { line: "M4 12a7.5 7 0 1 1 3.8 6.100L4 19.500l1.2-3.300A6.8 6.8 0 0 1 4 12ZM9 12h.01M12 12h.01M15 12h.01" },
            wifi: { fill: "M12 18.700a.8.8 0 1 0 0 1.600.8.8 0 0 0 0-1.600Z" },
            bluetooth: { line: "M7 7.500l10 9L12 21V3l5 4.500-10 9" },
            battery: { line: "M5.5 7.500H16a3 3 0 0 1 3 3V14a3 3 0 0 1-3 3H5.500a3 3 0 0 1-3-3v-3.500a3 3 0 0 1 3-3ZM21.5 10.800v3" },
            bell: { line: "M6 16.500V11a6 6 0 0 1 12 0v5.500l1.5 1.500h-15ZM10 20.500a2.3 2.3 0 0 0 4 0" },
            power: { line: "M12 3.500v8M7 6.500a7.5 7.5 0 1 0 10 0" },
            sun: { line: "M12 3.500v1.500M12 19v1.500M3.5 12H5M19 12h1.500M6 6l1 1M17 17l1 1M18 6l-1 1M7 17l-1 1", fill: "M12 7a5 5 0 1 0 0 10 5 5 0 0 0 0-10Z" },
            moon: { line: "M19.5 14.200A8 8 0 0 1 9.8 4.500a8 8 0 1 0 9.7 9.700Z" },
            contrast: { line: "M12 3.500a8.5 8.5 0 1 0 0 17 8.5 8.5 0 0 0 0-17ZM12 3.500v17M15 5.200v13.600M18 8v8" },
            plane: { line: "M12 3.500c1 0 1.500 1 1.500 2.500v3.500l7 4v2l-7-2v4l2 1.500v1.500l-3.500-1-3.500 1v-1.500l2-1.500v-4l-7 2v-2l7-4V6c0-1.500.5-2.500 1.500-2.500Z" },
            picture: { line: "M6 4.500h12A2.5 2.5 0 0 1 20.5 7v10a2.5 2.5 0 0 1-2.5 2.500H6A2.5 2.5 0 0 1 3.5 17V7A2.5 2.5 0 0 1 6 4.500ZM3.8 16.500 9 11.500l4 4 2.500-2.200 4.700 4M15.5 8.800h.01" },
            sliders: { line: "M4 7.500h8M16.5 7.500H20M4 16.500h3.500M12 16.500h8M14.2 5.200a2.3 2.3 0 1 0 0 4.600 2.3 2.3 0 0 0 0-4.600ZM9.8 14.200a2.3 2.3 0 1 0 0 4.600 2.3 2.3 0 0 0 0-4.600Z" },
            package: { line: "M12 3.500 19.5 7.500v9L12 20.500 4.5 16.500v-9ZM4.7 7.700 12 11.700l7.300-4M12 11.700v8.500" },
            lock: { line: "M7.5 10.500h9a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2h-9a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2ZM8.5 10.500V8a3.5 3.5 0 0 1 7 0v2.500" },
            logout: { line: "M10 4.500H7a2.5 2.5 0 0 0-2.500 2.500v10A2.5 2.5 0 0 0 7 19.500h3M14.5 8l4 4-4 4M18.5 12H10" },
            restart: { line: "M19.5 12a7.5 7.5 0 1 1-2.200-5.300L19.5 9M19.5 4.500V9H15" },
            shutdown: { line: "M12 4v7.500M7.2 7a7.5 7.5 0 1 0 9.600 0" },
            arrow: { line: "M5 12h14M13 6l6 6-6 6" },
            left: { line: "M14.5 6.500 9 12l5.500 5.500" },
            right: { line: "M9.5 6.500 15 12l-5.500 5.500" },
            down: { line: "M6.5 9.500 12 15l5.500-5.500" },
            close: { line: "M7 7l10 10M17 7 7 17" },
            music: { line: "M9 17.500V6l10-2v11.500M9 17.500a2.7 2.7 0 1 1-5.400 0 2.7 2.7 0 0 1 5.400 0ZM19 15.500a2.7 2.7 0 1 1-5.400 0 2.7 2.7 0 0 1 5.400 0Z" },
            play: { line: "M8.5 7v10l8-5Z", fill: "M8.5 7v10l8-5Z" },
            pause: { line: "M8.5 7v10M15.5 7v10" },
            previous: { line: "M18 6.500v11L9.5 12ZM6.5 6.500v11", fill: "M18 6.500v11L9.5 12Z" },
            next: { line: "M6 6.500v11l8.500-5.500ZM17.5 6.500v11", fill: "M6 6.500v11l8.500-5.500Z" },
            search: { line: "M10.5 4a6.5 6.5 0 1 0 0 13 6.5 6.5 0 0 0 0-13ZM15.5 15.500 20.5 20.500" },
            eye: { line: "M2.5 12c2.500-4.300 5.700-6.500 9.500-6.500s7 2.200 9.500 6.500c-2.500 4.300-5.700 6.500-9.500 6.500S5 16.300 2.5 12ZM12 9.200a2.8 2.8 0 1 0 0 5.600 2.8 2.8 0 0 0 0-5.600Z" },
            keyboard: { line: "M5.5 6.500h13a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2ZM7.5 10.500h.01M10.5 10.500h.01M13.5 10.500h.01M16.5 10.500h.01M9 14h6" },
            mouse: { line: "M12 3.500a5 5 0 0 1 5 5v7a5 5 0 0 1-10 0v-7a5 5 0 0 1 5-5ZM12 7v3" },
            phone: { line: "M9 3.500h6a2 2 0 0 1 2 2v13a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2v-13a2 2 0 0 1 2-2ZM11.500 17.500h1" },
            gamepad: { line: "M8 7.500h8a5 5 0 0 1 4.900 4.200l.6 3.600a2.300 2.300 0 0 1-4.100 1.800L16 15.500H8l-1.400 1.600a2.300 2.300 0 0 1-4.100-1.800l.6-3.600A5 5 0 0 1 8 7.500ZM8.500 10v3M7 11.500h3M15.500 11.500h.01" },
            gauge: { line: "M5.500 18a8.500 8.500 0 1 1 13 0M12 14l3.500-4.500" },
            leaf: { line: "M7.5 17.500C4 12 8 5 19.500 5c.5 11-6 16-12 12.500ZM4.500 20c2-4 5-7 9.500-9.500" },
            balance: { line: "M12 4v16M8.5 20h7M5.500 7h13M5.500 7 3 13a2.800 2.800 0 0 0 5 0ZM18.500 7 16 13a2.800 2.800 0 0 0 5 0Z" },
            bolt: { line: "M13 3.500 5.500 13.500H11.500l-.5 7 7.500-10H12.500Z" },
            lines: { line: "M5 7h14M5 12h14M5 17h8" },
            link: { line: "M10 14a4 4 0 0 0 5.700 0l3-3a4 4 0 0 0-5.700-5.700l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1-1" },
            pin: { line: "M8.500 4.500h7l-1 6 3 3.500h-11l3-3.500ZM12 14v6" },
            pinned: { line: "M8.500 4.500h7l-1 6 3 3.500h-11l3-3.500ZM12 14v6", fill: "M8.500 4.500h7l-1 6 3 3.500h-11l3-3.500Z" },
            window: { line: "M6 5h12a2.5 2.5 0 0 1 2.5 2.500v9A2.5 2.5 0 0 1 18 19H6a2.5 2.5 0 0 1-2.5-2.500v-9A2.5 2.5 0 0 1 6 5ZM3.5 9.500h17" }
        })
    readonly property var wifiArcs: ["", "M9.5 16.400a3.7 3.7 0 0 1 5 0", "M6.3 13a8.3 8.3 0 0 1 11.4 0", "M3 9.500a13 13 0 0 1 18 0"]
    readonly property var glyph: name === "wifi" ? ({ line: wifiArcs.slice(0, bars + 1).join(""), fill: paths.wifi.fill }) : paths[name] ?? {}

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
