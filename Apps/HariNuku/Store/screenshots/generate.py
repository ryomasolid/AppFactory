#!/usr/bin/env python3
"""はりぬくの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-sample` を起動して撮った画面：
  alert `-samplePhotos -tab 0 -sampleAlert` / today `-samplePhotos -tab 0` / album `-samplePhotos -openAlbum`
  room `-tab 1` / body `-tab 2` / care `-tab 3`
1枚目（hero）だけは、検索結果で「ハリネズミの飼育記録」とひと目で伝わるように、大きな絵を置く（2026-12-28 から）。
1.0 のときは「ハリネズミ」で2位なのに、表示510回のうち開かれたのは4%だった。
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "HariNuku/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

PAGES = [
    ("01_hero", "today", "ハリネズミ専用", "うちの子の毎日を", "まるごと記録", "温度・ごはん・体重・写真を1つに", "#FFE7C7"),
    ("02_alert", "alert", "ハリネズミの温度番", "寒い夜の", "擬似冬眠に先回り", "20℃を下回ったら すぐにお知らせ", "#E3EEF8"),
    ("03_album", "album", "ゆうべの1枚", "かわいい写真が", "アルバムになる", "絵はがきにして 家族や友だちにも送れます", "#F8E8DE"),
    ("04_body", "body", "体重とゆうべのごはん", "少しの変化に", "早く気づける", "食べた量を ふだんとくらべてお知らせ", "#E8F3E4"),
    ("05_care", "care", "爪切り・おふろ・床材", "お世話の日を", "忘れない", "記録は iPhone の中だけ・会員登録なし", "#EFE9F5"),
]


def hog_svg():
    """アイコンの絵からハリネズミだけを取り出す（背景と温度計は外す）。"""
    raw = (HERE.parent / "icon/icon.html").read_text(encoding="utf-8")
    svg = raw[raw.index("<svg"):raw.index("</svg>")]
    svg = svg.replace('<rect width="1024" height="1024" fill="url(#bg)"/>', "")
    svg = svg[:svg.index('<g transform="translate(880')] + "</svg>"
    return svg.replace('width="1024" height="1024" viewBox="0 0 1024 1024"', 'width="980" height="800" viewBox="110 250 850 640"')


def hero():
    """1枚目：大きなハリネズミと、記録できることの札。端末の画面は下からのぞかせる。"""
    chips = [("温度", "25.8℃", "#5A9A4E", "left:60px;top:1000px;transform:rotate(-5deg)"),
             ("体重", "421g", "#A0643C", "right:60px;top:830px;transform:rotate(4deg)"),
             ("ごはん", "18g", "#CC8414", "right:70px;top:1330px;transform:rotate(-3deg)")]
    tags = "".join(f'<div class="chip" style="{pos}"><small>{k}</small><b style="color:{c}">{v}</b></div>' for k, v, c, pos in chips)
    return f"""<div class="hog">{hog_svg()}</div>{tags}"""


def page(shot, kicker, l1, l2, sub, tint):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{tint};font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif;color:#40342B;text-align:center;position:relative}}
.dot{{position:absolute;border-radius:50%;background:#fff;opacity:.5}}
.k{{margin-top:130px;display:inline-flex;align-items:center;gap:16px;padding:10px 32px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#A0643C}}
.k img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:94px;line-height:1.3;font-weight:800}}
h1 b{{color:#A0643C}}
p{{margin-top:28px;font-size:40px;font-weight:600;color:#7A6B5E}}
.ph{{position:absolute;left:50%;top:730px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#40342B;box-shadow:0 40px 90px rgba(64,52,43,.25)}}
.hog{{position:absolute;left:113px;top:900px}}
.chip{{position:absolute;background:#fff;border-radius:44px;padding:24px 44px;box-shadow:0 18px 44px rgba(64,52,43,.2);text-align:left}}
.chip small{{display:block;font-size:38px;font-weight:700;color:#7A6B5E}}
.chip b{{font-size:84px;line-height:1.15}}
.ph img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="dot" style="left:-60px;top:600px;width:180px;height:180px"></div><div class="dot" style="right:-40px;top:440px;width:200px;height:200px"></div>
<div class="k"><img src="{ICON.as_uri()}">{kicker}</div>
<h1>{l1}<br><b>{l2}</b></h1>
<p>{sub}</p>
<div class="ph" style="{'top:1640px;width:960px' if kicker == 'ハリネズミ専用' else ''}"><img src="{shot}"></div>
{hero() if kicker == 'ハリネズミ専用' else ''}
</body></html>"""


def shoot(markup, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(markup, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
        # ASC は透過つき PNG を受けつけないので JPEG を通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(dest)], check=True, capture_output=True)


(HERE / "out").mkdir(exist_ok=True)
for name, src, kicker, l1, l2, sub, tint in PAGES:
    shoot(page((HERE / "src" / f"{src}.png").as_uri(), kicker, l1, l2, sub, tint), HERE / "out" / f"{name}.png")
    print(name)
