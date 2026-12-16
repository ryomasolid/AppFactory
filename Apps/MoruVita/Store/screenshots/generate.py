#!/usr/bin/env python3
"""もるビタの App Store 用スクショ（6.3インチ 1206x2622）を書き出す。

src/ は iPhone 17 Pro シミュレータの Release を `-demo` で起動し、5秒後に撮った画面：
  worry `-tab 0 -worry` / today `-tab 0` / vitamin `-tab 1` / weight `-tab 2 -worry` / look `-tab 3 -second`
使い方: python3 Store/screenshots/generate.py → out/。「無料」はスクショに書かない（2.3.7 で却下されるため）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "MoruVita/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

PAGES = [
    ("01_worry", "worry", "モルモットの体調管理", "ビタミンC不足と", "体重の減りに気づく", "よだれ・牧草の減りもお知らせ"),
    ("02_today", "today", "野菜を選んで「あげた」", "ビタミンCを", "mgで自動計算", "赤ピーマン・パセリなど13種類"),
    ("03_vitamin", "vitamin", "体重から1日の目安", "足りている日が", "グラフでひと目", "野菜・ペレット・サプリを色分け"),
    ("04_weight", "weight", "体重のグラフ", "隠れた不調を", "体重の変化で見つける", "2週間で5%へったらお知らせ"),
    ("05_look", "look", "毎日のようすと部屋", "牧草・食べ方・毛を", "2週間の表に", "記録は iPhone の中だけ・会員登録なし"),
]


def page(shot, tag, line1, line2, sub):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:#FFF4DC;font-family:'Hiragino Sans',sans-serif;color:#2D2A22;text-align:center;position:relative}}
.grass{{position:absolute;left:0;right:0;bottom:0;height:1150px;background:#9CC36A}}
.c{{position:absolute;right:80px;top:90px;width:150px;height:150px;border-radius:50%;background:#E9822E;color:#fff;font-size:100px;font-weight:800;line-height:150px}}
.tag{{margin-top:130px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#4F8A3C}}
.tag img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:88px;line-height:1.3;font-weight:800}}
h1 span{{color:#E9822E}}
p{{margin-top:26px;font-size:38px;font-weight:600;color:#6B6455}}
.frame{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#2D2A22;box-shadow:0 40px 90px rgba(60,50,20,.3)}}
.frame img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="grass"></div><div class="c">C</div>
<div class="tag"><img src="{ICON.as_uri()}">{tag}</div>
<h1>{line1}<br><span>{line2}</span></h1>
<p>{sub}</p>
<div class="frame"><img src="{shot}"></div>
</body></html>"""


def render(html, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
        # ASC は透過つき PNG を受けつけないので、JPEG を経由して透過を落とす。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(dest)], check=True, capture_output=True)


(HERE / "out").mkdir(exist_ok=True)
for name, src, tag, a, b, sub in PAGES:
    render(page((HERE / "src" / f"{src}.png").as_uri(), tag, a, b, sub), HERE / "out" / f"{name}.png")
    print(name)
