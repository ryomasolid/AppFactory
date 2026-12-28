#!/usr/bin/env python3
"""定期チェックの App Store 用スクショ。src/ の素の画面に見出しをつけて
out/（iPhone 6.9インチ 1320x2868）と out-ipad/（iPad 13インチ 2064x2752）に書き出す。
  python3 Store/screenshots/generate.py

src の撮り方（iPhone 17 と iPad Pro 13・ステータスバーは 9:41）:
  result `-demo -hideAds` / compare `-demo -hideAds -showCompare` / extra `-demoExtra -hideAds`
  expiry `-demo -hideAds -startTab history -showDetail` / list `-demo -hideAds -startTab history`
2026-12-28 までは素の画面と購入画面だけで、検索で561回出ても DL は1件だった。"""
import pathlib
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
TARGETS = [("out", "phone", 1320, 2868), ("out-ipad", "pad", 2064, 2752)]

SLIDES = [
    # (書き出し名, 素の画面, 背景, 見出し, 強調, 小さい文, 大きく見せる札)
    ("01_result", "result", "#4F5FE0", "その定期、", "買うと得？", "運賃と定期代を入れるだけで判定", ("元が取れるのは", "16往復")),
    ("02_compare", "compare", "#EEF0FF", "1・3・6ヶ月", "いちばん安いのは？", "6ヶ月ぶんの合計でくらべます", None),
    ("03_expiry", "expiry", "#FFF3DF", "定期の期限を", "忘れる前にお知らせ", "7日前・前日・当日の朝に通知", None),
    ("04_extra", "extra", "#E6F6EA", "途中下車や寄り道も", "元取りに加算", "週末のおでかけまで入れて判定", ("寄り道で浮く運賃", "+3,000円")),
    ("05_list", "list", "#EEF0FF", "通勤も通学も", "まとめて管理", "記録は端末の中だけ・会員登録なし", None),
]


def html(kind, w, h, shot, bg, l1, l2, sub, badge):
    pad = kind == "pad"
    k = w / (1650 if pad else 1320)
    dark = bg == "#4F5FE0"
    fg, hot, soft = ("#FFFFFF", "#FFE27A", "rgba(255,255,255,.88)") if dark else ("#20264D", "#3E4FD6", "#5B6185")
    frame, radius = (1230, 60) if pad else (1010, 138)
    tag = "" if not badge else f"""<div class="tag"><small>{badge[0]}</small><b>{badge[1]}</b></div>"""
    return f"""<!doctype html><html lang="ja"><head><meta charset="utf-8"><style>
*{{margin:0;padding:0;box-sizing:border-box}}
html,body{{width:{w}px;height:{h}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Sans',sans-serif;color:{fg};position:relative;text-align:center}}
h1{{margin-top:{(110 if pad else 150)*k}px;font-size:{124*k}px;font-weight:800;line-height:1.24;letter-spacing:-.02em}}
h1 span{{color:{hot}}}
p{{margin-top:{30*k}px;font-size:{50*k}px;font-weight:600;color:{soft}}}
.rail{{position:absolute;left:0;right:0;bottom:{(260 if pad else 330)*k}px;height:{26*k}px;background:{hot};opacity:.22}}
.device{{position:absolute;top:{(560 if pad else 690)*k}px;left:50%;transform:translateX(-50%);width:{frame*k}px;padding:{18*k}px;background:#15172A;border-radius:{radius*k}px;box-shadow:0 {36*k}px {80*k}px rgba(20,24,70,.28)}}
.device img{{display:block;width:100%;border-radius:{(radius-18)*k}px}}
.tag{{position:absolute;right:{40*k}px;top:{(1120 if pad else 2170)*k}px;background:#fff;color:#1E9E4A;border-radius:{44*k}px;padding:{26*k}px {46*k}px;box-shadow:0 {20*k}px {50*k}px rgba(10,14,60,.35);transform:rotate(-4deg);text-align:left}}
.tag small{{display:block;font-size:{40*k}px;font-weight:700;color:#5B6185}}
.tag b{{font-size:{116*k}px;line-height:1.1}}
</style></head><body><h1>{l1}<br><span>{l2}</span></h1><p>{sub}</p><div class="rail"></div>
<div class="device"><img src="{shot}"></div>{tag}</body></html>"""


def render(job):
    (folder, kind, w, h), (name, src, *rest) = job
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(html(kind, w, h, (ROOT / "src" / f"{kind}-{src}.png").as_uri(), *rest), encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files", f"--user-data-dir={t / 'c'}",
                        f"--window-size={w},{h}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
        # ASC は透過つき PNG を受けつけないので JPEG を通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(ROOT / folder / f"{name}.png")], check=True, capture_output=True)


for folder, *_ in TARGETS:
    (ROOT / folder).mkdir(exist_ok=True)
with ThreadPoolExecutor(3) as pool:
    list(pool.map(render, [(t, s) for t in TARGETS for s in SLIDES]))
