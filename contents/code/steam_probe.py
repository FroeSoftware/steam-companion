#!/usr/bin/env python3
"""Probe a local Steam installation and print one JSON object."""

import argparse
import glob
import json
import os
import sys


class CaseInsensitiveDict(dict):
    """Dict whose string-key lookups ignore case."""

    def __setitem__(self, key, value):
        if isinstance(key, str):
            for existing in list(self.keys()):
                if (
                    isinstance(existing, str)
                    and existing.lower() == key.lower()
                    and existing != key
                ):
                    dict.__delitem__(self, existing)
                    break
        super().__setitem__(key, value)

    def __getitem__(self, key):
        try:
            return super().__getitem__(key)
        except KeyError:
            if isinstance(key, str):
                for existing in self.keys():
                    if isinstance(existing, str) and existing.lower() == key.lower():
                        return super().__getitem__(existing)
            raise

    def __contains__(self, key):
        if super().__contains__(key):
            return True
        if isinstance(key, str):
            return any(
                isinstance(existing, str) and existing.lower() == key.lower()
                for existing in self.keys()
            )
        return False

    def get(self, key, default=None):
        try:
            return self.__getitem__(key)
        except KeyError:
            return default


def _tokenize(text):
    tokens = []
    index = 0
    length = len(text)
    while index < length:
        char = text[index]
        if char.isspace():
            index += 1
            continue
        if char == "/" and index + 1 < length and text[index + 1] == "/":
            while index < length and text[index] not in "\r\n":
                index += 1
            continue
        if char in "{}":
            tokens.append((char, char))
            index += 1
            continue
        if char == '"':
            index += 1
            buffer = []
            while index < length:
                current = text[index]
                if current == "\\" and index + 1 < length:
                    nxt = text[index + 1]
                    buffer.append({"n": "\n", "t": "\t", "r": "\r"}.get(nxt, nxt))
                    index += 2
                    continue
                if current == '"':
                    index += 1
                    break
                buffer.append(current)
                index += 1
            tokens.append(("str", "".join(buffer)))
            continue
        start = index
        while index < length and not text[index].isspace() and text[index] not in "{}":
            index += 1
        tokens.append(("str", text[start:index]))
    return tokens


def _assign(result, key, value):
    if key in result:
        existing = result[key]
        if isinstance(existing, dict) and isinstance(value, dict):
            existing.update(value)
            return
    result[key] = value


def _parse_block(tokens, pos):
    result = CaseInsensitiveDict()
    while pos < len(tokens):
        kind, value = tokens[pos]
        if kind == "}":
            return result, pos + 1
        if kind == "{":
            pos += 1
            continue
        key = value
        pos += 1
        if pos >= len(tokens):
            break
        next_kind, next_value = tokens[pos]
        if next_kind == "{":
            child, pos = _parse_block(tokens, pos + 1)
            _assign(result, key, child)
        elif next_kind == "}":
            _assign(result, key, "")
        else:
            _assign(result, key, next_value)
            pos += 1
    return result, pos


def parse_vdf(text):
    """Parse Valve KeyValues text into a dict; malformed input yields partial data."""
    if not text:
        return CaseInsensitiveDict()
    try:
        result, _ = _parse_block(_tokenize(text), 0)
        return result
    except Exception:
        return CaseInsensitiveDict()


def _get_ci(mapping, key, default=None):
    if not isinstance(mapping, dict):
        return default
    try:
        return mapping[key]
    except (KeyError, TypeError):
        pass
    if isinstance(key, str):
        for existing, value in mapping.items():
            if isinstance(existing, str) and existing.lower() == key.lower():
                return value
    return default


def _child(mapping, key):
    value = _get_ci(mapping, key)
    return value if isinstance(value, dict) else {}


def _as_int(value, default=0):
    try:
        return int(str(value).strip())
    except (TypeError, ValueError, AttributeError):
        try:
            return int(float(str(value).strip()))
        except (TypeError, ValueError, AttributeError):
            return default


