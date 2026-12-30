import QtQuick
import qs.config

Text {
    property real size: 15

    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Theme.px(size)
    font.weight: Font.Bold
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
