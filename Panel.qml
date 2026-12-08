import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Popup under the bar widget: left, right and case as bars with charge state.
Panel {
  id: root
  moduleName: "io.github.oosnoxxoo.nothing-ear"
  ipcTarget: "io.github.oosnoxxoo.nothing-ear"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  readonly property var info: hostWidget ? hostWidget.info : null
  readonly property bool connected: !!(info && info.connected)
  readonly property bool busy: !!(hostWidget && hostWidget.busy)
  readonly property int threshold: hostWidget ? hostWidget.lowThreshold : 15
  readonly property color fg: root.bar ? root.bar.foreground : Commons.Color.foreground
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  function open() {
    root.controller.show()
    if (hostWidget) hostWidget.refresh()
  }
  function openFromHotkey() { open() }
  function close() { root.controller.hide() }
  function toggle() { if (root.opened) root.close(); else root.open() }
  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(320))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      onCloseRequested: root.close()
      onReturnRequested: if (root.hostWidget) root.hostWidget.refresh()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        width: parent.width
        spacing: Style.space(10)

        // Header: name + status
        Column {
          width: parent.width
          spacing: Style.space(2)

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: root.info && root.info.name ? root.info.name : "Nothing Ear"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
            elide: Text.ElideRight
          }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: !root.connected ? "Nicht verbunden"
              : root.busy ? "Wird aktualisiert …"
              : root.info.source === "bluez" ? "Nur Gesamtwert – Steuerkanal belegt (EarA / Ear web offen?)"
              : "Verbunden" + (root.hostWidget && root.hostWidget.lastUpdate ? "  ·  Stand " + root.hostWidget.lastUpdate : "")
            color: Qt.darker(root.fg, 1.4)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            wrapMode: Text.Wrap
          }
        }

        PanelSeparator { width: parent.width }

        Column {
          width: parent.width
          spacing: Style.space(2)
          visible: root.connected && root.info.source !== "bluez"

          BatteryRow { fg: root.fg; fontFamily: root.fontFamily; threshold: root.threshold; icon: "󰋎"; title: "Links"; part: root.info ? root.info.left : null; emptyText: "im Case" }
          BatteryRow { fg: root.fg; fontFamily: root.fontFamily; threshold: root.threshold; icon: "󰋎"; title: "Rechts"; part: root.info ? root.info.right : null; emptyText: "im Case" }
          BatteryRow { fg: root.fg; fontFamily: root.fontFamily; threshold: root.threshold; icon: "󰏔"; title: "Case"; part: root.info ? root.info["case"] : null; emptyText: "keine Daten" }
        }

        BatteryRow {
          fg: root.fg; fontFamily: root.fontFamily; threshold: root.threshold
          visible: root.connected && root.info.source === "bluez"
          icon: "󰋋"; title: "Gesamt"
          part: root.info && root.info.overall !== null && root.info.overall !== undefined
            ? { level: root.info.overall, charging: false } : null
        }

        PanelSeparator { width: parent.width }

        // Footer actions
        Row {
          spacing: Style.space(16)

          Repeater {
            model: [
              { label: "󰑐  Aktualisieren", action: "refresh" },
              { label: "󰂯  Bluetooth", action: "bluetooth" }
            ]

            Text {
              required property var modelData
              textFormat: Text.PlainText
              text: modelData.label
              color: hover.hovered ? Commons.Color.accent : root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
              opacity: modelData.action === "refresh" && root.busy ? 0.5 : 1

              HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
              TapHandler {
                onTapped: {
                  if (modelData.action === "refresh") {
                    if (root.hostWidget) root.hostWidget.refresh()
                  } else {
                    root.close()
                    Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "omarchy.bluetooth", "{}"])
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
