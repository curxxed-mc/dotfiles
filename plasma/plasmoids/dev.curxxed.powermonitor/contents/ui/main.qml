import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    Plasmoid.title: "Battery Power Draw"
    preferredRepresentation: compactRepresentation

    Sensors.Sensor {
        id: chargeRateSensor
        sensorId: "power/1329/chargeRate"
        updateRateLimit: 2000
    }

    Sensors.Sensor {
        id: batPowerSensor
        sensorId: "lmsensors/BAT0-acpi-0/power1"
        updateRateLimit: 1000
    }

    readonly property var livePowerW: {
        if (root.expanded && root.breakdown !== null) {
            return Number(root.breakdown.batteryWatts)
        }
        if (batPowerSensor.value !== undefined && batPowerSensor.value !== null && !isNaN(Number(batPowerSensor.value))) {
            return Math.abs(Number(batPowerSensor.value))
        }
        if (chargeRateSensor.value !== undefined && chargeRateSensor.value !== null && !isNaN(Number(chargeRateSensor.value))) {
            return Math.abs(Number(chargeRateSensor.value))
        }
        return null
    }

    readonly property bool isCharging: {
        if (root.expanded && root.breakdown !== null) {
            return root.breakdown.status === "Charging"
        }
        return chargeRateSensor.value !== undefined && chargeRateSensor.value !== null && Number(chargeRateSensor.value) > 0.05
    }

    readonly property bool isDischarging: {
        if (root.expanded && root.breakdown !== null) {
            return root.breakdown.status === "Discharging"
        }
        return livePowerW !== null && livePowerW > 0.05 && !isCharging
    }

    readonly property real absWatts: livePowerW !== null ? livePowerW : 0

    readonly property string barText: {
        if (livePowerW === null) return "-- W"
        if (isCharging) return "+" + absWatts.toFixed(1) + "W"
        if (isDischarging) return "-" + absWatts.toFixed(1) + "W"
        return "AC"
    }

    readonly property color barColor: {
        if (isCharging) return Kirigami.Theme.positiveTextColor
        if (isDischarging && absWatts >= 20) return Kirigami.Theme.negativeTextColor
        if (isDischarging && absWatts >= 12) return Kirigami.Theme.neutralTextColor
        return Kirigami.Theme.textColor
    }

    property var breakdown: null
    property bool loadingBreakdown: false

    readonly property string helperCmd: "__HOME__/.local/bin/power-breakdown.py"

    Plasma5Support.DataSource {
        id: execSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            if (data["exit code"] === 0 && data["stdout"]) {
                try {
                    root.breakdown = JSON.parse(data["stdout"])
                } catch (e) {
                    console.warn("powermonitor JSON parse error:", e)
                }
            }
            root.loadingBreakdown = false
            disconnectSource(sourceName)
        }
    }

    function refreshBreakdown() {
        if (execSource.connectedSources.indexOf(helperCmd) === -1) {
            loadingBreakdown = (breakdown === null)
            execSource.connectSource(helperCmd)
        }
    }

    Timer {
        id: refreshTimer
        interval: 1200
        repeat: true
        running: root.expanded
        triggeredOnStart: true
        onTriggered: root.refreshBreakdown()
    }

    toolTipMainText: "Battery Power Draw"
    toolTipSubText: isCharging
        ? "Charging at " + absWatts.toFixed(1) + " W (click for breakdown)"
        : isDischarging
            ? "Drawing " + absWatts.toFixed(1) + " W (click for breakdown)"
            : "On AC Power (click for breakdown)"

    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true

        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing / 2

            Kirigami.Icon {
                source: Qt.resolvedUrl("../icons/bolt.svg")
                isMask: true
                color: root.barColor
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                Layout.alignment: Qt.AlignVCenter
            }

            PlasmaComponents.Label {
                text: root.barText
                color: root.barColor
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 21
        Layout.minimumHeight: contentCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        Layout.preferredWidth: Kirigami.Units.gridUnit * 22
        Layout.preferredHeight: Layout.minimumHeight

        ColumnLayout {
            id: contentCol
            anchors {
                fill: parent
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.smallSpacing

            RowLayout {
                Layout.fillWidth: true
                Kirigami.Heading {
                    level: 4
                    text: "Power Breakdown"
                    Layout.fillWidth: true
                }
                PlasmaComponents.Label {
                    text: root.breakdown
                        ? root.breakdown.totalDrawWatts.toFixed(2) + " W"
                        : root.barText
                    font.bold: true
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1
                    color: root.barColor
                }
            }

            PlasmaComponents.Label {
                visible: root.breakdown !== null
                text: root.breakdown
                    ? root.breakdown.status
                      + " • " + root.breakdown.capacity + "%"
                      + (root.breakdown.eta ? " • " + root.breakdown.eta : "")
                      + " • " + root.breakdown.voltage.toFixed(2) + "V"
                    : ""
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            PlasmaComponents.Label {
                visible: root.loadingBreakdown && root.breakdown === null
                text: "Sampling hardware power sensors…"
                opacity: 0.7
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: Kirigami.Units.smallSpacing
                Layout.bottomMargin: Kirigami.Units.smallSpacing
            }

            // Hardware breakdown rows
            Repeater {
                model: root.breakdown ? root.breakdown.items : []

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents.Label {
                            text: modelData.name
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        PlasmaComponents.Label {
                            text: modelData.exact ? "RAPL" : "est."
                            opacity: 0.45
                            font.pointSize: Kirigami.Theme.smallFont.pointSize - 1
                        }

                        PlasmaComponents.Label {
                            text: modelData.watts.toFixed(2) + " W"
                            font.bold: modelData.watts >= 1.0
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                            horizontalAlignment: Text.AlignRight
                        }

                        PlasmaComponents.Label {
                            text: modelData.pct.toFixed(0) + "%"
                            opacity: 0.65
                            Layout.preferredWidth: Kirigami.Units.gridUnit * 2.2
                            horizontalAlignment: Text.AlignRight
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 3
                        radius: 1.5
                        color: Qt.rgba(Kirigami.Theme.textColor.r, Kirigami.Theme.textColor.g, Kirigami.Theme.textColor.b, 0.12)

                        Rectangle {
                            width: parent.width * Math.min(1, Math.max(0, modelData.pct / 100.0))
                            height: parent.height
                            radius: parent.radius
                            color: modelData.exact ? Kirigami.Theme.highlightColor : Kirigami.Theme.neutralTextColor
                        }
                    }
                }
            }

            Kirigami.Separator {
                visible: root.breakdown !== null && root.breakdown.topProcs && root.breakdown.topProcs.length > 0
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.smallSpacing
            }

            PlasmaComponents.Label {
                visible: root.breakdown !== null && root.breakdown.topProcs && root.breakdown.topProcs.length > 0
                text: "Top Active Processes (CPU Share)"
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.8
            }

            Repeater {
                model: root.breakdown ? root.breakdown.topProcs : []

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents.Label {
                        text: modelData.name
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }

                    PlasmaComponents.Label {
                        text: modelData.cpuPct.toFixed(1) + "%"
                        opacity: 0.7
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 2.8
                        horizontalAlignment: Text.AlignRight
                    }

                    PlasmaComponents.Label {
                        text: "~" + modelData.watts.toFixed(2) + " W"
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
