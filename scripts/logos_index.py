"""Builds logos/index.json for BeOUT+ Player: normalized channel name -> official logo URL, from the open iptv-org database
(https://github.com/iptv-org/database, data/channels.csv and data/logos.csv). The same normalization is in the player (core/LogoNames.kt)."""
import csv, json, re, sys, unicodedata
from pathlib import Path

QUALITY = r"(?:uhd|fhd|hd|sd|4k|8k|hevc|h265|h264|1080p?|720p?|2160p?|50fps|60fps|backup|raw|vip|plus\+?|\+)"
PREFIX = r"^(?:[a-z]{2,3}\s*[:|\-]\s*|\|[^|]*\|\s*|\[[^\]]*\]\s*|#+\s*)+"

def norm(name: str) -> str:
    s = (name or "").replace("\u26bd", "o")   # «beIN Sp⚽rts»: the ball stands for an o
    s = unicodedata.normalize("NFKD", s).lower()
    s = "".join(c for c in s if not unicodedata.combining(c))
    s = re.sub(PREFIX, "", s.strip())
    s = re.sub(r"\([^)]*\)|\[[^\]]*\]", " ", s)
    s = re.sub(r"[^\w؀-ۿ]+", " ", s)
    words = [w for w in s.split() if not re.fullmatch(QUALITY, w)]
    return "".join(words)

PREF = {"SA", "AE", "QA", "KW", "BH", "OM", "EG", "JO", "LB", "PS", "IL", "IQ", "SY", "MA", "DZ", "TN", "LY", "SD", "YE", "TR", "GB", "US", "FR", "DE", "ES", "IT"}

def main(db: Path, out: Path):
    logos = {}
    with open(db / "logos.csv", newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            if r.get("feed"): continue
            try: w = int(r.get("width") or 0)
            except ValueError: w = 0
            score = (r.get("in_use") == "TRUE", (r.get("format") or "").upper() in ("PNG", "SVG"), w)
            cur = logos.get(r["channel"])
            if cur is None or score > cur[0]: logos[r["channel"]] = (score, r["url"])
    idx = {}
    with open(db / "channels.csv", newline="", encoding="utf-8") as f:
        for r in csv.DictReader(f):
            if r.get("closed") or r["id"] not in logos: continue
            url = logos[r["id"]][1]
            pref = r.get("country") in PREF
            for n in [r["name"]] + [a for a in (r.get("alt_names") or "").split(";") if a]:
                k = norm(n)
                if len(k) < 3: continue
                if k not in idx or (pref and not idx[k][1]): idx[k] = (url, pref)
    data = {k: v[0] for k, v in sorted(idx.items())}
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({"v": 1, "source": "iptv-org/database", "logos": data}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(len(data), "names,", out.stat().st_size // 1024, "KB")

if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
