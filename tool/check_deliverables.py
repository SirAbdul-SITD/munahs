"""Checks the store and asset deliverables. Run: python3 tool/check_deliverables.py"""
import glob
import os
import re
import wave

from PIL import Image

os.chdir(os.path.join(os.path.dirname(__file__), ".."))
ok_all = True


def check(name, ok, detail=""):
    global ok_all
    ok_all &= bool(ok)
    print(f"{'PASS' if ok else 'FAIL'}  {name}{'  (' + str(detail) + ')' if detail else ''}")


props = dict(l.split("=", 1) for l in open("android/key.properties").read().split())
check("key.properties alias/passwords = whiskword", props["keyAlias"] == props["storePassword"] == props["keyPassword"] == "whiskword")

heads = ["APP NAME (max 30 characters)", "PACKAGE NAME (BUNDLE ID)", "PRIVACY POLICY URL", "SHORT DESCRIPTION (max 80 characters)",
         "FULL DESCRIPTION", "HOW TO PLAY", "FEATURES", "CATEGORY", "CONTENT RATING", "TAGS"]
lines = open("store/store_listing.txt").read().split("\n")
found = [l for l in lines if l in heads]
check("listing headings exact and in order", found == heads)
check("app name", lines[lines.index(heads[0]) + 1] == "Whiskword")
check("package", lines[lines.index(heads[1]) + 1] == "com.whiskword.whiskword")
check("policy url", lines[lines.index(heads[2]) + 1] == "https://designs.name.ng/whiskword/privacy_policy.html")
short = lines[lines.index(heads[3]) + 1]
check("short description <= 80", len(short) <= 80, len(short))
feats = lines[lines.index("FEATURES") + 1: lines.index("CATEGORY") - 1]
check("8-11 features ending offline line", 8 <= len(feats) <= 11 and feats[-1] == "- Offline, no ads, no account needed", len(feats))
howto = lines[lines.index("HOW TO PLAY") + 1: lines.index("FEATURES") - 1]
check("5-6 how-to-play bullets", 5 <= len(howto) <= 6, len(howto))
tags = lines[lines.index("TAGS") + 1].split(",")
check("10 tags", len(tags) == 10, len(tags))

pol = open("store/privacy_policy.html").read()
check("policy title", "<title>Whiskword - Privacy Policy</title>" in pol)
check("policy names app >= 8 times", pol.count("Whiskword") >= 8, pol.count("Whiskword"))
check("policy company + city", "MUNAHS CAKES PATRY &amp; CATERING SERVICES, Abuja, Nigeria." in pol and "Developer: Muhammad Ibrahim." in pol)
check("policy effective date", "Effective date" in pol)

for f in ["01_home", "02_ready", "03_play", "04_game_over"]:
    im = Image.open(f"store/{f}.png")
    check(f"{f}.png 1080x1920", im.size == (1080, 1920), im.size)
im = Image.open("store/feature_graphic_1024x500.png")
check("feature graphic 1024x500", im.size == (1024, 500))
im = Image.open("store/icon_512.png")
check("icon_512 RGBA", im.size == (512, 512) and im.mode == "RGBA")
for f, size in [("assets/icon/icon.png", 1024), ("assets/icon/icon_foreground.png", 1024)]:
    check(f, Image.open(f).size == (size, size))

sfx = glob.glob("assets/sfx/*.wav")
music = glob.glob("assets/music/*.wav")
check(">= 5 sound effects", len(sfx) >= 5, len(sfx))
check("exactly 2 music tracks", len(music) == 2)
for m in music:
    w = wave.open(m)
    secs = w.getnframes() / w.getframerate()
    check(f"{os.path.basename(m)} 15-30 s, 16-bit mono", 15 <= secs <= 30 and w.getsampwidth() == 2 and w.getnchannels() == 1, f"{secs:.1f}s")
check("README exists", os.path.isfile("README.md"))
print("\nALL PASS" if ok_all else "\nSOME FAILED")
