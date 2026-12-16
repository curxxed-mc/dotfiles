import QtQuick
import QtQuick.Layouts

import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PlasmaComponents
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris

PlasmoidItem {
    id: root

    Plasmoid.title: "Mono Desktop Clock"
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    property string timeStr: ""
    property string dateStr: ""

    function updateTime() {
        var now = new Date()
        var hh = String(now.getHours()).padStart(2, "0")
        var mm = String(now.getMinutes()).padStart(2, "0")
        timeStr = hh + ":" + mm

        var days = ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
        var months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
        dateStr = days[now.getDay()] + "  ·  " + months[now.getMonth()] + " " + now.getDate()
    }

    Component.onCompleted: updateTime()

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.updateTime()
    }

    Mpris.Mpris2Model {
        id: mprisModel
    }

    readonly property var player: mprisModel.currentPlayer
    readonly property string trackTitle: player && player.track ? String(player.track) : ""
    readonly property bool isPlaying: player && player.playbackStatus === Mpris.PlaybackStatus.Playing

    fullRepresentation: Item {
        Layout.minimumWidth: 320
        Layout.minimumHeight: 160
        Layout.preferredWidth: 420
        Layout.preferredHeight: 200

        ColumnLayout {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            // Large ultra-clean monochrome time
            Text {
                text: root.timeStr
                color: "#f2f2f5"
                font.family: "SF Pro Display"
                font.pointSize: 64
                font.weight: Font.ExtraLight
                font.letterSpacing: 2
                renderType: Text.NativeRendering
            }

            // Minimalist tracked uppercase date
            Text {
                text: root.dateStr
                color: Qt.rgba(0.95, 0.95, 0.97, 0.55)
                font.family: "SF Pro Text"
                font.pointSize: 10.5
                font.weight: Font.Medium
                font.letterSpacing: 3.5
                Layout.leftMargin: 4
            }

            // Subtle hairline divider
            Rectangle {
                Layout.preferredWidth: 56
                Layout.preferredHeight: 1
                Layout.topMargin: 8
                Layout.bottomMargin: 4
                Layout.leftMargin: 4
                color: Qt.rgba(0.84, 0.67, 1.0, 0.45)
            }

            // Minimalist media row (auto-hides completely when nothing is playing)
            RowLayout {
                visible: root.trackTitle.length > 0
                spacing: 10
                Layout.leftMargin: 4
                Layout.fillWidth: true

                MouseArea {
                    width: 18; height: 22
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.player) root.player.Previous()
                    Text {
                        anchors.centerIn: parent
                        text: "‹"
                        color: Qt.rgba(0.95, 0.95, 0.97, parent.containsMouse ? 0.95 : 0.55)
                        font.pointSize: 13
                    }
                    hoverEnabled: true
                }

                MouseArea {
                    width: 20; height: 22
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.player) root.player.PlayPause()
                    Text {
                        anchors.centerIn: parent
                        text: root.isPlaying ? "❚❚" : "▶"
                        color: Qt.rgba(0.95, 0.95, 0.97, parent.containsMouse ? 1.0 : 0.78)
                        font.pointSize: root.isPlaying ? 8.5 : 10
                    }
                    hoverEnabled: true
                }

                MouseArea {
                    width: 18; height: 22
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.player) root.player.Next()
                    Text {
                        anchors.centerIn: parent
                        text: "›"
                        color: Qt.rgba(0.95, 0.95, 0.97, parent.containsMouse ? 0.95 : 0.55)
                        font.pointSize: 13
                    }
                    hoverEnabled: true
                }

                Text {
                    text: root.trackTitle
                    color: Qt.rgba(0.95, 0.95, 0.97, 0.68)
                    font.family: "SF Pro Text"
                    font.pointSize: 9.5
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }
}
