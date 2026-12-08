import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Nothing Ear battery: "󰋋 L 80 R 75 C 60" in the bar.
// Left click: refresh now · Right click: notification with details.
BarWidget {
  id: root
  moduleName: "io.github.oosnoxxoo.nothing-ear"

  readonly property int intervalSec: Math.max(15, Number(setting("refreshIntervalSec", 60)) || 60)
  readonly property bool hideWhenDisconnected: setting("hideWhenDisconnected", true) !== false
  readonly property bool showCase: setting("showCase", true) !== false
  readonly property string mac: String(setting("mac", "") || "")
  readonly property int channel: Number(setting("channel", 15)) || 15
  readonly property string helperPath: decodeURIComponent(String(Qt.resolvedUrl("nothing_battery.py")).replace(/^file:\/\//, ""))

  property var info: ({ ok: false, connected: false })
  property string lastError: ""

  readonly property bool connected: info && info.connected === true
  readonly property var budLeft: info ? info.left : null
  readonly property var budRight: info ? info.right : null
  readonly property var caseBat: info ? info["case"] : null

  function fmt(tag, part) {
    if (!part) return ""
    return tag + " " + part.level + (part.charging ? "⚡" : "")
  }

  readonly property string label: {
    if (!connected) return ""
    if (info.source === "bluez") return info.overall !== null && info.overall !== undefined ? info.overall + "%" : "?"
    var parts = [fmt("L", budLeft), fmt("R", budRight)]
    if (showCase) parts.push(fmt("C", caseBat))
    return parts.filter(function(p) { return p !== "" }).join("  ")
  }

  readonly property int lowest: {
    var vals = []
    if (budLeft) vals.push(budLeft.level)
    if (budRight) vals.push(budRight.level)
    return vals.length ? Math.min.apply(null, vals) : 100
  }

  readonly property string tooltip: {
    if (!connected) return "Nothing Ear: nicht verbunden"
    var lines = [String(info.name || "Nothing Ear")]
    if (info.source === "bluez") {
      lines.push("Gesamt: " + (info.overall !== undefined ? info.overall + "%" : "?"))
      lines.push("(Einzelwerte nicht lesbar – läuft Nothing X / EarA o.ä.?)")
    } else {
      if (budLeft) lines.push("Links:  " + budLeft.level + "%" + (budLeft.charging ? "  ⚡ lädt" : ""))
      if (budRight) lines.push("Rechts: " + budRight.level + "%" + (budRight.charging ? "  ⚡ lädt" : ""))
      if (caseBat) lines.push("Case:   " + caseBat.level + "%" + (caseBat.charging ? "  ⚡ lädt" : ""))
      else lines.push("Case:   – (nur sichtbar, solange ein Bud im Case ist)")
    }
    lines.push("")
    lines.push("Klick: aktualisieren  ·  Rechtsklick: Benachrichtigung")
    return lines.join("\n")
  }

  readonly property int lowThreshold: Number(setting("lowThreshold", 15)) || 15
  readonly property bool notifyLow: setting("notifyLow", true) !== false
  // Which buds already got a warning; reset once they charge or recover.
  property var warned: ({ left: false, right: false })

  function checkLow(key, labelText, part) {
    if (!part) return
    var w = warned
    if (part.charging || part.level > lowThreshold + 5) {
      w[key] = false
    } else if (part.level < lowThreshold && !w[key]) {
      w[key] = true
      if (notifyLow) {
        Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Nothing Ear",
          "󰋋 Nothing Ear: Akku niedrig",
          labelText + " nur noch " + part.level + " % – ab ins Case!"])
      }
    }
    warned = w
  }

  function refresh() {
    if (proc.running) return
    var cmd = ["python3", helperPath, "--channel", String(channel)]
    if (mac !== "") cmd.push("--mac", mac)
    proc.command = cmd
    proc.running = true
  }

  function apply(text) {
    try {
      const parsed = JSON.parse(String(text || "").trim())
      // Keep the last good per-bud values if a single poll falls back.
      if (parsed.source === "bluez" && info && info.source === "rfcomm" && info.mac === parsed.mac) return
      info = parsed
      lastError = ""
      lastUpdate = Qt.formatTime(new Date(), "HH:mm:ss")
      checkLow("left", "Links", info.left)
      checkLow("right", "Rechts", info.right)
    } catch (e) {
      lastError = String(e)
    }
  }

  property string lastUpdate: ""
  readonly property bool busy: proc.running

  // ---- Popup (Panel.qml) ------------------------------------------------
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    target.bar = root.bar
    target.settings = root.settings
    target.anchorItem = button
    target.hostWidget = root
  }
  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (panelLoader.item) panelLoader.item.toggle() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()
  onUnderFullscreenChanged: if (underFullscreen) close()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  visible: !hideWhenDisconnected || connected || opened
  implicitWidth: visible ? button.implicitWidth : 0
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical ? -1 : content.implicitWidth + scaledHorizontalMargin * 2
    text: ""
    // The popup is the detail view, so no hover tooltip.
    tooltipText: ""
    onPressed: function(b) {
      if (!root.bar) return
      if (b === Qt.RightButton) {
        Quickshell.execDetached(["notify-send", "-a", "Nothing Ear", "Nothing Ear Akku", root.tooltip.split("\n\n")[0]])
      } else if (b === Qt.MiddleButton) {
        root.refresh()
      } else {
        root.toggle()
      }
    }

    Row {
      id: content
      anchors.centerIn: parent
      spacing: Style.space(6)

      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.connected ? "󰋋" : "󰟎"
        color: root.connected && root.lowest <= root.lowThreshold ? Commons.Color.urgent : button.foreground
        font.family: button.fontFamily
        font.pixelSize: button.fontSize
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.vertical && root.label !== ""
        textFormat: Text.PlainText
        text: root.label
        color: root.lowest <= root.lowThreshold ? Commons.Color.urgent : button.foreground
        font.family: button.fontFamily
        font.pixelSize: button.fontSize
      }
    }
  }

  Process {
    id: proc
    running: false
    command: []
    stdout: StdioCollector { id: procOut; waitForEnd: true }
    onExited: function(exitCode) {
      if (exitCode === 0) root.apply(procOut.text)
    }
  }

  Timer {
    interval: root.intervalSec * 1000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }
}
