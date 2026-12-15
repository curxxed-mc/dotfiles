import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root

    Plasmoid.title: "CPU Temp & Fan Monitor"
    preferredRepresentation: compactRepresentation

    Sensors.Sensor {
        id: cpuAvgTemp
        sensorId: "cpu/all/averageTemperature"
        updateRateLimit: 2000
    }

    Sensors.Sensor {
        id: cpuMaxTemp
        sensorId: "cpu/all/maximumTemperature"
        updateRateLimit: 2000
    }

    Sensors.Sensor {
        id: thinkpadCpuTemp
        sensorId: "lmsensors/thinkpad-isa-0000/temp1"
        updateRateLimit: 2000
    }

    Sensors.Sensor {
        id: fanSensor
        sensorId: "lmsensors/thinkpad-isa-0000/fan1"
        updateRateLimit: 1000
    }

    Sensors.Sensor {
        id: nvmeComposite
        sensorId: "lmsensors/nvme-pci-0500/temp1"
        updateRateLimit: 5000
    }

    Sensors.Sensor {
        id: nvmeSensor1
        sensorId: "lmsensors/nvme-pci-0500/temp2"
        updateRateLimit: 5000
    }

    Sensors.Sensor {
        id: nvmeSensor2
        sensorId: "lmsensors/nvme-pci-0500/temp3"
        updateRateLimit: 5000
    }

    readonly property var effectiveTempValue: {
        if (cpuAvgTemp.value !== undefined && cpuAvgTemp.value !== null && !isNaN(Number(cpuAvgTemp.value))) {
            return Number(cpuAvgTemp.value)
        }
        if (thinkpadCpuTemp.value !== undefined && thinkpadCpuTemp.value !== null && !isNaN(Number(thinkpadCpuTemp.value))) {
            return Number(thinkpadCpuTemp.value)
        }
        return null
    }

    readonly property var effectiveFanValue: {
        if (fanSensor.value !== undefined && fanSensor.value !== null && !isNaN(Number(fanSensor.value))) {
            return Number(fanSensor.value)
        }
        return null
    }

    readonly property string tempText: effectiveTempValue !== null ? Math.round(effectiveTempValue) + "°C" : "--°C"
    readonly property bool fanSpinning: effectiveFanValue !== null && effectiveFanValue > 0
    readonly property string fanText: fanSpinning ? Math.round(effectiveFanValue) + " RPM" : "Not Spinning"

    readonly property color tempColor: {
        if (effectiveTempValue === null) {
            return Kirigami.Theme.textColor
        }
        if (effectiveTempValue >= 85) {
            return Kirigami.Theme.negativeTextColor
        }
        if (effectiveTempValue >= 70) {
            return Kirigami.Theme.neutralTextColor
        }
        return Kirigami.Theme.textColor
    }

    readonly property string nvmeText: nvmeComposite.value !== undefined && nvmeComposite.value !== null && !isNaN(Number(nvmeComposite.value))
        ? Math.round(Number(nvmeComposite.value)) + "°C" : "--°C"

    toolTipMainText: "CPU, Fan & NVMe"
    toolTipSubText: "CPU Temp: " + tempText + "\nFan: " + fanText + "\nNVMe SSD: " + nvmeText

    compactRepresentation: MouseArea {
        id: compactRoot
        Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
        Layout.preferredWidth: Layout.minimumWidth
        Layout.fillHeight: true

        hoverEnabled: true
        onClicked: root.expanded = !root.expanded

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                source: Qt.resolvedUrl("../icons/thermometer.svg")
                isMask: true
                color: root.tempColor
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                Layout.alignment: Qt.AlignVCenter
            }

            PlasmaComponents.Label {
                text: root.tempText
                color: root.tempColor
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
                verticalAlignment: Text.AlignVCenter
                Layout.alignment: Qt.AlignVCenter
            }

            Item {
                Layout.preferredWidth: Kirigami.Units.smallSpacing
            }

            Kirigami.Icon {
                id: fanIcon
                source: Qt.resolvedUrl("../icons/fan.svg")
                isMask: true
                color: root.fanSpinning ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
                Layout.alignment: Qt.AlignVCenter
                transformOrigin: Item.Center

                FrameAnimation {
                    running: root.fanSpinning
                    onTriggered: {
                        var rpm = root.effectiveFanValue || 0
                        var degPerSec = Math.max(120, Math.min(1080, (rpm / 1000.0) * 160))
                        fanIcon.rotation = (fanIcon.rotation + frameTime * degPerSec) % 360
                    }
                }
            }

            PlasmaComponents.Label {
                text: root.fanText
                color: root.fanSpinning ? Kirigami.Theme.textColor : Kirigami.Theme.disabledTextColor
                font.pointSize: Kirigami.Theme.defaultFont.pointSize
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
                text: "CPU & Fan Sensors"
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }

            GridLayout {
                columns: 2
                rowSpacing: Kirigami.Units.smallSpacing
                columnSpacing: Kirigami.Units.largeSpacing
                Layout.fillWidth: true

                PlasmaComponents.Label {
                    text: "CPU Average:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: cpuAvgTemp.value !== undefined && cpuAvgTemp.value !== null && !isNaN(Number(cpuAvgTemp.value))
                        ? Number(cpuAvgTemp.value).toFixed(1) + "°C" : "--"
                    font.bold: true
                    color: root.tempColor
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label {
                    text: "CPU Max Core:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: cpuMaxTemp.value !== undefined && cpuMaxTemp.value !== null && !isNaN(Number(cpuMaxTemp.value))
                        ? Number(cpuMaxTemp.value).toFixed(1) + "°C" : "--"
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label {
                    text: "ThinkPad CPU:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: thinkpadCpuTemp.value !== undefined && thinkpadCpuTemp.value !== null && !isNaN(Number(thinkpadCpuTemp.value))
                        ? Number(thinkpadCpuTemp.value).toFixed(1) + "°C" : "--"
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label {
                    text: "Fan Speed:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: root.fanText
                    font.bold: true
                    Layout.alignment: Qt.AlignRight
                }

                Kirigami.Separator {
                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                }

                PlasmaComponents.Label {
                    text: "NVMe Composite:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: nvmeComposite.value !== undefined && nvmeComposite.value !== null && !isNaN(Number(nvmeComposite.value))
                        ? Number(nvmeComposite.value).toFixed(1) + "°C" : "--"
                    font.bold: true
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label {
                    text: "NVMe Sensor 1:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: nvmeSensor1.value !== undefined && nvmeSensor1.value !== null && !isNaN(Number(nvmeSensor1.value))
                        ? Number(nvmeSensor1.value).toFixed(1) + "°C" : "--"
                    Layout.alignment: Qt.AlignRight
                }

                PlasmaComponents.Label {
                    text: "NVMe Sensor 2:"
                    opacity: 0.75
                }
                PlasmaComponents.Label {
                    text: nvmeSensor2.value !== undefined && nvmeSensor2.value !== null && !isNaN(Number(nvmeSensor2.value))
                        ? Number(nvmeSensor2.value).toFixed(1) + "°C" : "--"
                    Layout.alignment: Qt.AlignRight
                }
            }
        }
    }
}
