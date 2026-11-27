#!/usr/bin/env python3
"""カーログの App Store 用スクショ。src/ の素の画面（iPhone 6.9インチ 1320x2868）に見出しと枠を付けて、
out/（6.9インチ 1320x2868）と out-6.5/（1242x2688）に書き出す。
  python3 Store/screenshots/generate.py
2026-11-27 までは素の画面をそのまま出していて、ページを見た人の15%しか入れていなかった（好調なアプリは35%前後）。"""
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
TARGETS = [("out", 1320, 2868), ("out-6.5", 1242, 2688)]
TEAL, SOFT = "#11726C", "#E6F4F2"

SLIDES = [
    # (書き出し名, 素の画面, 背景, 見出し, 帯の文)
    ("01_home", "home", TEAL, "燃費も維持費も<br>自動で計算", "給油を入れるだけのクルマ手帳"),
    ("02_entry", "entry", SOFT, "記録は<br>3つ入れるだけ", "走行距離・給油量・金額でOK"),
    ("03_fuel", "fuel", TEAL, "給油のたびに<br>燃費がわかる", "満タン法で1回ごとに km/L"),
    ("04_cost", "cost", SOFT, "1年でいくら？<br>ひと目でわかる", "駐車場・保険・税金まで1km あたりに"),
    ("05_maintenance", "maintenance", TEAL, "オイル交換・車検を<br>うっかり忘れない", "距離と月数の早いほうでお知らせ"),
]


def html(w, h, shot, bg, title, pill):
    k = w / 1320
    dark = bg == TEAL
    fg, pill_bg, pill_fg = ("#FFFFFF", "#FFFFFF", TEAL) if dark else ("#12302E", TEAL, "#FFFFFF")
    return f"""<!doctype html><html lang="ja"><head><meta charset="utf-8"><style>
*{{margin:0;padding:0;box-sizing:border-box}}
html,body{{width:{w}px;height:{h}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;color:{fg};position:relative;text-align:center}}
h1{{margin-top:{140*k}px;font-size:{116*k}px;font-weight:800;line-height:1.26}}
p{{display:inline-block;margin-top:{46*k}px;font-size:{48*k}px;font-weight:700;color:{pill_fg};background:{pill_bg};border-radius:999px;padding:{20*k}px {52*k}px}}
.phone{{position:absolute;top:{720*k}px;left:50%;transform:translateX(-50%);width:{1040*k}px;padding:{18*k}px;background:#1A1A1A;border-radius:{136*k}px;box-shadow:0 {40*k}px {80*k}px rgba(0,0,0,.25)}}
.phone img{{display:block;width:100%;border-radius:{120*k}px}}
</style></head><body><h1>{title}</h1><p>{pill}</p><div class="phone"><img src="{shot}"></div></body></html>"""


for folder, w, h in TARGETS:
    (ROOT / folder).mkdir(exist_ok=True)
    for name, src, bg, title, pill in SLIDES:
        with tempfile.TemporaryDirectory() as tmp:
            t = pathlib.Path(tmp)
            (t / "p.html").write_text(html(w, h, (ROOT / "src" / f"{src}.png").as_uri(), bg, title, pill), encoding="utf-8")
            subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--allow-file-access-from-files",
                            f"--window-size={w},{h}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
            # 透過なしにする（App Store Connect は透過を受けつけない）。
            subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
            subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(ROOT / folder / f"{name}.png")], check=True, capture_output=True)
        print(folder, name)
