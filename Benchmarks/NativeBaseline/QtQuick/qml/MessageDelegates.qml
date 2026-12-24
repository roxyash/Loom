import QtQuick
import Baseline
import Qt.labs.qmlmodels

DelegateChooser {
    id: chooser

    property real bubbleWidth: 420

    role: "kind"

    DelegateChoice {
        roleValue: "text"
        Bubble {
            bubbleWidth: chooser.bubbleWidth
        }
    }

    DelegateChoice {
        roleValue: "photo"

        Bubble {
            id: photo

            required property var photos
            required property int photoHeight

            bubbleWidth: chooser.bubbleWidth

            Photo {
                width: 320
                height: photo.photoHeight
                number: photo.photos[0]
                hue: photo.hue
            }
        }
    }

    DelegateChoice {
        roleValue: "album"

        Bubble {
            id: album

            required property var photos

            bubbleWidth: chooser.bubbleWidth

            Photo {
                width: 320
                height: 198.4
                number: album.photos[0]
                hue: album.hue
                radii: Qt.vector4d(14, 14, 0, 0)
            }

            Repeater {
                model: 3

                Photo {
                    required property int index

                    x: index * (width + 2)
                    y: 200.4
                    width: 316 / 3
                    height: width
                    number: album.photos[index + 1]
                    hue: album.hue + index * 20
                    radii: Qt.vector4d(0, 0, index === 0 ? 14 : 0, index === 2 ? 14 : 0)
                }
            }

            Rectangle {
                x: 316 / 3 * 2 + 2 - width - 5
                y: 200.4 + 316 / 3 - height - 5
                width: length.implicitWidth + 12
                height: 18
                radius: 8
                color: "#88000000"

                Text {
                    id: length

                    anchors.centerIn: parent
                    text: "0:" + (10 + album.hue % 49)
                    color: "white"
                    font.pixelSize: 11
                }
            }
        }
    }

    DelegateChoice {
        roleValue: "voice"

        Bubble {
            id: voice

            required property var peaks
            required property real progress
            required property string duration

            bubbleWidth: chooser.bubbleWidth

            Rectangle {
                width: 40
                height: 40
                radius: 20
                color: voice.out ? "white" : Theme.accent

                StandIn {
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                }
            }

            Waveform {
                x: 50
                y: 2
                width: 180
                height: 20
                peaks: voice.peaks
                played: voice.progress
                color: voice.out ? "#80ffffff" : "#662481cc"
                playedColor: voice.out ? "white" : Theme.accent
            }

            Text {
                x: 50
                y: 24
                height: 14
                text: voice.duration
                color: voice.faint
                font.pixelSize: 11
            }
        }
    }

    DelegateChoice {
        roleValue: "file"

        Bubble {
            id: file

            required property int size
            required property real progress
            required property string file

            bubbleWidth: chooser.bubbleWidth

            Rectangle {
                width: 44
                height: 44
                radius: 10
                color: Qt.hsla(file.hue / 360, 0.6, 0.55, 1)

                ProgressRing {
                    anchors.centerIn: parent
                    width: 34
                    height: 35
                    progress: file.progress
                    color: "white"

                    RotationAnimation on rotation {
                        from: 0
                        to: 360
                        duration: 2000
                        loops: Animation.Infinite
                    }
                }
            }

            Text {
                x: 54
                y: 4
                width: Math.min(implicitWidth, 342)
                height: 18
                elide: Text.ElideMiddle
                text: file.file
                color: file.ink
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            Text {
                x: 54
                y: 25
                height: 15
                text: (file.progress * file.size).toFixed(1) + " of " + file.size + " MB"
                color: file.faint
                font.pixelSize: 12
            }
        }
    }

    DelegateChoice {
        roleValue: "sticker"

        Bubble {
            id: sticker

            bubbleWidth: chooser.bubbleWidth
            plain: true

            Sticker {
                width: 160
                height: 160
                number: sticker.hue
            }
        }
    }

    DelegateChoice {
        roleValue: "link"

        Bubble {
            id: link

            required property string linkSite
            required property string linkTitle
            required property string linkText
            required property int linkPhoto

            bubbleWidth: chooser.bubbleWidth

            Item {
                width: 320
                height: Math.max(64, preview.implicitHeight + 12)

                Rectangle {
                    width: 3
                    height: parent.height
                    color: link.out ? "white" : Theme.accent
                }

                Column {
                    id: preview

                    x: 10
                    y: 6
                    width: 244
                    spacing: 2

                    Text {
                        height: 15
                        text: link.linkSite
                        color: link.out ? "white" : Theme.accent
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        text: link.linkTitle
                        color: link.ink
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 3
                        text: link.linkText
                        color: link.faint
                        font.pixelSize: 12
                    }
                }

                Photo {
                    x: 262
                    y: 6
                    width: 52
                    height: 52
                    number: link.linkPhoto
                    hue: link.hue
                    radii: Qt.vector4d(8, 8, 8, 8)
                }
            }
        }
    }
}
