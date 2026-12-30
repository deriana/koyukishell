import QtQuick
import Quickshell.Io
import qs.config
import qs.services

// A thumbnail of a copied picture, unpacked from the history when first seen.
Image {
    id: root

    required property var entry
    readonly property string path: entry.file || `${Clipboard.thumbDir}/${entry.id}`

    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    sourceSize.width: Theme.px(128)
    source: entry.file ? "file://" + entry.file : ""

    Process {
        running: !root.entry.file
        command: ["sh", "-c", 'mkdir -p -m 700 "$2" && { [ -s "$3" ] || cliphist decode "$1" > "$3"; }', "sh", root.entry.id, Clipboard.thumbDir, root.path]
        onExited: code => {
            if (code === 0)
                root.source = "file://" + root.path;
        }
    }
}
