import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "configure"
        source: "../config/configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Library")
        icon: "applications-games"
        source: "../config/configLibrary.qml"
    }
    ConfigCategory {
        name: i18n("Friends")
        icon: "system-users"
        source: "../config/configFriends.qml"
    }
    ConfigCategory {
        name: i18n("Appearance")
        icon: "preferences-desktop-color"
        source: "../config/configAppearance.qml"
    }
}
