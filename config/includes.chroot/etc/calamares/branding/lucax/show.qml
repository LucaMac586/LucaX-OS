import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation

    Slide {
        Image {
            id: logo
            source: "logo-lucax.png"
            width: 220; height: 220
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
        }
        Text {
            anchors.horizontalCenter: logo.horizontalCenter
            anchors.top: logo.bottom
            anchors.topMargin: 12
            text: "Instalando LucaX..."
            color: "#ffffff"
            font.pixelSize: 18
            horizontalAlignment: Text.AlignHCenter
            width: presentation.width
        }
    }

    function onActivate() {
        presentation.currentSlide = 0;
    }
}
