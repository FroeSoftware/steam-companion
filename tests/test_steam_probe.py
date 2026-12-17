import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CODE_DIR = ROOT / "contents" / "code"
FIXTURES = Path(__file__).resolve().parent / "fixtures"
sys.path.insert(0, str(CODE_DIR))

import steam_probe  # noqa: E402


class FixtureTestCase(unittest.TestCase):
    def setUp(self):
        self._orig_running = steam_probe.is_steam_running
        steam_probe.is_steam_running = lambda: False

    def tearDown(self):
        steam_probe.is_steam_running = self._orig_running

    def make_home(self, fixture_name):
        tmp = tempfile.mkdtemp(prefix="steam-probe-test-")
        self.addCleanup(shutil.rmtree, tmp, True)
        dest = Path(tmp) / fixture_name
        shutil.copytree(FIXTURES / fixture_name, dest)
        home = dest / "home"
        for path in dest.rglob("*"):
            if path.is_file() and path.suffix in (".vdf", ".acf"):
                text = path.read_text(encoding="utf-8")
                if "__FIXTURE_HOME__" in text:
                    path.write_text(text.replace("__FIXTURE_HOME__", str(home)), encoding="utf-8")
        return home

    def assert_contract_shape(self, result):
        self.assertEqual(
            set(result.keys()),
            {"found", "steamPath", "installType", "steamRunning", "account", "libraries", "games", "downloads", "totals"},
        )
        self.assertIsInstance(result["found"], bool)
        self.assertIsInstance(result["steamRunning"], bool)
        self.assertEqual(set(result["totals"].keys()), {"gameCount", "totalBytes", "libraryCount"})
        for library in result["libraries"]:
            self.assertEqual(set(library.keys()), {"path", "gameCount", "totalBytes"})
        for game in result["games"]:
            self.assertEqual(
                set(game.keys()),
                {"appid", "name", "sizeOnDisk", "libraryPath", "lastPlayed", "playtimeMinutes"},
            )
            self.assertIsInstance(game["appid"], int)
            self.assertIsInstance(game["sizeOnDisk"], int)
        for download in result["downloads"]:
            self.assertEqual(
                set(download.keys()),
                {"appid", "name", "bytesDownloaded", "bytesToDownload", "paused"},
            )
            self.assertIsInstance(download["paused"], bool)
        if result["account"] is not None:
            self.assertEqual(set(result["account"].keys()), {"steamId64", "accountName"})


class VdfParserTests(unittest.TestCase):
    def test_quoted_nested_and_case_insensitive(self):
        parsed = steam_probe.parse_vdf('"AppState" { "appid" "570" "name" "Dota 2" }')
        self.assertEqual(parsed["appstate"]["APPID"], "570")
        self.assertEqual(parsed["AppState"]["Name"], "Dota 2")

    def test_escapes(self):
        parsed = steam_probe.parse_vdf(r'"root" { "path" "C:\\Games\\Steam" "quote" "a \"b\"" }')
        self.assertEqual(parsed["root"]["path"], r"C:\Games\Steam")
        self.assertEqual(parsed["root"]["quote"], 'a "b"')

    def test_comments_and_unquoted_tokens(self):
        parsed = steam_probe.parse_vdf('// hi\n"root" { path /tmp/steam // trailing\n "n" "1" }')
        self.assertEqual(parsed["root"]["path"], "/tmp/steam")
        self.assertEqual(parsed["root"]["n"], "1")

    def test_malformed_returns_partial_without_raising(self):
        parsed = steam_probe.parse_vdf('"AppState" { "appid" "4999" "na')
        self.assertEqual(parsed["AppState"]["appid"], "4999")
        self.assertNotIn("name", parsed["AppState"])
        self.assertEqual(dict(steam_probe.parse_vdf("")), {})
        self.assertEqual(dict(steam_probe.parse_vdf("{{{")), {})


