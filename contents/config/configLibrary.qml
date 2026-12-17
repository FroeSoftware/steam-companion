import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support

KCM.SimpleKCM {
    id: page

    property alias cfg_steamPathOverride: steamPathOverride.text
    property var cfg_excludedLibraries: []
    property alias cfg_showLibraryTotals: showLibraryTotals.checked

    property bool probeDone: false
    property bool steamFound: false
    property string detectedPath: ""
    property var detectedLibraries: []

    onCfg_steamPathOverrideChanged: probeDebounce.restart()

    function dq(value) {
        return "\"" + String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\$/g, "\\$").replace(/`/g, "\\`") + "\"";
    }

    function formatBytes(bytes) {
        var value = Number(bytes) || 0;
        var units = ["B", "KB", "MB", "GB", "TB"];
        var unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        var text = unit === 0 ? String(Math.round(value))
            : value >= 100 ? String(Math.round(value))
            : value.toFixed(1);
        return text + " " + units[unit];
    }

    function runProbe() {
        var script = Qt.resolvedUrl("../code/steam_probe.py").toString().replace("file://", "");
        var cmd = "python3 " + dq(script);
        if (cfg_steamPathOverride !== "") {
            cmd += " --steam-path " + dq(cfg_steamPathOverride);
        }
        probeSource.disconnectSource(cmd);
        probeSource.connectSource(cmd);
    }

    function handleProbeOutput(stdout) {
        probeDone = true;
        var data = null;
        try {
            data = JSON.parse(stdout);
        } catch (e) {
            data = null;
        }
        if (!data) {
            steamFound = false;
            detectedPath = "";
            detectedLibraries = [];
            return;
        }
        steamFound = data.found === true;
        detectedPath = data.steamPath || "";
        detectedLibraries = data.libraries || [];
    }

    function setLibraryIncluded(path, included) {
        var list = (cfg_excludedLibraries || []).slice();
        var index = list.indexOf(path);
        if (included && index !== -1) {
            list.splice(index, 1);
        } else if (!included && index === -1) {
            list.push(path);
        } else {
            return;
        }
        cfg_excludedLibraries = list;
    }

    Plasma5Support.DataSource {
        id: probeSource
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            page.handleProbeOutput(data["stdout"] || "");
        }
    }

    Timer {
        id: probeDebounce
        interval: 800
        repeat: false
        onTriggered: page.runProbe()
    }

    Component.onCompleted: runProbe()

    Kirigami.FormLayout {
        QQC2.Label {
            Kirigami.FormData.label: i18n("Steam folder:")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: !page.probeDone
                ? i18n("Looking for Steam…")
                : page.steamFound
                    ? page.detectedPath
                    : i18n("Not found")
        }

        QQC2.TextField {
            id: steamPathOverride
            Kirigami.FormData.label: i18n("Use this folder instead:")
            Layout.fillWidth: true
            placeholderText: i18n("Leave empty to detect automatically")
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Flatpak Steam is detected automatically.")
            color: Kirigami.Theme.textColor
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        Kirigami.Heading {
            Kirigami.FormData.isSection: true
            text: i18n("Game libraries")
            level: 3
        }

        QQC2.Label {
            Layout.fillWidth: true
            visible: page.probeDone && page.detectedLibraries.length === 0
            wrapMode: Text.WordWrap
            text: page.steamFound
                ? i18n("No libraries detected yet.")
                : i18n("Libraries will show up here once Steam is found.")
            color: Kirigami.Theme.textColor
            opacity: 0.7
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: page.detectedLibraries.length > 0
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: page.detectedLibraries

                QQC2.CheckBox {
                    required property var modelData
                    Layout.fillWidth: true
                    text: i18n("%1 (%2 games · %3)", modelData.path, modelData.gameCount, page.formatBytes(modelData.totalBytes))
                    checked: (page.cfg_excludedLibraries || []).indexOf(modelData.path) === -1
                    onToggled: page.setLibraryIncluded(modelData.path, checked)
                }
            }

            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: i18n("Unchecked libraries are left out of the recent games list.")
                color: Kirigami.Theme.textColor
                opacity: 0.7
                font.pointSize: Kirigami.Theme.smallFont.pointSize
            }
        }

        QQC2.CheckBox {
            id: showLibraryTotals
            text: i18n("Show library totals on the desktop widget")
        }
    }
}
