import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import qs.Ui

// Dell G3 3500: Balanced/Performance switch, fan boost and CPU/GPU temperature.
// The profile goes through omarchy-powerprofiles-set (same as the terminal);
// fans and temperatures through the sibling `g3-power` script. Nothing polls
// while the panel is closed: the bar icon follows power-profiles-daemon.
Panel {
  id: root
  moduleName: "rinku.g3-power"
  ipcTarget: "rinku.g3-power"

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("g3-power").toString().replace("file://", ""))
  readonly property var profiles: ["balanced", "performance"]
  readonly property string profile: PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"

  property int boost: 0
  property int rpm: 0
  property int cpu: -1
  property int gpu: -1
  property bool fanError: false
  property int pendingFan: -1

  // Trust nothing from the script: small bounded integers only, -1 = unknown.
  function clampInt(v, lo, hi) {
    var n = Math.round(Number(v))
    return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : -1
  }

  function refresh() { if (!readProc.running) readProc.running = true }

  function setProfile(name) {
    if (profileProc.running || name === profile) return
    profileProc.command = ["omarchy-powerprofiles-set", "ac", name]
    profileProc.running = true
  }

  // Shown at once so the slider doesn't snap back while the write runs; a
  // value arriving mid-write (fast mouse wheel) is applied once it ends.
  function setFans(value) {
    boost = clampInt(value, 0, 100)
    if (fanProc.running) { pendingFan = boost; return }
    fanProc.command = [root.helper, "fan", String(boost)]
    fanProc.running = true
  }

  function temp(v) { return v < 0 ? "—" : I18n.formatNumber(v) + " °C" }

  onOpenedChanged: if (opened) { fanError = false; refresh() }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Process {
    id: readProc
    command: [root.helper]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var d = JSON.parse(text)
          root.boost = Math.max(0, root.clampInt(d.boost, 0, 100))
          root.rpm = Math.max(0, root.clampInt(d.rpm, 0, 9999))
          root.cpu = root.clampInt(d.cpu, -1, 150)
          root.gpu = root.clampInt(d.gpu, -1, 150)
        } catch (e) {}
      }
    }
  }

  Process {
    id: profileProc
    onExited: root.refresh()
  }

  Process {
    id: fanProc
    onExited: function(code) {
      root.fanError = code !== 0
      if (root.pendingFan >= 0) {
        var next = root.pendingFan
        root.pendingFan = -1
        Qt.callLater(function() { root.setFans(next) })
      } else root.refresh()
    }
  }

  Timer { interval: 3000; running: root.opened; repeat: true; onTriggered: root.refresh() }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.profile === "performance" ? "󰓅" : "󰊚"
    active: root.profile === "performance"
    onPressed: root.toggle()
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(column.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(14)

        // Hero: profile icon, title, current profile
        Item {
          width: parent.width
          implicitHeight: Math.max(heroIcon.implicitHeight, heroLabels.implicitHeight)

          PlainText {
            id: heroIcon
            text: button.text
            font.pixelSize: Style.font.display
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
          }

          Column {
            id: heroLabels
            anchors.left: heroIcon.right
            anchors.leftMargin: Style.space(14)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(2)

            PlainText {
              text: strings.t("title")
              font.pixelSize: Style.font.title
              font.bold: true
              elide: Text.ElideRight
              width: parent.width
            }

            PlainText {
              text: strings.t(root.profile).toUpperCase()
              color: Qt.darker(root.bar.foreground, 1.4)
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 1.2
              elide: Text.ElideRight
              width: parent.width
            }
          }
        }

        // Temperatures
        Row {
          width: parent.width
          spacing: Style.space(20)
          Repeater {
            model: [["cpu", root.cpu], ["gpu", root.gpu]]
            Row {
              required property var modelData
              width: (column.width - Style.space(20)) / 2
              PlainText {
                id: tempLabel
                text: strings.t(modelData[0])
                opacity: 0.6
                font.pixelSize: Style.font.bodySmall
              }
              Item { width: parent.width - tempLabel.implicitWidth - tempValue.implicitWidth; height: 1 }
              PlainText {
                id: tempValue
                text: root.temp(modelData[1])
                // Red from 90 °C: the i7-10750H throttles at 100 °C.
                color: modelData[1] >= 90 ? root.bar.urgent : root.bar.foreground
                font.pixelSize: Style.font.bodySmall
                font.bold: true
              }
            }
          }
        }

        PanelSeparator { foreground: root.bar.foreground }

        // Power profile
        Column {
          width: parent.width
          spacing: Style.space(10)

          PanelSectionHeader {
            text: strings.t("profile")
            foreground: root.bar.foreground
            fontFamily: root.bar.fontFamily
          }

          Row {
            id: profileRow
            width: parent.width
            spacing: Style.space(6)
            Repeater {
              model: root.profiles
              Button {
                required property string modelData
                width: (profileRow.width - profileRow.spacing) / 2
                iconText: modelData === "performance" ? "󰓅" : "󰊚"
                iconSize: Style.font.title
                text: strings.t(modelData)
                fontSize: Style.font.bodySmall
                foreground: root.bar.foreground
                fontFamily: root.bar.fontFamily
                verticalPadding: Style.spacing.controlPaddingY + Style.space(2)
                bordered: true
                active: root.profile === modelData
                onClicked: root.setProfile(modelData)
              }
            }
          }
        }

        PanelSeparator { foreground: root.bar.foreground }

        // Fans: 0 = automatic, 1-100 = % of max RPM, both fans together
        Column {
          width: parent.width
          spacing: Style.space(8)

          Item {
            width: parent.width
            implicitHeight: fansHeader.implicitHeight

            PanelSectionHeader {
              id: fansHeader
              text: strings.t("fans")
              foreground: root.bar.foreground
              fontFamily: root.bar.fontFamily
              anchors.left: parent.left
            }

            PlainText {
              readonly property int shown: Math.round(slider.liveValue)
              text: shown === 0 && slider.enabled ? strings.t("auto") : I18n.formatNumber(shown) + "%"
              font.pixelSize: Style.font.bodySmall
              font.bold: true
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          PanelSlider {
            id: slider
            width: parent.width
            bar: root.bar
            minimum: 0
            maximum: 100
            step: 5
            integer: true
            tickCount: 5
            // The Dell firmware runs the fans at full speed in Performance and
            // ignores fan*_boost there (tested 2026-11-18), so the slider is locked.
            enabled: root.profile !== "performance"
            opacity: enabled ? 1 : 0.45
            value: enabled ? root.boost : 100
            // Magnetic notches: within 4% of 0/25/50/75/100 the knob sticks to it.
            onMoved: function(v) {
              var notch = Math.round(v / 25) * 25
              if (Math.abs(v - notch) <= 4) liveValue = notch
            }
            onReleased: function(v) { root.setFans(v) }
          }

          PlainText {
            text: root.fanError ? strings.t("noPermission")
                : (slider.enabled ? "" : strings.t("firmwareMax") + " · ") + strings.t("rpm").arg(I18n.formatNumber(root.rpm))
            color: root.fanError ? root.bar.urgent : root.bar.foreground
            opacity: root.fanError ? 1 : 0.6
            font.pixelSize: Style.font.caption
          }
        }
      }
    }
  }

  component PlainText: Text {
    textFormat: Text.PlainText
    color: root.bar.foreground
    font.family: root.bar.fontFamily
  }
}
