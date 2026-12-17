import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: page

    property int cfg_recentCount
    property string cfg_sortBy
    property alias cfg_showDownloads: showDownloads.checked
    property string cfg_idleBehavior
    property alias cfg_startSteamOnPlay: startSteamOnPlay.checked
    property int cfg_refreshMinutes

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: recentCount
            Kirigami.FormData.label: i18n("Recent games to show:")
            model: [3, 5, 8]
            currentIndex: Math.max(0, indexOfValue(page.cfg_recentCount))
            onActivated: page.cfg_recentCount = currentValue
        }

        QQC2.ComboBox {
            id: sortBy
            Kirigami.FormData.label: i18n("Sort recent games by:")
            textRole: "text"
            valueRole: "value"
            model: [
                { "text": i18n("Last played"), "value": "last" },
                { "text": i18n("Most played"), "value": "most" }
            ]
            currentIndex: Math.max(0, indexOfValue(page.cfg_sortBy))
            onActivated: page.cfg_sortBy = currentValue
        }

        QQC2.CheckBox {
            id: showDownloads
            text: i18n("Show download progress")
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("When nothing is downloading:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.RadioButton {
                text: i18n("Hide the downloads section")
                checked: page.cfg_idleBehavior === "hide"
                onToggled: {
                    if (checked) {
                        page.cfg_idleBehavior = "hide";
                    }
                }
            }
            QQC2.RadioButton {
                text: i18n("Show \"All up to date\"")
                checked: page.cfg_idleBehavior === "show"
                onToggled: {
                    if (checked) {
                        page.cfg_idleBehavior = "show";
                    }
                }
            }
        }

        QQC2.CheckBox {
            id: startSteamOnPlay
            text: i18n("Start Steam when I press Play")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Games always launch through Steam, so the overlay, Proton, and your per-game settings apply exactly as normal.")
            color: Kirigami.Theme.textColor
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        QQC2.ComboBox {
            id: refreshMinutes
            Kirigami.FormData.label: i18n("Check for changes:")
            textRole: "text"
            valueRole: "value"
            model: [
                { "text": i18n("Every minute"), "value": 1 },
                { "text": i18n("Every 5 minutes"), "value": 5 }
            ]
            currentIndex: Math.max(0, indexOfValue(page.cfg_refreshMinutes))
            onActivated: page.cfg_refreshMinutes = currentValue
        }
    }
}
