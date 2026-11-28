#!/usr/bin/env python3
"""ひれとあわの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-demo` を起動して撮った画面（起動5秒後）：
  today `-tab 0` / sick `-tab 0 -sick` / water `-tab 1` / meal `-tab 2` / fin `-tab 3`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
「無料」など価格の言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "HireToAwa/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

SHOTS = [
    ("01_sick", "sick", "ベタの尾ぐされ・水温", "ヒレのふちの白さに", "早めに気づく", "水温の低さ・水換えのおくれもお知らせ", "#E4EEF7"),
    ("02_today", "today", "水換えをワンタップ", "容器の大きさから", "次の水換えの日", "1Lなら2日・3Lなら4日ごとが目安", "#E2F1F4"),
    ("03_water", "water", "水温のグラフ", "25〜28℃に", "保てているか", "水をかえた日も、ひと目でわかる", "#E7ECF6"),
    ("04_meal", "meal", "粒の数と絶食日", "あげすぎと便秘を", "ふせぐ", "1日6粒までの目安・週1の絶食日", "#F6E9EC"),
    ("05_fin", "fin", "ひれチェック・フレアリング・泡巣", "ヒレとからだを", "2週間で見返す", "記録は iPhone の中だけ・会員登録なし", "#E6F0EE"),
]


def html(shot, kicker, l1, l2, sub, bg):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;color:#1F2A35;text-align:center;position:relative}}
.dot{{position:absolute;border-radius:50% 50% 50% 50%/58% 58% 42% 42%;background:rgba(255,255,255,.55)}}
.tag{{margin-top:128px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#C23B5A}}
.tag img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:94px;line-height:1.28;font-weight:800}}
h1 em{{font-style:normal;color:#C23B5A}}
p{{margin-top:28px;font-size:38px;font-weight:600;color:#5C6B78}}
.dev{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#1F2A35;box-shadow:0 40px 90px rgba(31,42,53,.22)}}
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
