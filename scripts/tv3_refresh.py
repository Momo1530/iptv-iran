#!/usr/bin/env python3
"""Holt eine frische IRIB3-(Shabake 3)-URL von aparatchii.com (Glwiz-CDN) und
schreibt sie in die Playlist + eine .url-Datei.

Warum: Glwiz-URLs enthalten ein Session-Token, das nach einiger Zeit abläuft.
Dieses Skript holt bei jedem Lauf ein neues Token von der Webseite.
"""
import re
import subprocess
import sys

UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
      "(KHTML, like Gecko) Chrome/124.0 Safari/537.36")
PAGES = [
    "https://www.aparatchii.com/irib-live-tv/irib3-live",
    "https://www.aparatchii.com/iran-live-tv/farsi-irib-tv/irib3-live",
]
PAT = re.compile(r"https://glwizhstb\d+\.glwiz\.com/IRIBChannel3HD_HD\.m3u8[^`\"'\s]*")


def fetch(url):
    r = subprocess.run(["curl", "-sSL", "-m", "30", "-A", UA,
                        "-e", "https://www.aparatchii.com/", url],
                       capture_output=True, text=True, errors="ignore")
    return r.stdout


def get_url():
    for p in PAGES:
        html = fetch(p)
        m = PAT.findall(html)
        if m:
            # längste Variante = mit session-Token
            return max(m, key=len)
    return None


def valid(url):
    r = subprocess.run(["curl", "-sSL", "-m", "20", "-A", UA, "-e",
                        "https://www.aparatchii.com/", "-o", "/dev/null",
                        "-w", "%{http_code}", url], capture_output=True, text=True)
    return r.stdout.strip() == "200"


def main():
    u = get_url()
    if not u:
        print("FAIL: keine URL auf der Seite gefunden")
        sys.exit(1)
    if not valid(u):
        print("FAIL: URL antwortet nicht mit 200")
        sys.exit(1)
    print(u)


if __name__ == "__main__":
    main()
