import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: page

    property string cfg_themeMode
    property alias cfg_useAccent: useAccent.checked
    property alias cfg_matchSystemTransparency: matchTransparency.checked
    property int cfg_customOpacity
    property alias cfg_badgeDownloads: badgeDownloads.checked
    property alias cfg_badgeFriends: badgeFriends.checked

    Kirigami.FormLayout {
        ColumnLayout {
            Kirigami.FormData.label: i18n("Theme:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.RadioButton {
                text: i18n("Follow my Plasma theme")
                checked: page.cfg_themeMode === "follow"
                onToggled: {
                    if (checked) {
                        page.cfg_themeMode = "follow";
                    }
                }
            }
            QQC2.RadioButton {
                text: i18n("Always dark")
                checked: page.cfg_themeMode === "dark"
                onToggled: {
                    if (checked) {
                        page.cfg_themeMode = "dark";
                    }
                }
            }
            QQC2.RadioButton {
                text: i18n("Always light")
                checked: page.cfg_themeMode === "light"
                onToggled: {
                    if (checked) {
                        page.cfg_themeMode = "light";
                    }
                }
            }
        }

        QQC2.CheckBox {
            id: useAccent
            text: i18n("Use my system accent color")
        }

        Kirigami.Heading {
            Kirigami.FormData.isSection: true
            text: i18n("Transparency")
            level: 3
        }

        QQC2.CheckBox {
            id: matchTransparency
            text: i18n("Match system transparency")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Matching uses Plasma's own translucency and blur behind the popover, like your panels and menus.")
            color: Kirigami.Theme.textColor
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Widget opacity:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: opacitySlider
                Layout.fillWidth: true
                enabled: !matchTransparency.checked
                from: 40
                to: 100
                stepSize: 1
                snapMode: QQC2.Slider.SnapAlways
                value: page.cfg_customOpacity
                onMoved: page.cfg_customOpacity = Math.round(value)
            }
            QQC2.Label {
                text: i18n("%1%", Math.round(opacitySlider.value))
                color: Kirigami.Theme.textColor
                opacity: 0.7
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Turn off matching to set your own opacity, from 40% to 100%.")
            color: Kirigami.Theme.textColor
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Kirigami.Heading {
            Kirigami.FormData.isSection: true
            text: i18n("Panel icon badges")
            level: 3
        }

        QQC2.CheckBox {
            id: badgeDownloads
            text: i18n("Download percentage")
        }

        QQC2.CheckBox {
            id: badgeFriends
            text: i18n("Friends online count")
        }
    }
}
