import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

KCM.SimpleKCM {
    id: page

    property alias cfg_showFriends: showFriends.checked
    property alias cfg_apiKey: apiKey.text

    property bool probeDone: false
    property string accountId: ""
    property string accountName: ""
    property bool testing: false
    property string testMessage: ""
    property bool testOk: false

    function dq(value) {
        return "\"" + String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\$/g, "\\$").replace(/`/g, "\\`") + "\"";
    }

    function runProbe() {
        var script = Qt.resolvedUrl("../code/steam_probe.py").toString().replace("file://", "");
        var cmd = "python3 " + dq(script);
        var override = Plasmoid.configuration.steamPathOverride || "";
        if (override !== "") {
            cmd += " --steam-path " + dq(override);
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
        if (!data || !data.account) {
            accountId = "";
            accountName = "";
            return;
        }
        // SteamID64 overflows JS safe integers; keep it a string end to end.
        accountId = String(data.account.steamId64 || "");
        accountName = data.account.accountName || "";
    }

    function testKey() {
        if (apiKey.text === "") {
            testOk = false;
            testMessage = i18n("Paste a key first, then test it.");
            return;
        }
        if (accountId === "") {
            testOk = false;
            testMessage = i18n("We couldn't find your Steam account on this PC, so there's nothing to test against yet.");
            return;
        }
        testing = true;
        testMessage = i18n("Testing…");
        var xhr = new XMLHttpRequest();
        xhr.timeout = 15000;
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            page.testing = false;
            if (xhr.status === 200) {
                var ok = false;
                try {
                    var parsed = JSON.parse(xhr.responseText);
                    ok = parsed.response && parsed.response.players && parsed.response.players.length > 0;
                } catch (e) {
                    ok = false;
                }
                page.testOk = ok;
                page.testMessage = ok
                    ? i18n("That key works.")
                    : i18n("Steam answered, but didn't recognize that key. Check you copied the whole key.");
            } else if (xhr.status === 401 || xhr.status === 403) {
                page.testOk = false;
                page.testMessage = i18n("That key didn't work. Check you copied the whole key.");
            } else {
                page.testOk = false;
                page.testMessage = i18n("Couldn't reach Steam to test the key. Check your connection and try again.");
            }
        };
        xhr.open("GET", "https://api.steampowered.com/ISteamUser/GetPlayerSummaries/v2/?key="
            + encodeURIComponent(apiKey.text) + "&steamids=" + encodeURIComponent(accountId));
        xhr.send();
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

    Component.onCompleted: runProbe()

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: showFriends
            text: i18n("Show friends online")
        }

        QQC2.Label {
            Kirigami.FormData.label: i18n("Your Steam account:")
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: !page.probeDone
                ? i18n("Looking for your account…")
                : page.accountId === ""
                    ? i18n("Not found on this PC")
                    : page.accountName !== ""
                        ? i18n("%1 (%2)", page.accountName, page.accountId)
                        : page.accountId
        }

        QQC2.TextField {
            id: apiKey
            Kirigami.FormData.label: i18n("Steam API key:")
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: i18n("Paste your key here")
        }

        RowLayout {
            spacing: Kirigami.Units.smallSpacing

            QQC2.Button {
                text: i18n("Test key")
                icon.name: "dialog-ok-apply"
                enabled: !page.testing
                onClicked: page.testKey()
            }
            QQC2.Button {
                text: i18n("Get a free key")
                icon.name: "internet-services"
                onClicked: Qt.openUrlExternally("https://steamcommunity.com/dev/apikey")
            }
            QQC2.BusyIndicator {
                running: page.testing
                visible: page.testing
                Layout.preferredWidth: Kirigami.Units.iconSizes.small
                Layout.preferredHeight: Kirigami.Units.iconSizes.small
            }
        }

        QQC2.Label {
            Layout.fillWidth: true
            visible: page.testMessage !== ""
            wrapMode: Text.WordWrap
            text: page.testMessage
            color: page.testing
                ? Kirigami.Theme.disabledTextColor
                : page.testOk
                    ? Kirigami.Theme.positiveTextColor
                    : Kirigami.Theme.negativeTextColor
        }

        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: i18n("Friends is the only part that uses the internet. Everything else works offline. Your key stays on this PC and is only sent to Steam.")
            color: Kirigami.Theme.textColor
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }
}