def _read_text(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as handle:
            return handle.read()
    except OSError:
        return None


def _is_steam_root(path):
    return os.path.isdir(path) and (
        os.path.isdir(os.path.join(path, "steamapps"))
        or os.path.isdir(os.path.join(path, "config"))
    )


def find_steam_root(home=None, override=None):
    """Return the Steam root directory, or None if no candidate qualifies."""
    if override:
        candidate = os.path.normpath(os.path.expanduser(override))
        return candidate if _is_steam_root(candidate) else None
    base = os.path.expanduser(home) if home else os.path.expanduser("~")
    candidates = [
        os.path.join(base, ".local", "share", "Steam"),
        os.path.join(base, ".steam", "steam"),
        os.path.join(
            base, ".var", "app", "com.valvesoftware.Steam", ".local", "share", "Steam"
        ),
        os.path.join(base, "snap", "steam", "common", ".local", "share", "Steam"),
    ]
    for candidate in candidates:
        normalized = os.path.normpath(candidate)
        if _is_steam_root(normalized):
            return normalized
    return None


def is_steam_running(proc_root="/proc"):
    """Return True iff some process comm is exactly 'steam'."""
    try:
        entries = os.listdir(proc_root)
    except OSError:
        return False
    for entry in entries:
        try:
            with open(os.path.join(proc_root, entry, "comm"), encoding="utf-8", errors="replace") as handle:
                if handle.read().strip() == "steam":
                    return True
        except OSError:
            continue
    return False


def _find_libraries(steam_root):
    libraries = []
    seen = set()

    def add(path):
        if not isinstance(path, str) or not path.strip():
            return
        cleaned = os.path.normpath(path.strip())
        if not os.path.isdir(cleaned):
            return
        real = os.path.realpath(cleaned)
        if real in seen:
            return
        seen.add(real)
        libraries.append(cleaned)

    if os.path.isdir(os.path.join(steam_root, "steamapps")):
        add(steam_root)
    library_file = os.path.join(steam_root, "steamapps", "libraryfolders.vdf")
    if not os.path.isfile(library_file):
        fallback = os.path.join(steam_root, "config", "libraryfolders.vdf")
        library_file = fallback if os.path.isfile(fallback) else None
    if library_file:
        parsed = parse_vdf(_read_text(library_file) or "")
        container = _get_ci(parsed, "libraryfolders")
        if not isinstance(container, dict):
            container = parsed
        for value in container.values():
            if isinstance(value, dict):
                add(_get_ci(value, "path"))
            elif isinstance(value, str):
                add(value)
    return libraries


def _parse_manifest(path):
    text = _read_text(path)
    if text is None:
        return None
    parsed = parse_vdf(text)
    state = _get_ci(parsed, "AppState")
    if not isinstance(state, dict):
        state = parsed
    appid_raw = _get_ci(state, "appid")
    name_raw = _get_ci(state, "name")
    if appid_raw is None or name_raw is None:
        return None
    appid = _as_int(appid_raw, 0)
    name = str(name_raw).strip()
    if appid <= 0 or not name:
        return None
    state_flags = _as_int(_get_ci(state, "StateFlags"), 0)
    return {
        "appid": appid,
        "name": name,
        "sizeOnDisk": _as_int(_get_ci(state, "SizeOnDisk"), 0),
        "bytesToDownload": _as_int(_get_ci(state, "BytesToDownload"), 0),
        "bytesDownloaded": _as_int(_get_ci(state, "BytesDownloaded"), 0),
        "stateFlags": state_flags,
        "paused": bool(state_flags & 512),
    }


def _parse_games(libraries):
    games_by_appid = {}
    for library in libraries:
        pattern = os.path.join(library, "steamapps", "appmanifest_*.acf")
        for manifest in sorted(glob.glob(pattern)):
            game = _parse_manifest(manifest)
            if game is None or game["appid"] in games_by_appid:
                continue
            game["libraryPath"] = library
            games_by_appid[game["appid"]] = game
    return list(games_by_appid.values())


def _parse_play_data(steam_root):
    play = {}
    pattern = os.path.join(steam_root, "userdata", "*", "config", "localconfig.vdf")
    for path in sorted(glob.glob(pattern)):
        parsed = parse_vdf(_read_text(path) or "")
        store = _child(parsed, "UserLocalConfigStore")
        software = _child(store, "Software")
        valve = _child(software, "Valve")
        steam = _child(valve, "Steam")
        apps = _child(steam, "apps")
        for appid_key, data in apps.items():
            if not isinstance(data, dict):
                continue
            appid = _as_int(appid_key, 0)
            if appid <= 0:
                continue
            last_played = _as_int(_get_ci(data, "LastPlayed"), 0)
            playtime = _as_int(_get_ci(data, "Playtime"), 0)
            previous = play.get(appid, (0, 0))
            play[appid] = (max(previous[0], last_played), max(previous[1], playtime))
    return play


def _parse_account(steam_root):
    path = os.path.join(steam_root, "config", "loginusers.vdf")
    if not os.path.isfile(path):
        return None
    parsed = parse_vdf(_read_text(path) or "")
    users = _get_ci(parsed, "users")
    if not isinstance(users, dict):
        users = parsed
    candidates = []
    for steam_id, data in users.items():
        if not isinstance(data, dict):
            continue
        name_raw = _get_ci(data, "AccountName")
        name = str(name_raw) if name_raw is not None else ""
        most_recent = str(_get_ci(data, "MostRecent", "")).strip()
        candidates.append((str(steam_id), name, most_recent))
    if not candidates:
        return None
    for steam_id, name, most_recent in candidates:
        if most_recent == "1":
            return {"steamId64": steam_id, "accountName": name}
    steam_id, name, _ = candidates[0]
    return {"steamId64": steam_id, "accountName": name}


def detect_install_type(steam_root):
    """Classify a Steam root as 'flatpak', 'snap', or 'native'."""
    parts = os.path.normpath(steam_root).split(os.sep)
    if ".var" in parts and "com.valvesoftware.Steam" in parts:
        return "flatpak"
    if "snap" in parts and "steam" in parts:
        return "snap"
    return "native"


def _empty_result(steam_running):
    return {
        "found": False,
        "steamPath": None,
        "installType": None,
        "steamRunning": bool(steam_running),
        "account": None,
        "libraries": [],
        "games": [],
        "downloads": [],
        "totals": {"gameCount": 0, "totalBytes": 0, "libraryCount": 0},
    }


def probe(home=None, override=None):
    """Gather Steam data under home (or an explicit Steam root override)."""
    steam_running = is_steam_running()
    steam_root = find_steam_root(home, override)
    if steam_root is None:
        return _empty_result(steam_running)
    library_paths = _find_libraries(steam_root)
    games_internal = _parse_games(library_paths)
    play_data = _parse_play_data(steam_root)
    account = _parse_account(steam_root)

    games = []
    downloads = []
    for game in games_internal:
        last_played, playtime = play_data.get(game["appid"], (0, 0))
        games.append(
            {
                "appid": game["appid"],
                "name": game["name"],
                "sizeOnDisk": game["sizeOnDisk"],
                "libraryPath": game["libraryPath"],
                "lastPlayed": last_played,
                "playtimeMinutes": playtime,
            }
        )
        if game["bytesToDownload"] > 0 and game["bytesDownloaded"] < game["bytesToDownload"]:
            downloads.append(
                {
                    "appid": game["appid"],
                    "name": game["name"],
                    "bytesDownloaded": game["bytesDownloaded"],
                    "bytesToDownload": game["bytesToDownload"],
                    "paused": game["paused"],
                }
            )
    games.sort(key=lambda item: (item["name"].lower(), item["appid"]))
    downloads.sort(key=lambda item: (item["name"].lower(), item["appid"]))

    libraries = []
    for library in library_paths:
        library_games = [g for g in games_internal if g["libraryPath"] == library]
        libraries.append(
            {
                "path": library,
                "gameCount": len(library_games),
                "totalBytes": sum(g["sizeOnDisk"] for g in library_games),
            }
        )

    return {
        "found": True,
        "steamPath": steam_root,
        "installType": detect_install_type(steam_root),
        "steamRunning": bool(steam_running),
        "account": account,
        "libraries": libraries,
        "games": games,
        "downloads": downloads,
        "totals": {
            "gameCount": len(games),
            "totalBytes": sum(g["sizeOnDisk"] for g in games),
            "libraryCount": len(libraries),
        },
    }


def main(argv=None):
    parser = argparse.ArgumentParser(description="Probe a local Steam installation.")
    parser.add_argument("--home", default=os.path.expanduser("~"))
    parser.add_argument("--steam-path", default=None)
    args = parser.parse_args(argv)
    try:
        result = probe(home=args.home, override=args.steam_path)
    except Exception:
        try:
            running = is_steam_running()
        except Exception:
            running = False
        result = _empty_result(running)
    print(json.dumps(result))
    return 0


if __name__ == "__main__":
    sys.exit(main())
