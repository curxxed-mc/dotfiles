import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root

    Plasmoid.title: "Network Speed"
    preferredRepresentation: compactRepresentation

    Sensors.Sensor {
        id: dlSensor
        sensorId: "network/all/download"
        updateRateLimit: 1000
    }

    Sensors.Sensor {
        id: ulSensor
        sensorId: "network/all/upload"
        updateRateLimit: 1000
    }

    Sensors.Sensor {
        id: totalDlSensor
        sensorId: "network/all/totalDownload"
        updateRateLimit: 5000
    }

    Sensors.Sensor {
        id: totalUlSensor
        sensorId: "network/all/totalUpload"
        updateRateLimit: 5000
    }

    function formatSpeed(bytesPerSec) {
        if (bytesPerSec === undefined || bytesPerSec === null || isNaN(Number(bytesPerSec))) {
            return "0 B/s"
        }
        var v = Number(bytesPerSec)
        if (v < 1024) {
            return Math.round(v) + " B/s"
        } else if (v < 1024 * 1024) {
            return (v / 1024).toFixed(v < 10240 ? 1 : 0) + " KB/s"
        } else if (v < 1024 * 1024 * 1024) {
            return (v / (1024 * 1024)).toFixed(1) + " MB/s"
        }
        return (v / (1024 * 1024 * 1024)).toFixed(2) + " GB/s"
    }

    function formatBytes(bytes) {
        if (bytes === undefined || bytes === null || isNaN(Number(bytes))) {
            return "--"
        }
        var v = Number(bytes)
        if (v < 1024) return Math.round(v) + " B"
        if (v < 1024 * 1024) return (v / 1024).toFixed(1) + " KB"
        if (v < 1024 * 1024 * 1024) return (v / (1024 * 1024)).toFixed(1) + " MB"
        return (v / (1024 * 1024 * 1024)).toFixed(2) + " GB"
    }

    readonly property real dlVal: dlSensor.value !== undefined && dlSensor.value !== null && !isNaN(Number(dlSensor.value)) ? Number(dlSensor.value) : 0
    readonly property real ulVal: ulSensor.value !== undefined && ulSensor.value !== null && !isNaN(Number(ulSensor.value)) ? Number(ulSensor.value) : 0
    readonly property string dlText: formatSpeed(dlVal)
    readonly property string ulText: formatSpeed(ulVal)

    toolTipMainText: "Network Speed"
    toolTipSubText: "Download: " + dlText + "\nUpload: " + ulText

    compactRepresentation: MouseArea {
        Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true

        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents.Label {
                text: "↓ " + root.dlText
                color: root.dlVal > 1024 ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.family: Kirigami.Theme.defaultFont.family
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }

            PlasmaComponents.Label {
                text: "↑ " + root.ulText
                color: root.ulVal > 1024 ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                font.family: Kirigami.Theme.defaultFont.family
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 14
        Layout.minimumHeight: contentCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        Layout.preferredWidth: Kirigami.Units.gridUnit * 15
        Layout.preferredHeight: Layout.minimumHeight

        ColumnLayout {
            id: contentCol
            anchors {
                fill: parent
                margins: Kirigami.Units.largeSpacing
            }
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Heading {
                level: 4
                text: "Network Activity"
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            GridLayout {
                columns: 2
                rowSpacing: Kirigami.Units.smallSpacing
                columnSpacing: Kirigami.Units.largeSpacing
                Layout.fillWidth: true

                PlasmaComponents.Label { text: "Download:"; opacity: 0.75 }
                PlasmaComponents.Label {
                    text: root.dlText
                    font.bold: true
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label { text: "Upload:"; opacity: 0.75 }
                PlasmaComponents.Label {
                    text: root.ulText
                    font.bold: true
                    Layout.alignment: Qt.AlignRight
                }

                Kirigami.Separator {
                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                }

                PlasmaComponents.Label { text: "Session Downloaded:"; opacity: 0.75 }
                PlasmaComponents.Label {
                    text: root.formatBytes(totalDlSensor.value)
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label { text: "Session Uploaded:"; opacity: 0.75 }
                PlasmaComponents.Label {
                    text: root.formatBytes(totalUlSensor.value)
                    Layout.alignment: Qt.AlignRight
                }
            }
        }
    }
}
