import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "Model.js" as Model

BarWidget {
  id: root
  moduleName: "io.github.villainru.panel-resources"

  readonly property var collectorService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor(moduleName) : null
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool systemTabVisible: opened && panelLoader.item !== null
    && panelLoader.item.activeTab === "system"
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false
  property bool panelRequested: false
  readonly property string language: collectorService
    ? collectorService.snapshot.language
    : Model.languageFromLocale(Qt.locale().name)

  function textFor(key) { return Model.textFor(language, key) }

  function configureService() {
    if (collectorService && typeof collectorService.configure === "function")
      collectorService.configure(settings || ({}))
  }

  // Keep the text label for sensors that share a unit or a device.
  function metricGlyph(id) {
    switch (id) {
      case "cpu.load": return ""
      case "memory.ram": return ""
      case "disk.root": return "󰋊"
      case "gpu.load": return "󰢮"
      case "gpu.hotspot": return "󰈸"
      case "gpu.fan": return "󰈐"
      default: return ""
    }
  }

  function metricTooltip(metric) {
    var label = Model.sanitizeText(metric.label, 64)
    var value = Model.sanitizeText(metric.value, 16)
    var detail = Model.sanitizeText(metric.detail, 96)
    var tool = metric.kind === "gpu" && collectorService
      ? collectorService.snapshot.gpuTool : "btop"
    return label + ": " + value
      + (detail !== "" ? "\n" + detail : "")
      + "\n" + textFor("leftClickOpen") + " " + tool
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = menuButton
    if ("hostWidget" in target) target.hostWidget = root
    if ("service" in target) target.service = root.collectorService
  }

  function open() {
    panelRequested = true
    if (panelLoader.item) panelLoader.item.open()
    else panelLoader.active = true
  }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function togglePanel() { if (opened) close(); else open() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }
  function refresh() { if (collectorService) collectorService.refresh() }
  function launchForMetric(metric) {
    var command = metric.kind === "gpu" && collectorService ? collectorService.snapshot.gpuTool : "btop"
    if (command) Quickshell.execDetached(["omarchy-launch-tui", command])
  }
  onSystemTabVisibleChanged: {
    if (collectorService) collectorService.setPanelOpen(root, systemTabVisible)
  }
  Component.onDestruction: {
    if (collectorService) collectorService.setPanelOpen(root, false)
  }

  implicitWidth: metricsRow.implicitWidth
  implicitHeight: metricsRow.implicitHeight
  // Omarchy rounds positive hints to pixels. Suppress its mark because this
  // widget paints its own full-width indicator (including older host versions).
  readonly property real openPanelIndicatorWidth: 0.001
  readonly property real openPanelIndicatorHeight: 0.001

  Rectangle {
    id: activePanelIndicator

    readonly property int inset: Style.space(2)

    visible: root.opened
    color: menuButton.activeColor
    radius: Math.min(width, height) / 2
    width: root.vertical ? Style.space(2) : root.width
    height: root.vertical ? root.height : Style.space(2)
    x: root.vertical
      ? (root.bar && root.bar.position === "left" ? root.width - width - inset : inset)
      : 0
    y: root.vertical
      ? 0
      : (root.bar && root.bar.position === "top" ? root.height - height - inset : inset)
    z: 50
  }

  onBarChanged: {
    injectPanel()
    configureService()
  }
  onSettingsChanged: {
    injectPanel()
    configureService()
  }
  onCollectorServiceChanged: {
    if (collectorService && systemTabVisible) collectorService.setPanelOpen(root, true)
    injectPanel()
    configureService()
  }

  Component.onCompleted: configureService()

  Loader {
    id: panelLoader
    active: false
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      if (root.panelRequested) item.open()
    }
  }

  Grid {
    id: metricsRow
    anchors.centerIn: parent
    columns: root.vertical ? 1 : -1
    rows: root.vertical ? -1 : 1
    spacing: 0

    BarIconButton {
      id: menuButton
      bar: root.bar
      text: "󰓅"
      active: root.opened
      tooltipText: "Panel Resources — " + root.textFor("chooseMetrics")
      onPressed: function(button) {
        if (button === Qt.RightButton) root.refresh()
        else root.togglePanel()
      }
    }

    Repeater {
      model: root.collectorService ? root.collectorService.barModel : null

      WidgetButton {
        id: metricButton
        required property var metric
        bar: root.bar
        text: ""
        hasVisualContent: true
        labelVisible: false
        tooltipText: root.metricTooltip(metric)
        fontFamily: root.bar ? root.bar.fontFamily : Style.font.family
        fontSize: Style.font.subtitle
        readonly property string glyph: root.metricGlyph(metric.id)
        readonly property color ink: root.opened ? activeColor : foreground
        horizontalMargin: 6
        fixedWidth: vertical ? barSize : slotLength
        fixedHeight: vertical ? slotLength : barSize
        readonly property int slotLength: Math.ceil(metricContent.implicitWidth + scaledHorizontalMargin * 2)

        TextMetrics {
          id: metricValueSlotMetrics
          font.family: metricButton.fontFamily
          font.pixelSize: metricButton.fontSize
          font.bold: true
          text: Model.metricValueTemplate(metricButton.metric.id)
        }

        Item {
          id: metricContent
          anchors.centerIn: parent
          rotation: root.vertical ? (root.bar.position === "left" ? -90 : 90) : 0
          scale: metricButton.pressScale
          implicitWidth: metricName.width + Style.space(3) + Math.ceil(metricValueSlotMetrics.advanceWidth)
          implicitHeight: Math.max(metricName.implicitHeight, metricValue.implicitHeight)
          width: implicitWidth
          height: implicitHeight

          Rectangle {
            anchors.centerIn: parent
            width: parent.width + Style.space(8)
            height: Math.min(metricButton.barSize - Style.space(6), parent.height + Style.space(4))
            radius: Math.min(Style.space(4), Style.cornerRadius)
            color: Util.alpha(metricButton.ink, 0.075)
            Rectangle {
              anchors.fill: parent
              radius: parent.radius
              visible: metricButton.tooltipHovered
              color: Style.hoverFillFor(metricButton.foreground, metricButton.activeColor)
            }
          }

          Text {
            id: metricName
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: metricButton.glyph ? Style.space(17) : implicitWidth
            horizontalAlignment: Text.AlignHCenter
            text: metricButton.glyph || metricButton.metric.shortLabel
            textFormat: Text.PlainText
            color: metricButton.foreground
            font.family: metricButton.fontFamily
            font.pixelSize: metricButton.glyph ? Style.space(14) : Style.font.caption
            renderType: Text.NativeRendering
          }

          Text {
            id: metricValue
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.ceil(metricValueSlotMetrics.advanceWidth)
            horizontalAlignment: Text.AlignRight
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: Style.font.caption
            elide: Text.ElideRight
            text: metricButton.metric.value
            textFormat: Text.PlainText
            color: metricButton.ink
            font.bold: true
            font.family: metricButton.fontFamily
            font.pixelSize: metricButton.fontSize
            renderType: Text.NativeRendering
          }
        }

        onPressed: function(button) {
          if (button === Qt.LeftButton) root.launchForMetric(metric)
        }
      }
    }
  }
}
