#!/usr/bin/env python3
"""しずくとむしの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-demo` を起動して撮った画面（起動5秒後）：
  today `-tab 0` / dry `-tab 0 -dry` / water `-tab 1` / food `-tab 2` / body `-tab 3`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
「無料」など価格の言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "ShizukuMushi/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

SHOTS = [
    ("01_dry", "dry", "カメレオンの脱水", "尿酸の色と目で", "水不足に気づく", "オレンジの尿酸・目のくぼみをお知らせ", "#E6F3DC"),
    ("02_today", "today", "霧吹きをワンタップ", "飲むのを見た日も", "しずくで記録", "種類ごとの1日の回数の目安つき", "#E1EEF8"),
    ("03_food", "food", "カルシウム・D3・ビタミン", "ダスティングの", "ローテーション", "次にまぶすものが、ひと目でわかる", "#F6EFDC"),
    ("04_water", "water", "2週間の霧吹き", "足りない日が", "すぐわかる", "目安の回数を点線で", "#E3F0EC"),
    ("05_body", "body", "体重・温度・からだチェック", "毎日の変化を", "まとめて記録", "記録は iPhone の中だけ・会員登録なし", "#EEEAF4"),
]


def html(shot, kicker, l1, l2, sub, bg):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;color:#24302A;text-align:center;position:relative}}
.dot{{position:absolute;border-radius:50% 50% 50% 50%/58% 58% 42% 42%;background:rgba(255,255,255,.55)}}
.tag{{margin-top:128px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#3E8E4E}}
.tag img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:94px;line-height:1.28;font-weight:800}}
h1 em{{font-style:normal;color:#3E8E4E}}
p{{margin-top:28px;font-size:38px;font-weight:600;color:#5F6E64}}
.dev{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#24302A;box-shadow:0 40px 90px rgba(36,48,42,.22)}}
.dev img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="dot" style="left:-60px;top:600px;width:190px;height:240px"></div><div class="dot" style="right:-40px;top:470px;width:150px;height:190px"></div>
<div class="tag"><img src="{ICON.as_uri()}">{kicker}</div>
<h1>{l1}<br><em>{l2}</em></h1>
<p>{sub}</p>
<div class="dev"><img src="{shot}"></div>
</body></html>"""


def render(markup, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(markup, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
        # 透過つき PNG は ASC が受けつけないので JPEG を通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(dest)], check=True, capture_output=True)


(HERE / "out").mkdir(exist_ok=True)
for name, src, kicker, l1, l2, sub, bg in SHOTS:
    render(html((HERE / "src" / f"{src}.png").as_uri(), kicker, l1, l2, sub, bg), HERE / "out" / f"{name}.png")
    print(name)