class MultiLibraryTests(FixtureTestCase):
    def test_multi_library_probe(self):
        home = self.make_home("multi-library")
        result = steam_probe.probe(home=str(home))
        self.assert_contract_shape(result)
        steam_root = str(home / ".local" / "share" / "Steam")
        second = str(home / "Games" / "SteamLibrary")

        self.assertTrue(result["found"])
        self.assertEqual(result["steamPath"], steam_root)
        self.assertFalse(result["steamRunning"])

        self.assertEqual(result["account"], {"steamId64": "76561198000000002", "accountName": "bob"})

        self.assertEqual(result["totals"], {"gameCount": 3, "totalBytes": 10000000000, "libraryCount": 2})
        libraries = {lib["path"]: lib for lib in result["libraries"]}
        self.assertEqual(set(libraries), {steam_root, second})
        self.assertEqual(libraries[steam_root]["gameCount"], 2)
        self.assertEqual(libraries[steam_root]["totalBytes"], 8000000000)
        self.assertEqual(libraries[second]["gameCount"], 1)
        self.assertEqual(libraries[second]["totalBytes"], 2000000000)

        games = {g["appid"]: g for g in result["games"]}
        self.assertEqual([g["name"] for g in result["games"]], ["Alpha Game", "Beta Game", "Gamma Game"])
        self.assertEqual(games[1001]["libraryPath"], steam_root)
        self.assertEqual(games[1003]["libraryPath"], second)
        # Play data merges across accounts keeping max of each field.
        self.assertEqual(games[1001]["lastPlayed"], 1700009000)
        self.assertEqual(games[1001]["playtimeMinutes"], 120)
        self.assertEqual(games[1003]["lastPlayed"], 1700005000)
        self.assertEqual(games[1003]["playtimeMinutes"], 45)
        self.assertEqual(games[1002]["lastPlayed"], 0)
        self.assertEqual(games[1002]["playtimeMinutes"], 0)

        self.assertEqual(
            result["downloads"],
            [{"appid": 1002, "name": "Beta Game", "bytesDownloaded": 1200000000, "bytesToDownload": 1800000000, "paused": False}],
        )



class IdleTests(FixtureTestCase):
    def test_idle_probe(self):
        home = self.make_home("idle")
        result = steam_probe.probe(home=str(home))
        self.assert_contract_shape(result)
        self.assertTrue(result["found"])
        self.assertEqual(result["totals"], {"gameCount": 2, "totalBytes": 3000, "libraryCount": 1})
        self.assertEqual(result["downloads"], [])
        for game in result["games"]:
            self.assertEqual(game["lastPlayed"], 0)
            self.assertEqual(game["playtimeMinutes"], 0)
        # No MostRecent=1 entry: first account wins.
        self.assertEqual(result["account"], {"steamId64": "76561198000000003", "accountName": "carol"})


class FlatpakTests(FixtureTestCase):
    def test_flatpak_probe(self):
        home = self.make_home("flatpak")
        result = steam_probe.probe(home=str(home))
        self.assert_contract_shape(result)
        expected = str(home / ".var" / "app" / "com.valvesoftware.Steam" / ".local" / "share" / "Steam")
        self.assertTrue(result["found"])
        self.assertEqual(result["steamPath"], expected)
        self.assertEqual(result["totals"], {"gameCount": 1, "totalBytes": 12345, "libraryCount": 1})
        self.assertEqual(result["games"][0]["name"], "Flatpak Game")
        self.assertEqual(result["account"]["accountName"], "dave")


class MissingTests(FixtureTestCase):
    def test_missing_probe(self):
        home = self.make_home("missing")
        result = steam_probe.probe(home=str(home))
        self.assert_contract_shape(result)
        self.assertFalse(result["found"])
        self.assertIsNone(result["steamPath"])
        self.assertIsNone(result["account"])
        self.assertEqual(result["libraries"], [])
        self.assertEqual(result["games"], [])
        self.assertEqual(result["downloads"], [])
        self.assertEqual(result["totals"], {"gameCount": 0, "totalBytes": 0, "libraryCount": 0})


class MalformedTests(FixtureTestCase):
    def test_malformed_probe(self):
        home = self.make_home("malformed")
        result = steam_probe.probe(home=str(home))
        self.assert_contract_shape(result)
        self.assertTrue(result["found"])
        self.assertEqual({g["appid"] for g in result["games"]}, {4001, 4002})
        self.assertEqual(result["totals"], {"gameCount": 2, "totalBytes": 10000, "libraryCount": 2})
        # The second library came through an unquoted `path` token.
        second = str(home / "Games" / "SteamLibrary")
        self.assertIn(second, {lib["path"] for lib in result["libraries"]})
        self.assertEqual(result["account"]["accountName"], "erin")


