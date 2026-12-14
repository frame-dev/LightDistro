import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#162e38"
            Column {
                anchors.centerIn: parent
                spacing: 24
                Image {
                    source: "logo.svg"
                    width: 100; height: 100
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: qsTr("Making room for you.")
                    color: "#edf7f5"
                    font.pixelSize: 28
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: qsTr("Your lightweight desktop is being installed.\nKeep the USB connected until installation finishes.")
                    color: "#b7d0d1"
                    font.pixelSize: 16
                    horizontalAlignment: Text.AlignHCenter
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }
}
