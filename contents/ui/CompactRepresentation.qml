import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

MouseArea {
    id: compactRoot

    property var app

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    property bool wasExpanded: false

    hoverEnabled: true

    Layout.minimumWidth: vertical ? Kirigami.Units.iconSizes.medium : content.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.minimumHeight: vertical ? content.implicitHeight + Kirigami.Units.smallSpacing * 2 : Kirigami.Units.iconSizes.medium
    Layout.preferredWidth: Layout.minimumWidth
    Layout.preferredHeight: Layout.minimumHeight

    onPressed: wasExpanded = app.expanded
    onClicked: app.expanded = !wasExpanded

    Rectangle {
        anchors.fill: parent
        visible: !app.cfgMatchTransparency
        radius: Kirigami.Units.cornerRadius
        color: Qt.rgba(app.surfaceColor.r, app.surfaceColor.g, app.surfaceColor.b, app.cfgCustomOpacity / 100)
        border.color: app.borderColor
        border.width: 1
    }

    GridLayout {
        id: content
        anchors.centerIn: parent
        flow: compactRoot.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        columns: compactRoot.vertical ? 1 : 3
        rows: compactRoot.vertical ? 3 : 1
        columnSpacing: Kirigami.Units.smallSpacing
        rowSpacing: Kirigami.Units.smallSpacing

        Image {
            source: app.iconSource
            fillMode: Image.PreserveAspectFit
            smooth: true
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: Kirigami.Units.iconSizes.medium
            Layout.preferredHeight: Kirigami.Units.iconSizes.medium
            sourceSize.width: Kirigami.Units.iconSizes.medium
            sourceSize.height: Kirigami.Units.iconSizes.medium
        }

        Rectangle {
            visible: app.cfgBadgeDownloads && app.downloads.length > 0
            Layout.alignment: Qt.AlignCenter
            implicitWidth: downloadLabel.implicitWidth + Kirigami.Units.smallSpacing * 2
            implicitHeight: downloadLabel.implicitHeight + Kirigami.Units.smallSpacing
            radius: implicitHeight / 2
            color: app.accentColor

            PlasmaComponents3.Label {
                id: downloadLabel
                anchors.centerIn: parent
                text: i18n("%1%", app.downloadPercent)
                color: Kirigami.Theme.highlightedTextColor
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                font.bold: true
            }
        }

        Rectangle {
            visible: app.cfgBadgeFriends && app.friendsState === "ok" && app.friendsOnlineCount > 0
            Layout.alignment: Qt.AlignCenter
            implicitWidth: friendsLabel.implicitWidth + Kirigami.Units.smallSpacing * 2
            implicitHeight: friendsLabel.implicitHeight + Kirigami.Units.smallSpacing
            radius: implicitHeight / 2
            color: app.accentColor

            PlasmaComponents3.Label {
                id: friendsLabel
                anchors.centerIn: parent
                text: String(app.friendsOnlineCount)
                color: Kirigami.Theme.highlightedTextColor
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                font.bold: true
            }
        }
    }
}
