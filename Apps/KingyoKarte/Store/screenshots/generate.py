#!/usr/bin/env python3
"""金魚カルテの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-demo` を起動して撮った画面（起動5秒後）：
  today `-tab 0` / symptom `-tab 0 -symptom` / cares `-tab 1` / fish `-tab 2` / calc `-tab 3`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
「無料」など価格の言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "KingyoKarte/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

SHOTS = [
    ("01_calc", "calc", "塩水浴・薬浴", "塩と薬の量を", "すぐ計算", "水の量を入れるだけ。2日に分ける入れ方も", "#E3F1F6"),
    ("02_symptom", "symptom", "白い点・ヒレをたたむ", "ようすから", "病気と治療の目安", "白点病・尾ぐされ・転覆病など7つの病気", "#FBE7DD"),
    ("03_today", "today", "治療中のチェック", "水温・様子・水換えを", "毎日記録", "3日ごとの水換えで足す塩の量もわかる", "#E6F0F5"),
    ("04_cares", "cares", "これまでの治療", "くり返す病気も", "ふりかえれる", "病気ごとに回数・治った回数・日数", "#F4ECE3"),
    ("05_fish", "fish", "水槽ごとに", "金魚と水換えを", "まとめて管理", "記録は iPhone の中だけ・会員登録なし", "#E7F2EA"),
]


def html(shot, kicker, l1, l2, sub, bg):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;color:#22323A;text-align:center;position:relative}}
.dot{{position:absolute;border-radius:50% 50% 50% 50%/58% 58% 42% 42%;background:rgba(255,255,255,.55)}}
.tag{{margin-top:128px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#E0602A}}
.tag img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:94px;line-height:1.28;font-weight:800}}
h1 em{{font-style:normal;color:#E0602A}}
p{{margin-top:28px;font-size:38px;font-weight:600;color:#5E6F78}}
.dev{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#22323A;box-shadow:0 40px 90px rgba(34,50,58,.22)}}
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
