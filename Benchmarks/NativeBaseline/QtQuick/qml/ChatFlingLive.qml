import QtQuick
import Baseline
import Qt.labs.qmlmodels

Item {
    id: root

    Image {
        anchors.fill: parent
        source: "image://wallpaper/thread"
    }

    ListView {
        id: thread

        property bool follows: true

        y: 56
        width: parent.width
        height: parent.height - 104
        clip: true
        reuseItems: true
        currentIndex: -1
        cacheBuffer: 0
        boundsBehavior: Flickable.StopAtBounds
        model: runner.scene.items

        Component.onCompleted: positionViewAtEnd()
        onContentYChanged: follows = atYEnd
        onCountChanged: {
            if (follows)
                positionViewAtEnd();
        }

        PreciseWheel {
            view: thread
        }

        FadingScrollBar {
            view: thread
        }

        section.property: "day"
        section.labelPositioning: ViewSection.InlineLabels
        section.delegate: Item {
            id: header

            required property string section

            width: ListView.view.width
            height: 35

            Rectangle {
                anchors.centerIn: parent
                width: title.implicitWidth + 20
                height: 23
                radius: 11.5
                color: "#59000000"

                Text {
                    id: title

                    anchors.centerIn: parent
                    text: header.section
                    color: "white"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }

        delegate: DelegateChooser {
            role: "kind"

            DelegateChoice {
                roleValue: "text"
                Bubble {}
            }

            DelegateChoice {
                roleValue: "photo"

                Bubble {
                    id: photo

                    required property var photos
                    required property int photoHeight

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
    }

    Rectangle {
        width: parent.width
        height: 56
        color: Theme.background

        StandIn {
            x: 14
            y: 19
            width: 12
            height: 18
        }

        Repeater {
            model: 3

            StandIn {
                required property int index

                x: root.width - 32 - index * 28
                y: 19
                width: 18
                height: 18
            }
        }

        Avatar {
            x: 36
            y: 10
            width: 36
            name: "Weekend plans"
            hue: 210
            online: true
        }

        Text {
            x: 82
            y: 10
            text: "Weekend plans"
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }

        Text {
            x: 82
            y: 30
            text: "online"
            color: Theme.secondary
            font.pixelSize: 12
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 48
        color: Theme.background

        Repeater {
            model: [14, root.width - 64, root.width - 34]

            StandIn {
                required property real modelData

                x: modelData
                y: 14
                width: 20
                height: 20
            }
        }

        Text {
            x: 44
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: "Message"
            color: Theme.secondary
            font.pixelSize: 14
        }
    }
}
