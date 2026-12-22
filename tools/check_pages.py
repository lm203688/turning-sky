#!/usr/bin/env python3
"""Validate the static GitHub Pages bundle for The Turning Sky."""
import os
import sys
from html.parser import HTMLParser
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGES = ["index.html", "privacy.html", "support.html"]
SHOT_COUNT = 20


class Collector(HTMLParser):
    def __init__(self):
        super().__init__()
        self.refs = []
        self.ids = set()

    def handle_starttag(self, tag, attrs):
        d = dict(attrs)
        if "id" in d:
            self.ids.add(d["id"])
        for key in ("href", "src"):
            if key in d:
                self.refs.append((tag, key, d[key]))


def main():
    errors = []
    all_ids = {}
    parsed = {}
    for page in PAGES:
        path = os.path.join(ROOT, page)
        if not os.path.isfile(path):
            errors.append(f"missing page: {page}")
            continue
        html = open(path, encoding="utf-8").read()
        c = Collector()
        c.feed(html)
        parsed[page] = c
        all_ids[page] = c.ids
        if "<script" in html:
            errors.append(f"{page}: unexpected script tag")
        for tag, key, val in c.refs:
            if val.startswith(("http://", "https://")):
                errors.append(f"{page}: external URL {val}")
                continue
            if val.startswith("mailto:"):
                continue
            if val.startswith("#"):
                continue
            target = val.split("#", 1)[0]
            if not os.path.isfile(os.path.join(ROOT, target)):
                errors.append(f"{page}: broken {key}={val}")
    for page, c in parsed.items():
        for tag, key, val in c.refs:
            if key != "href":
                continue
            if val.startswith("#") and len(val) > 1:
                if val[1:] not in all_ids[page]:
                    errors.append(f"{page}: missing anchor {val}")
            elif val.endswith(".html") or ".html#" in val:
                base, _, anchor = val.partition("#")
                if base not in all_ids:
                    errors.append(f"{page}: missing target page {base}")
                elif anchor and anchor not in all_ids[base]:
                    errors.append(f"{page}: missing anchor {val}")
    for prefix, dims in (("iphone", (1320, 2868)), ("ipad", (2064, 2752))):
        found = 0
        for i in range(1, 9):
            rel = f"store/{prefix}-{i:02d}.png"
            p = os.path.join(ROOT, rel)
            if not os.path.isfile(p):
                errors.append(f"missing {rel}")
                continue
            with Image.open(p) as im:
                if im.size != dims:
                    errors.append(f"{rel}: {im.size} != {dims}")
            found += 1
        if found != 8:
            errors.append(f"{prefix}: expected 8 store frames, found {found}")
    for folder, dims in (("shots", (720, 1280)), ("shots_tall", (1320, 2868)), ("shots_wide", (2064, 2752))):
        dpath = os.path.join(ROOT, folder)
        files = [f for f in os.listdir(dpath) if f.endswith(".png")] if os.path.isdir(dpath) else []
        if len(files) != SHOT_COUNT:
            errors.append(f"{folder}: expected {SHOT_COUNT} captures, found {len(files)}")
        else:
            for f in files:
                with Image.open(os.path.join(dpath, f)) as im:
                    if im.size != dims:
                        errors.append(f"{folder}/{f}: {im.size} != {dims}")
    icon = os.path.join(ROOT, "assets", "icon.png")
    with Image.open(icon) as im:
        if im.size != (1024, 1024) or im.mode != "RGB":
            errors.append(f"icon.png: {im.size} mode {im.mode}")
    idx = open(os.path.join(ROOT, "index.html"), encoding="utf-8").read()
    for needle in (
        "The Turning Sky", "A Clockwork Ring Puzzle", "support.html", "privacy.html",
        "Data Not Collected", "No ads", "Daily Evening Ephemeris", "Weekly Grand Alignment",
        "Celestial Atlas", "Sky Ledger", "one-way ratchet", "streak", "THE SKY TURNS",
        "High Contrast", "Larger Text",
    ):
        if needle not in idx:
            errors.append(f"index.html: missing text {needle!r}")
    support = open(os.path.join(ROOT, "support.html"), encoding="utf-8").read()
    for needle in ("Daily Evening Ephemeris", "Weekly Grand Alignment", "one-way ratchet", "RESET ALL PROGRESS", "lm203688@gmail.com"):
        if needle not in support:
            errors.append(f"support.html: missing text {needle!r}")
    privacy = open(os.path.join(ROOT, "privacy.html"), encoding="utf-8").read()
    for needle in ("Data Not Collected", "22 December 2026", "COPY SUMMARY", "lm203688@gmail.com"):
        if needle not in privacy:
            errors.append(f"privacy.html: missing text {needle!r}")
    if errors:
        for e in errors:
            print("PAGE ERROR:", e)
        print(f"PAGES FAIL: {len(errors)} errors")
        sys.exit(1)
    print("PAGES OK: 3 pages, 16 store frames, 60 captures, local refs and anchors valid")


if __name__ == "__main__":
    main()
