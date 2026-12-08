import QtQuick
import qs.Commons
import qs.Commons as Commons

// One battery line in the popup: icon, name, bar, percent.
Item {
  id: row
  property string icon: ""
  property string title: ""
  property var part: null
  property string emptyText: "–"
  property int threshold: 15
  property color fg: Commons.Color.foreground
  property string fontFamily: Style.font.family
  readonly property bool has: !!part
  readonly property bool low: has && !part.charging && part.level <= row.threshold

  width: parent ? parent.width : 0
  height: Style.space(30)

  Text {
    id: rowIcon
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(22)
    textFormat: Text.PlainText
    text: row.icon
    color: row.fg
    font.family: row.fontFamily
    font.pixelSize: Style.font.heading
  }

  Text {
    id: rowTitle
    anchors.left: rowIcon.right
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(58)
    textFormat: Text.PlainText
    text: row.title
    color: row.fg
    font.family: row.fontFamily
    font.pixelSize: Style.font.body
  }

  Rectangle {
    id: track
    visible: row.has
    anchors.left: rowTitle.right
    anchors.right: rowValue.left
    anchors.rightMargin: Style.space(10)
    anchors.verticalCenter: parent.verticalCenter
    height: Style.space(8)
    radius: height / 2
    color: Qt.rgba(row.fg.r, row.fg.g, row.fg.b, 0.15)

    Rectangle {
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: row.has ? Math.max(height, parent.width * row.part.level / 100) : 0
      radius: parent.radius
      color: row.low ? Commons.Color.urgent : Commons.Color.accent
      Behavior on width { NumberAnimation { duration: Style.duration(250) } }
    }
  }

  Text {
    id: rowValue
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: row.has ? Style.space(62) : implicitWidth
    horizontalAlignment: Text.AlignRight
    textFormat: Text.PlainText
    text: row.has ? row.part.level + " %" + (row.part.charging ? " ⚡" : "") : row.emptyText
    color: row.low ? Commons.Color.urgent : (row.has ? row.fg : Qt.darker(row.fg, 1.6))
    font.family: row.fontFamily
    font.pixelSize: Style.font.body
    font.bold: row.has
  }
}