class RootDetectionTests(FixtureTestCase):
    def _make_root(self, home, relative):
        root = home / relative
        (root / "steamapps").mkdir(parents=True)
        return root

    def test_override_wins_and_invalid_override_rejected(self):
        home = Path(tempfile.mkdtemp(prefix="steam-probe-root-"))
        self.addCleanup(shutil.rmtree, home, True)
        default_root = self._make_root(home, ".local/share/Steam")
        custom = self._make_root(home, "custom-steam")
        self.assertEqual(steam_probe.find_steam_root(str(home), str(custom)), str(custom))
        self.assertEqual(steam_probe.find_steam_root(str(home)), str(default_root))
        empty = home / "empty"
        empty.mkdir()
        self.assertIsNone(steam_probe.find_steam_root(str(home), str(empty)))

    def test_legacy_and_snap_candidates(self):
        for relative in (".steam/steam", "snap/steam/common/.local/share/Steam"):
            home = Path(tempfile.mkdtemp(prefix="steam-probe-root-"))
            self.addCleanup(shutil.rmtree, home, True)
            root = self._make_root(home, relative)
            self.assertEqual(steam_probe.find_steam_root(str(home)), str(root))

    def test_dir_without_steamapps_or_config_does_not_count(self):
        home = Path(tempfile.mkdtemp(prefix="steam-probe-root-"))
        self.addCleanup(shutil.rmtree, home, True)
        (home / ".local" / "share" / "Steam").mkdir(parents=True)
        self.assertIsNone(steam_probe.find_steam_root(str(home)))


class SteamRunningTests(unittest.TestCase):
    def test_comm_exact_match(self):
        proc = Path(tempfile.mkdtemp(prefix="steam-probe-proc-"))
        self.addCleanup(shutil.rmtree, proc, True)
        (proc / "101").mkdir()
        (proc / "101" / "comm").write_text("steamwebhelper\n", encoding="utf-8")
        self.assertFalse(steam_probe.is_steam_running(str(proc)))
        (proc / "202").mkdir()
        (proc / "202" / "comm").write_text("steam\n", encoding="utf-8")
        self.assertTrue(steam_probe.is_steam_running(str(proc)))
        self.assertFalse(steam_probe.is_steam_running(str(proc / "nonexistent")))


class CliTests(FixtureTestCase):
    def run_cli(self, home, extra=()):
        return subprocess.run(
            [sys.executable, str(CODE_DIR / "steam_probe.py"), "--home", str(home), *extra],
            capture_output=True,
            text=True,
            timeout=30,
        )

    def test_cli_multi_library_single_json_exit_zero(self):
        home = self.make_home("multi-library")
        proc = self.run_cli(home)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(len(proc.stdout.strip().splitlines()), 1)
        result = json.loads(proc.stdout)
        self.assert_contract_shape(result)
        self.assertTrue(result["found"])
        self.assertEqual(result["totals"]["gameCount"], 3)

    def test_cli_missing_exit_zero(self):
        home = self.make_home("missing")
        proc = self.run_cli(home)
        self.assertEqual(proc.returncode, 0, proc.stderr)
        result = json.loads(proc.stdout)
        self.assertFalse(result["found"])
        self.assertIn("steamRunning", result)

    def test_cli_steam_path_override(self):
        home = self.make_home("multi-library")
        steam_root = home / ".local" / "share" / "Steam"
        proc = subprocess.run(
            [sys.executable, str(CODE_DIR / "steam_probe.py"), "--home", str(home), "--steam-path", str(steam_root)],
            capture_output=True,
            text=True,
            timeout=30,
        )
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertEqual(json.loads(proc.stdout)["steamPath"], str(steam_root))


class PausedAndInstallTypeTests(FixtureTestCase):
    def test_paused_download_flag(self):
        home = self.make_home("paused")
        result = steam_probe.probe(home=str(home))
        self.assert_contract_shape(result)
        self.assertEqual(result["installType"], "native")
        by_appid = {d["appid"]: d for d in result["downloads"]}
        self.assertEqual(set(by_appid), {6001, 6002})
        self.assertTrue(by_appid[6001]["paused"])  # StateFlags 1538 has bit 512
        self.assertFalse(by_appid[6002]["paused"])  # StateFlags 1026 does not

    def test_install_types(self):
        home = self.make_home("flatpak")
        self.assertEqual(steam_probe.probe(home=str(home))["installType"], "flatpak")
        home = self.make_home("missing")
        result = steam_probe.probe(home=str(home))
        self.assertFalse(result["found"])
        self.assertIsNone(result["installType"])

    def test_steam_id64_stays_exact_string(self):
        home = self.make_home("multi-library")
        result = steam_probe.probe(home=str(home))
        steam_id = result["account"]["steamId64"]
        self.assertIsInstance(steam_id, str)
        # Exceeds the JS safe-integer range; must round-trip digit-exact.
        self.assertGreater(int(steam_id), 2**53)
        self.assertEqual(str(int(steam_id)), steam_id)


if __name__ == "__main__":
    unittest.main()
