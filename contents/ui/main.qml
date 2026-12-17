import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: Plasmoid.configuration.matchSystemTransparency
        ? PlasmaCore.Types.StandardBackground
        : PlasmaCore.Types.NoBackground

    switchWidth: Kirigami.Units.gridUnit * 16
    switchHeight: Kirigami.Units.gridUnit * 20

    toolTipMainText: i18n("Steam Companion")
    toolTipSubText: !root.probeLoaded
        ? i18n("Looking for Steam…")
        : !root.steamFound
            ? i18n("Steam not found on this PC")
            : root.steamRunning
                ? i18n("Steam is running")
                : i18n("Steam is closed")

    compactRepresentation: CompactRepresentation {
        app: root
    }
    fullRepresentation: FullRepresentation {
        app: root
    }

    readonly property int cfgRecentCount: Plasmoid.configuration.recentCount
    readonly property string cfgSortBy: Plasmoid.configuration.sortBy
    readonly property bool cfgShowDownloads: Plasmoid.configuration.showDownloads
    readonly property string cfgIdleBehavior: Plasmoid.configuration.idleBehavior
    readonly property bool cfgStartSteamOnPlay: Plasmoid.configuration.startSteamOnPlay
    readonly property int cfgRefreshMinutes: Plasmoid.configuration.refreshMinutes
    readonly property string cfgSteamPathOverride: Plasmoid.configuration.steamPathOverride
    readonly property var cfgExcludedLibraries: Plasmoid.configuration.excludedLibraries
    readonly property bool cfgShowLibraryTotals: Plasmoid.configuration.showLibraryTotals
    readonly property bool cfgShowFriends: Plasmoid.configuration.showFriends
    readonly property string cfgApiKey: Plasmoid.configuration.apiKey
    readonly property string cfgThemeMode: Plasmoid.configuration.themeMode
    readonly property bool cfgUseAccent: Plasmoid.configuration.useAccent
    readonly property bool cfgMatchTransparency: Plasmoid.configuration.matchSystemTransparency
    readonly property int cfgCustomOpacity: Plasmoid.configuration.customOpacity
    readonly property bool cfgBadgeDownloads: Plasmoid.configuration.badgeDownloads
    readonly property bool cfgBadgeFriends: Plasmoid.configuration.badgeFriends

    readonly property color surfaceColor: cfgThemeMode === "dark" ? "#232629"
        : cfgThemeMode === "light" ? "#fcfcfc"
        : Kirigami.Theme.backgroundColor
    readonly property color textColor: cfgThemeMode === "dark" ? "#eff0f1"
        : cfgThemeMode === "light" ? "#232629"
        : Kirigami.Theme.textColor
    // Follow-theme muted text: pick the grey by background lightness.
    // (Kirigami.Theme.disabledTextColor measures ~1.65:1 in Breeze Light.)
    readonly property color mutedColor: cfgThemeMode === "dark" ? "#a7adb3"
        : cfgThemeMode === "light" ? "#5c646b"
        : (0.299 * Kirigami.Theme.backgroundColor.r
            + 0.587 * Kirigami.Theme.backgroundColor.g
            + 0.114 * Kirigami.Theme.backgroundColor.b) > 0.5 ? "#5c646b" : "#a7adb3"
    readonly property color tileColor: cfgThemeMode === "dark" ? "#31363b"
        : cfgThemeMode === "light" ? "#e9ebec"
        : Kirigami.Theme.alternateBackgroundColor
    readonly property color borderColor: Qt.rgba(textColor.r, textColor.g, textColor.b, 0.18)
    readonly property color accentColor: cfgUseAccent ? Kirigami.Theme.highlightColor : "#1a9fff"

    readonly property bool isDesktop: Plasmoid.formFactor === PlasmaCore.Types.Planar
    readonly property url iconSource: Qt.resolvedUrl("../images/froe-mark.png")

    property bool probeLoaded: false
    property bool steamFound: false
    property bool steamRunning: false
    property string steamPath: ""
    property string installType: "native"
    property string accountId: ""
    property string accountName: ""
    property var libraries: []
    property var games: []
    property var downloads: []
    property var totals: ({ "gameCount": 0, "totalBytes": 0, "libraryCount": 0 })
    property var recentGames: []
    property int downloadPercent: 0

    property string friendsState: "idle"
    property var friendsOnline: []
    property int friendsOnlineCount: 0
    property int friendsSeq: 0

    property int playNoteAppid: -1
    property string playNoteName: ""

    onCfgRecentCountChanged: computeRecent()
    onCfgSortByChanged: computeRecent()
    onCfgExcludedLibrariesChanged: computeRecent()
    onCfgSteamPathOverrideChanged: refreshProbe()
    onCfgShowFriendsChanged: refreshFriends()
    onCfgApiKeyChanged: refreshFriends()
    onSteamRunningChanged: {
        if (steamRunning) {
            playNoteAppid = -1;
            playNoteName = "";
        }
    }
    onExpandedChanged: {
        if (expanded) {
            refreshProbe();
        }
    }

    function dq(value) {
        return "\"" + String(value).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\$/g, "\\$").replace(/`/g, "\\`") + "\"";
    }

    function probeCommand() {
        var script = Qt.resolvedUrl("../code/steam_probe.py").toString().replace("file://", "");
        var cmd = "python3 " + dq(script);
        if (cfgSteamPathOverride !== "") {
            cmd += " --steam-path " + dq(cfgSteamPathOverride);
        }
        return cmd;
    }

    function refreshProbe() {
        var cmd = probeCommand();
        probeSource.disconnectSource(cmd);
        probeSource.connectSource(cmd);
    }

    function handleProbeOutput(stdout) {
        var data = null;
        try {
            data = JSON.parse(stdout);
        } catch (e) {
            data = null;
        }
        probeLoaded = true;
        if (!data) {
            steamFound = false;
            steamRunning = false;
            return;
        }
        steamFound = data.found === true;
        steamRunning = data.steamRunning === true;
        steamPath = data.steamPath || "";
        installType = data.installType || "native";
        // SteamID64 overflows JS safe integers; keep it a string end to end.
        accountId = data.account ? String(data.account.steamId64 || "") : "";
        accountName = data.account ? (data.account.accountName || "") : "";
        libraries = data.libraries || [];
        games = data.games || [];
        downloads = data.downloads || [];
        totals = data.totals || ({ "gameCount": 0, "totalBytes": 0, "libraryCount": 0 });
        var done = 0;
        var total = 0;
        for (var i = 0; i < downloads.length; i++) {
            done += downloads[i].bytesDownloaded || 0;
            total += downloads[i].bytesToDownload || 0;
        }
        downloadPercent = total > 0 ? Math.round(done * 100 / total) : 0;
        computeRecent();
        refreshFriends();
    }

    function computeRecent() {
        var excluded = cfgExcludedLibraries || [];
        var list = [];
        for (var i = 0; i < games.length; i++) {
            var g = games[i];
            if (excluded.indexOf(g.libraryPath) !== -1) {
                continue;
            }
            if (cfgSortBy === "most") {
                if ((g.playtimeMinutes || 0) > 0) {
                    list.push(g);
                }
            } else if ((g.lastPlayed || 0) > 0) {
                list.push(g);
            }
        }
        if (cfgSortBy === "most") {
            list.sort(function (a, b) { return (b.playtimeMinutes || 0) - (a.playtimeMinutes || 0); });
        } else {
            list.sort(function (a, b) { return (b.lastPlayed || 0) - (a.lastPlayed || 0); });
        }
        recentGames = list.slice(0, Math.max(0, cfgRecentCount));
    }

    function formatBytes(bytes) {
        var value = Number(bytes) || 0;
        var units = ["B", "KB", "MB", "GB", "TB"];
        var unit = 0;
        while (value >= 1000 && unit < units.length - 1) {
            value /= 1000;
            unit++;
        }
        var text = unit === 0 ? String(Math.round(value))
            : value >= 100 ? String(Math.round(value))
            : value.toFixed(1);
        return text + " " + units[unit];
    }

    function formatPlaytime(minutes) {
        var mins = Number(minutes) || 0;
        if (mins < 60) {
            return i18n("%1 min total", Math.round(mins));
        }
        var hours = mins / 60;
        if (hours < 10) {
            var rounded = Math.round(hours * 10) / 10;
            if (rounded === 1) {
                return i18n("1 hr total");
            }
            return i18n("%1 hrs total", rounded);
        }
        return i18n("%1 hrs total", Math.round(hours));
    }

    function humanizeLastPlayed(timestamp) {
        var diff = Math.floor(Date.now() / 1000) - (Number(timestamp) || 0);
        if (diff < 60) {
            return i18n("Played just now");
        }
        if (diff < 3600) {
            return i18n("Played %1 min ago", Math.floor(diff / 60));
        }
        if (diff < 86400) {
            var hours = Math.floor(diff / 3600);
            return hours === 1 ? i18n("Played 1 hr ago") : i18n("Played %1 hrs ago", hours);
        }
        var days = Math.floor(diff / 86400);
        if (days === 1) {
            return i18n("Yesterday");
        }
        if (days < 7) {
            return i18n("%1 days ago", days);
        }
        if (days < 30) {
            var weeks = Math.floor(days / 7);
            return weeks === 1 ? i18n("1 week ago") : i18n("%1 weeks ago", weeks);
        }
        if (days < 365) {
            var months = Math.floor(days / 30);
            return months === 1 ? i18n("1 month ago") : i18n("%1 months ago", months);
        }
        var years = Math.floor(days / 365);
        return years === 1 ? i18n("1 year ago") : i18n("%1 years ago", years);
    }

    function gameMeta(game) {
        var text = humanizeLastPlayed(game.lastPlayed);
        if ((game.playtimeMinutes || 0) > 0) {
            text += " · " + formatPlaytime(game.playtimeMinutes);
        }
        return text;
    }

    property var launchFallbacks: ({})
    property int launchSeq: 0

    function steamCommand(args) {
        return installType === "flatpak"
            ? "flatpak run com.valvesoftware.Steam " + args
            : "steam " + args;
    }

    // Launch through the Steam client binary in silent mode so Steam's main
    // window does not pop up; fall back to the steam:// protocol URL only
    // if the command exits non-zero.
    function runSteamCommand(args, fallbackUrl) {
        launchSeq++;
        var cmd = steamCommand(args) + " #froe" + launchSeq;
        launchFallbacks[cmd] = fallbackUrl;
        launchSource.connectSource(cmd);
    }

    function playGame(appid, name) {
        var id = Math.floor(Number(appid)) || 0;
        if (id <= 0) {
            return;
        }
        if (steamRunning || cfgStartSteamOnPlay) {
            playNoteAppid = -1;
            playNoteName = "";
            runSteamCommand("-silent -applaunch " + id, "steam://rungameid/" + id);
        } else {
            playNoteAppid = id;
            playNoteName = name;
        }
    }

    function startSteam() {
        runSteamCommand("-silent", "steam://open/main");
    }

    function openLibrary() {
        Qt.openUrlExternally("steam://open/games");
    }

    function openSettings() {
        var action = Plasmoid.internalAction("configure");
        if (action) {
            action.trigger();
        }
    }

    function refreshFriends() {
        friendsSeq++;
        var seq = friendsSeq;
        if (!cfgShowFriends) {
            friendsState = "idle";
            friendsOnline = [];
            friendsOnlineCount = 0;
            return;
        }
        if (!steamFound || accountId === "") {
            friendsState = "error";
            friendsOnline = [];
            friendsOnlineCount = 0;
            return;
        }
        if (cfgApiKey === "") {
            friendsState = "nokey";
            friendsOnline = [];
            friendsOnlineCount = 0;
            return;
        }
        friendsState = "loading";
        var xhr = new XMLHttpRequest();
        xhr.timeout = 15000;
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || seq !== root.friendsSeq) {
                return;
            }
            if (xhr.status !== 200) {
                root.friendsState = "error";
                root.friendsOnline = [];
                root.friendsOnlineCount = 0;
                return;
            }
            var ids = [];
            try {
                var parsed = JSON.parse(xhr.responseText);
                var list = parsed.friendslist && parsed.friendslist.friends ? parsed.friendslist.friends : [];
                for (var i = 0; i < list.length; i++) {
                    ids.push(list[i].steamid);
                }
            } catch (e) {
                root.friendsState = "error";
                return;
            }
            if (ids.length === 0) {
                root.friendsOnline = [];
                root.friendsOnlineCount = 0;
                root.friendsState = "ok";
                return;
            }
            root.fetchSummaries(ids, 0, [], seq);
        };
        xhr.open("GET", "https://api.steampowered.com/ISteamUser/GetFriendList/v1/?key="
            + encodeURIComponent(cfgApiKey) + "&steamid=" + encodeURIComponent(accountId) + "&relationship=friend");
        xhr.send();
    }

    function fetchSummaries(ids, index, acc, seq) {
        if (index >= ids.length) {
            var online = [];
            for (var i = 0; i < acc.length; i++) {
                if ((acc[i].personastate || 0) > 0) {
                    online.push(acc[i]);
                }
            }
            online.sort(function (a, b) {
                var aGame = a.gameextrainfo ? 0 : 1;
                var bGame = b.gameextrainfo ? 0 : 1;
                if (aGame !== bGame) {
                    return aGame - bGame;
                }
                return String(a.personaname || "").localeCompare(String(b.personaname || ""));
            });
            friendsOnline = online;
            friendsOnlineCount = online.length;
            friendsState = "ok";
            return;
        }
        var chunk = ids.slice(index, index + 100);
        var xhr = new XMLHttpRequest();
        xhr.timeout = 15000;
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || seq !== root.friendsSeq) {
                return;
            }
            if (xhr.status !== 200) {
                root.friendsState = "error";
                root.friendsOnline = [];
                root.friendsOnlineCount = 0;
                return;
            }
            try {
                var parsed = JSON.parse(xhr.responseText);
                var players = parsed.response && parsed.response.players ? parsed.response.players : [];
                for (var i = 0; i < players.length; i++) {
                    acc.push(players[i]);
                }
            } catch (e) {
                root.friendsState = "error";
                return;
            }
            root.fetchSummaries(ids, index + 100, acc, seq);
        };
        xhr.open("GET", "https://api.steampowered.com/ISteamUser/GetPlayerSummaries/v2/?key="
            + encodeURIComponent(cfgApiKey) + "&steamids=" + chunk.join(","));
        xhr.send();
    }

    Plasma5Support.DataSource {
        id: probeSource
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            disconnectSource(sourceName);
            root.handleProbeOutput(data["stdout"] || "");
        }
    }

    Plasma5Support.DataSource {
        id: launchSource
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            var fallbackUrl = root.launchFallbacks[sourceName];
            delete root.launchFallbacks[sourceName];
            disconnectSource(sourceName);
            var exitCode = data["exit code"];
            if (exitCode !== undefined && exitCode !== 0 && fallbackUrl) {
                Qt.openUrlExternally(fallbackUrl);
            }
        }
    }

    Timer {
        interval: Math.max(1, root.cfgRefreshMinutes) * 60000
        running: true
        repeat: true
        onTriggered: root.refreshProbe()
    }

    Component.onCompleted: refreshProbe()
}
