import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3

Item {
    id: fullRoot

    property var app

    Layout.minimumWidth: Kirigami.Units.gridUnit * 22
    Layout.minimumHeight: Kirigami.Units.gridUnit * 12
    Layout.preferredWidth: Kirigami.Units.gridUnit * 26
    Layout.preferredHeight: Math.min(column.implicitHeight + Kirigami.Units.largeSpacing * 2, Kirigami.Units.gridUnit * 36)

    Rectangle {
        anchors.fill: parent
        visible: !app.cfgMatchTransparency || app.cfgThemeMode !== "follow"
        radius: Kirigami.Units.cornerRadius
        color: Qt.rgba(app.surfaceColor.r, app.surfaceColor.g, app.surfaceColor.b,
            app.cfgMatchTransparency ? 1.0 : app.cfgCustomOpacity / 100)
        border.color: app.borderColor
        border.width: 1
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        PlasmaComponents3.ScrollBar.vertical: PlasmaComponents3.ScrollBar {
            policy: PlasmaComponents3.ScrollBar.AsNeeded
        }

        ColumnLayout {
            id: column
            width: flick.width
            spacing: Kirigami.Units.largeSpacing

            ColumnLayout {
                Layout.fillWidth: true
                visible: !app.probeLoaded
                spacing: Kirigami.Units.smallSpacing

                PlasmaComponents3.BusyIndicator {
                    Layout.alignment: Qt.AlignHCenter
                    running: visible
                }
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: i18n("Looking for Steam…")
                    color: app.mutedColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: app.probeLoaded && !app.steamFound
                spacing: Kirigami.Units.smallSpacing

                Image {
                    Layout.alignment: Qt.AlignHCenter
                    source: app.iconSource
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    Layout.preferredWidth: Kirigami.Units.iconSizes.large
                    Layout.preferredHeight: Kirigami.Units.iconSizes.large
                    sourceSize.width: Kirigami.Units.iconSizes.large
                    sourceSize.height: Kirigami.Units.iconSizes.large
                }
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: i18n("We couldn't find Steam on this PC.")
                    color: app.textColor
                }
                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: i18n("If Steam is installed somewhere unusual, you can point the widget at it in settings.")
                    color: app.mutedColor
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Button {
                        text: i18n("Open settings")
                        icon.name: "configure"
                        onClicked: app.openSettings()
                    }
                    PlasmaComponents3.Button {
                        text: i18n("Install Steam")
                        icon.name: "download"
                        onClicked: Qt.openUrlExternally("https://store.steampowered.com/about/")
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: app.probeLoaded && app.steamFound
                spacing: Kirigami.Units.largeSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        text: i18n("Steam")
                        color: app.textColor
                        font.bold: true
                        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.2
                    }
                    Rectangle {
                        implicitWidth: statusLabel.implicitWidth + Kirigami.Units.smallSpacing * 2
                        implicitHeight: statusLabel.implicitHeight + Kirigami.Units.smallSpacing
                        radius: implicitHeight / 2
                        color: app.steamRunning ? "#3f7a1f" : Qt.rgba(app.mutedColor.r, app.mutedColor.g, app.mutedColor.b, 0.3)

                        PlasmaComponents3.Label {
                            id: statusLabel
                            anchors.centerIn: parent
                            text: app.steamRunning ? i18n("Running") : i18n("Closed")
                            color: app.steamRunning ? "#ffffff" : app.textColor
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            font.bold: true
                        }
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    PlasmaComponents3.Button {
                        visible: !app.steamRunning
                        text: i18n("Start Steam")
                        icon.name: "media-playback-start"
                        onClicked: app.startSteam()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: app.playNoteAppid >= 0
                    implicitHeight: noteRow.implicitHeight + Kirigami.Units.smallSpacing * 2
                    radius: Kirigami.Units.cornerRadius
                    color: app.tileColor
                    border.color: app.borderColor
                    border.width: 1

                    RowLayout {
                        id: noteRow
                        anchors.fill: parent
                        anchors.margins: Kirigami.Units.smallSpacing
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: i18n("Steam is closed. Start Steam to play %1.", app.playNoteName)
                            color: app.textColor
                        }
                        PlasmaComponents3.Button {
                            text: i18n("Start Steam")
                            onClicked: app.startSteam()
                        }
                        PlasmaComponents3.Button {
                            icon.name: "window-close"
                            display: PlasmaComponents3.Button.IconOnly
                            onClicked: {
                                app.playNoteAppid = -1;
                                app.playNoteName = "";
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        text: i18n("JUMP BACK IN")
                        color: app.mutedColor
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.bold: true
                    }
                    PlasmaComponents3.Label {
                        Layout.fillWidth: true
                        visible: app.recentGames.length === 0
                        wrapMode: Text.WordWrap
                        text: i18n("Play a game and it will show up here.")
                        color: app.mutedColor
                    }
                    Repeater {
                        model: app.recentGames

                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: modelData.name || ""
                                    color: app.textColor
                                    elide: Text.ElideRight
                                }
                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: app.gameMeta(modelData)
                                    color: app.mutedColor
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                Layout.preferredWidth: playRow.implicitWidth + Kirigami.Units.largeSpacing
                                Layout.preferredHeight: Kirigami.Units.gridUnit * 1.7
                                Layout.alignment: Qt.AlignVCenter
                                radius: Kirigami.Units.smallSpacing / 2
                                color: playMouse.pressed ? "#4c6b0e"
                                    : playMouse.containsMouse ? "#6a9a16" : "#5c7e10"

                                RowLayout {
                                    id: playRow
                                    anchors.centerIn: parent
                                    spacing: Kirigami.Units.smallSpacing / 2

                                    Kirigami.Icon {
                                        source: "media-playback-start"
                                        color: "#ffffff"
                                        Layout.preferredWidth: Kirigami.Units.iconSizes.small
                                        Layout.preferredHeight: Kirigami.Units.iconSizes.small
                                    }
                                    PlasmaComponents3.Label {
                                        text: i18n("Play")
                                        color: "#ffffff"
                                        font.bold: true
                                    }
                                }
                                MouseArea {
                                    id: playMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: app.playGame(modelData.appid, modelData.name || "")
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: app.cfgShowDownloads && (app.downloads.length > 0 || app.cfgIdleBehavior === "show")
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        text: app.downloads.length > 0 ? i18n("DOWNLOADING") : i18n("DOWNLOADS")
                        color: app.mutedColor
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.bold: true
                    }
                    PlasmaComponents3.Label {
                        visible: app.downloads.length === 0
                        text: i18n("All up to date")
                        color: app.mutedColor
                    }
                    Repeater {
                        model: app.downloads

                        ColumnLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing / 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.smallSpacing

                                PlasmaComponents3.Label {
                                    Layout.fillWidth: true
                                    text: modelData.name || ""
                                    color: app.textColor
                                    elide: Text.ElideRight
                                }
                                PlasmaComponents3.Label {
                                    visible: modelData.paused === true
                                    text: i18n("Paused")
                                    color: app.mutedColor
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                    font.bold: true
                                }
                            }
                            PlasmaComponents3.ProgressBar {
                                Layout.fillWidth: true
                                from: 0
                                to: (modelData.bytesToDownload || 0) > 0 ? modelData.bytesToDownload : 1
                                value: modelData.bytesDownloaded || 0
                                Kirigami.Theme.highlightColor: app.accentColor
                            }
                            RowLayout {
                                Layout.fillWidth: true

                                PlasmaComponents3.Label {
                                    text: i18n("%1 of %2", app.formatBytes(modelData.bytesDownloaded), app.formatBytes(modelData.bytesToDownload))
                                    color: app.mutedColor
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                                PlasmaComponents3.Label {
                                    text: (modelData.bytesToDownload || 0) > 0
                                        ? i18n("%1%", Math.round((modelData.bytesDownloaded || 0) * 100 / modelData.bytesToDownload))
                                        : ""
                                    color: app.mutedColor
                                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: app.cfgShowFriends
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Label {
                        text: app.friendsState === "ok"
                            ? i18np("FRIENDS · %1 ONLINE", "FRIENDS · %1 ONLINE", app.friendsOnlineCount)
                            : i18n("FRIENDS")
                        color: app.mutedColor
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.bold: true
                    }
                    RowLayout {
                        visible: app.friendsState === "loading"
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents3.BusyIndicator {
                            running: parent.visible
                            Layout.preferredWidth: Kirigami.Units.iconSizes.small
                            Layout.preferredHeight: Kirigami.Units.iconSizes.small
                        }
                        PlasmaComponents3.Label {
                            text: i18n("Loading friends…")
                            color: app.mutedColor
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: app.friendsState === "nokey"
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: i18n("Add a Steam API key in settings to see friends.")
                            color: app.mutedColor
                        }
                        PlasmaComponents3.Button {
                            text: i18n("Open settings")
                            icon.name: "configure"
                            onClicked: app.openSettings()
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: app.friendsState === "error"
                        spacing: Kirigami.Units.smallSpacing

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            text: app.accountId === ""
                                ? i18n("We couldn't find your Steam account on this PC.")
                                : i18n("Couldn't load friends. Check your API key and connection.")
                            color: app.mutedColor
                        }
                        PlasmaComponents3.Button {
                            text: i18n("Try again")
                            icon.name: "view-refresh"
                            onClicked: app.refreshFriends()
                        }
                    }
                    PlasmaComponents3.Label {
                        visible: app.friendsState === "ok" && app.friendsOnlineCount === 0
                        text: i18n("No friends online right now.")
                        color: app.mutedColor
                    }
                    Repeater {
                        model: app.friendsOnline.slice(0, 8)

                        RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            Rectangle {
                                Layout.preferredWidth: Kirigami.Units.smallSpacing
                                Layout.preferredHeight: Kirigami.Units.smallSpacing
                                Layout.alignment: Qt.AlignVCenter
                                radius: width / 2
                                color: modelData.gameextrainfo ? "#a4d007" : "#57cbde"
                            }
                            PlasmaComponents3.Label {
                                text: modelData.personaname || ""
                                color: app.textColor
                                elide: Text.ElideRight
                            }
                            PlasmaComponents3.Label {
                                Layout.fillWidth: true
                                text: modelData.gameextrainfo
                                    ? i18n("— in %1", modelData.gameextrainfo)
                                    : i18n("— online")
                                color: app.mutedColor
                                font.pointSize: Kirigami.Theme.smallFont.pointSize
                                elide: Text.ElideRight
                            }
                        }
                    }
                    PlasmaComponents3.Label {
                        visible: app.friendsOnlineCount > 8
                        text: i18n("+%1 more", app.friendsOnlineCount - 8)
                        color: app.mutedColor
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                    }
                }

                PlasmaComponents3.Label {
                    Layout.fillWidth: true
                    visible: app.isDesktop && app.cfgShowLibraryTotals
                    wrapMode: Text.WordWrap
                    text: i18np("%1 game installed", "%1 games installed", app.totals.gameCount)
                        + " · " + app.formatBytes(app.totals.totalBytes) + " " + i18n("total")
                        + " · " + i18np("%1 drive", "%1 drives", app.totals.libraryCount)
                    color: app.mutedColor
                    font.pointSize: Kirigami.Theme.smallFont.pointSize
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    PlasmaComponents3.Button {
                        text: i18n("Open Steam")
                        highlighted: true
                        onClicked: app.startSteam()
                    }
                    PlasmaComponents3.Button {
                        text: i18n("Library")
                        icon.name: "applications-games"
                        onClicked: app.openLibrary()
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
