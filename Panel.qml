import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "io.github.villainru.panel-resources"
  ipcTarget: moduleName
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property var service: null
  readonly property var barIdentity: hostWidget || root
  readonly property var emptySnapshot: ({
    version: 1,
    language: Model.languageFromLocale(Qt.locale().name),
    gpuVendor: "none",
    gpuTool: "",
    gpuName: "",
    metrics: [],
    dependencies: []
  })
  readonly property var snapshot: opened && service ? service.snapshot : emptySnapshot
  property string activeTab: "system"
  property var enabledMetrics: ({})
  property int enabledRevision: 0

  readonly property var metrics: activeTab === "system" ? snapshot.metrics : emptySnapshot.metrics
  readonly property var dependencies: activeTab === "dependencies" && snapshot.dependencies
    ? snapshot.dependencies : emptySnapshot.dependencies
  readonly property string language: Model.normalizeLanguage(snapshot.language)
  readonly property string errorText: service && service.errorKey
    ? textFor(service.errorKey) : ""
  readonly property var systemMetrics: service ? service.systemModel : null
  readonly property var gpuMetrics: service ? service.gpuModel : null

  function textFor(key) { return Model.textFor(language, key) }

  function open() {
    controller.show()
  }

  function close() { controller.hide() }
  function toggle() { opened ? close() : open() }

  function syncEnabledFromSettings() {
    enabledMetrics = Model.normalizeEnabled(setting("enabledMetrics", null))
    enabledRevision++
  }

  function isMetricEnabled(id) {
    enabledRevision
    return Model.isEnabled(enabledMetrics, id)
  }

  function persistSettings(values) {
    var entry = { id: root.moduleName }
    for (var existing in root.settings) if (existing !== "id") entry[existing] = root.settings[existing]
    for (var key in values) entry[key] = values[key]

    root.settings = entry
    if (root.hostWidget && "settings" in root.hostWidget) root.hostWidget.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function toggleMetric(id) {
    var next = {}
    for (var key in enabledMetrics) next[key] = enabledMetrics[key] === true
    next[id] = !isMetricEnabled(id)
    enabledMetrics = next
    enabledRevision++
    persistSettings({ enabledMetrics: next })
  }

  function refresh() {
    if (service && typeof service.refresh === "function") service.refresh()
  }

  function launchForMetric(id) {
    var metric = Model.metricById(metrics, id)
    if (!metric) return
    var command = metric.kind === "gpu" ? snapshot.gpuTool : "btop"
    if (!command) return
    Quickshell.execDetached(["omarchy-launch-tui", command])
  }

  function openDependencyPage(id) {
    var info = Model.dependencyInfo(id)
    if (!info || !/^https:\/\/github\.com\//.test(String(info.url || ""))) return
    Quickshell.execDetached(["omarchy-launch-browser", info.url])
  }

  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color selectionInk: Style.selectedStateColor(ink, accent)
  // Some themes use the same foreground for selected and ordinary controls.
  readonly property color enabledInk: Qt.colorEqual(selectionInk, ink) ? accent : selectionInk
  readonly property string family: bar ? bar.fontFamily : Style.font.family

  onSettingsChanged: syncEnabledFromSettings()
  Component.onCompleted: syncEnabledFromSettings()
  onActiveTabChanged: scroll.contentY = 0

  component Label: Text {
    textFormat: Text.PlainText
    font.family: root.family
    font.pixelSize: Style.font.body
    color: root.ink
    elide: Text.ElideRight
  }

  component Gauge: Rectangle {
    id: gauge
    required property string sensor
    required property string title
    required property string glyph
    readonly property var reading: Model.metricById(root.metrics, sensor)
    readonly property real percent: reading && /^\d+(\.\d+)?%$/.test(reading.value)
      ? Math.min(100, parseFloat(reading.value)) : 0
    visible: reading !== null
    width: Math.floor((overview.width - (overview.visibleChildren.length - 1) * overview.spacing)
      / Math.max(1, overview.visibleChildren.length))
    height: Style.space(75)
    color: Util.alpha(root.ink, 0.075)
    radius: Style.cornerRadius

    Row {
      x: Style.space(11)
      y: Style.space(7)
      spacing: Style.space(6)
      Label { text: gauge.glyph; font.pixelSize: Style.font.title }
      Label {
        text: gauge.title
        anchors.verticalCenter: parent.verticalCenter
        font.bold: true
        font.pixelSize: Style.font.caption
        font.letterSpacing: Style.space(1)
      }
    }

    Label {
      x: Style.space(10)
      y: Style.space(25)
      width: parent.width - 2 * x
      text: gauge.reading ? gauge.reading.value : "—"
      font.pixelSize: Style.space(23)
      font.bold: true
      fontSizeMode: Text.HorizontalFit
      color: root.accent
    }

    Rectangle {
      x: Style.space(11)
      width: parent.width - 2 * x
      height: Style.space(4)
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(10)
      color: Util.alpha(root.ink, 0.16)
      Rectangle {
        width: Math.round(parent.width * gauge.percent / 100)
        height: parent.height
        color: root.accent
      }
    }
  }

  component SensorGroup: Column {
    id: group
    required property var readings
    required property string title
    required property string monitor
    visible: !!readings && readings.count > 0
    width: parent.width

    Item {
      width: parent.width
      height: Style.space(32)
      Label {
        id: heading
        anchors.verticalCenter: parent.verticalCenter
        text: group.title
        font.bold: true
        font.pixelSize: Style.font.subtitle
      }
      Label {
        anchors.left: heading.right
        anchors.leftMargin: Style.space(9)
        anchors.right: barCaption.left
        anchors.verticalCenter: parent.verticalCenter
        text: group.monitor
        font.pixelSize: Style.font.caption
        opacity: 0.75
      }
      Label {
        id: barCaption
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.textFor("barColumn")
        font.pixelSize: Style.font.caption
        opacity: 0.8
      }
      Rectangle {
        width: parent.width
        height: 1
        color: Util.alpha(root.ink, 0.22)
        anchors.bottom: parent.bottom
      }
    }

    Repeater {
      model: group.readings
      delegate: Rectangle {
        id: row
        required property var metric
        readonly property bool chosen: root.isMetricEnabled(metric.id)
        width: group.width
        height: Style.space(29)
        radius: Style.cornerRadius
        color: hover.hovered ? Style.hoverFillFor(root.ink, root.accent) : "transparent"

        HoverHandler { id: hover }
        PanelToolTip {
          visible: hover.hovered && !pin.containsMouse && row.metric.detail !== ""
          text: Model.sanitizeText(row.metric.label, 64) + "\n" + Model.sanitizeText(row.metric.detail, 96)
        }

        Label {
          id: nameLabel
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, Math.max(0, reading.x - Style.space(8)))
          text: row.metric.label
          color: row.chosen ? root.enabledInk : root.ink
        }

        Label {
          anchors.left: nameLabel.right
          anchors.leftMargin: Style.space(10)
          anchors.right: reading.left
          anchors.rightMargin: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          visible: width >= implicitWidth
          text: /^(memory\.|disk\.|gpu\.vram$)/.test(row.metric.id) ? row.metric.detail : ""
          opacity: 0.78
          font.pixelSize: Style.font.caption
        }

        Label {
          id: reading
          anchors.right: pin.left
          anchors.rightMargin: Style.space(13)
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, parent.width * 0.32)
          text: row.metric.value
          color: nameLabel.color
          font.bold: row.chosen
          horizontalAlignment: Text.AlignRight
        }

        ToggleSwitch {
          id: pin
          anchors.verticalCenter: parent.verticalCenter
          anchors.right: parent.right
          trackHeight: Style.space(14)
          cursorPad: Style.space(5)
          checked: row.chosen
          foreground: root.ink
          onToggled: root.toggleMetric(row.metric.id)
          PanelToolTip {
            visible: pin.containsMouse
            text: root.textFor(pin.checked ? "removeFromBar" : "showOnBar")
          }
        }
      }
    }
  }

  component PageTab: Button {
    required property string page
    text: root.textFor(page)
    selected: root.activeTab === page
    fontFamily: root.family
    foreground: root.ink
    horizontalPadding: Style.space(10)
    verticalPadding: Style.space(5)
    onClicked: root.activeTab = page
    Rectangle {
      anchors.bottom: parent.bottom
      height: Style.space(2)
      width: parent.width
      color: root.selectionInk
      visible: parent.selected
    }
  }

  KeyboardPanel {
    id: popup
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: popup.fittedContentWidth(Style.space(448))
    contentHeight: popup.fittedContentHeight(header.height + contentColumn.implicitHeight, Style.space(760))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: header
        width: parent.width
        spacing: Style.space(8)
        bottomPadding: Style.space(9)
        Item {
          width: parent.width
          height: Math.max(refreshButton.implicitHeight, Style.space(28))
          Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(10)
            Label {
              text: "󰍛"
              font.pixelSize: Style.space(20)
              color: root.accent
            }
            Label {
              text: "Panel Resources"
              anchors.verticalCenter: parent.verticalCenter
              font.pixelSize: Style.space(17)
              font.bold: true
            }
          }
          Button {
            id: refreshButton
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            iconText: "󰑐"
            tooltipText: root.textFor("refreshSensors")
            foreground: root.ink
            onClicked: root.refresh()
          }
        }
        Row {
          spacing: Style.space(4)
          PageTab { page: "system" }
          PageTab { page: "dependencies" }
        }
      }

      Flickable {
        id: scroll
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
          id: contentColumn
          width: parent.width
          spacing: Style.space(8)

          Label {
            width: parent.width
            visible: root.errorText !== ""
            text: root.errorText
            color: Commons.Color.urgent
            wrapMode: Text.Wrap
          }

          Column {
            visible: root.activeTab === "system"
            width: parent.width
            spacing: Style.space(6)

            Row {
              id: overview
              width: parent.width
              spacing: Style.space(8)
              Gauge { sensor: "cpu.load"; title: "CPU"; glyph: "" }
              Gauge { sensor: "memory.ram"; title: "RAM"; glyph: "" }
              Gauge { sensor: "gpu.load"; title: "GPU"; glyph: "󰢮" }
            }

            SensorGroup {
              title: root.textFor("system")
              readings: root.systemMetrics
              monitor: "btop"
            }
            SensorGroup {
              title: root.textFor("graphicsCard")
              readings: root.gpuMetrics
              monitor: [root.snapshot.gpuVendor === "none" ? "" : root.snapshot.gpuVendor.toUpperCase(),
                root.snapshot.gpuTool].filter(Boolean).join(" · ")
            }
          }

          Column {
            visible: root.activeTab === "dependencies"
            width: parent.width
            spacing: Style.space(5)
            Repeater {
              model: root.dependencies
              delegate: Rectangle {
                id: dep
                required property var modelData
                readonly property var info: Model.dependencyInfo(modelData.id)
                width: contentColumn.width
                implicitHeight: labels.implicitHeight + Style.space(20)
                radius: Style.cornerRadius
                color: Util.alpha(root.ink, 0.065)

                Column {
                  id: labels
                  x: Style.space(10)
                  width: parent.width - 2 * x
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: Style.space(5)
                  Item {
                    width: parent.width
                    height: link.implicitHeight
                    Label {
                      anchors.verticalCenter: parent.verticalCenter
                      width: Math.max(0, status.x - Style.space(6))
                      text: dep.info.name
                      font.bold: true
                    }
                    Label {
                      id: status
                      anchors.right: link.left
                      anchors.rightMargin: Style.space(8)
                      anchors.verticalCenter: parent.verticalCenter
                      text: (dep.modelData.installed ? "✓ " : "× ")
                        + root.textFor(dep.modelData.installed ? "installed" : "notInstalled")
                      color: dep.modelData.installed ? root.ink : Commons.Color.urgent
                      font.pixelSize: Style.font.caption
                    }
                    Button {
                      id: link
                      anchors.right: parent.right
                      text: "GitHub ↗"
                      fontSize: Style.font.caption
                      foreground: root.accent
                      horizontalPadding: Style.space(5)
                      verticalPadding: Style.space(2)
                      onClicked: root.openDependencyPage(dep.modelData.id)
                    }
                  }
                  Label {
                    width: parent.width
                    text: root.textFor(dep.info.descriptionKey)
                    opacity: 0.82
                    font.pixelSize: Style.font.bodySmall
                    wrapMode: Text.Wrap
                  }
                }
              }
            }
          }

          Label {
            width: parent.width
            text: root.textFor(root.activeTab === "system" ? "selectorHint" : "dependencyHint")
            font.pixelSize: Style.font.bodySmall
            opacity: 0.8
            wrapMode: Text.Wrap
          }
        }
      }
    }
  }
}
