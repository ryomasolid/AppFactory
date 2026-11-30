#!/usr/bin/env python3
"""よるモモの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro の Release を `-demo` で起動して撮った画面（起動5秒後）：
  worry `-tab 0 -worry` / tonight `-tab 0` / weight `-tab 1` / diet `-tab 2 -worry` / night `-tab 3 -second`
python3 Store/screenshots/generate.py で out/ に書き出す。「無料」は書かない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

DIR = pathlib.Path(__file__).resolve().parent
ICON = DIR.parent.parent / "YoruMomo/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

CARDS = [
    ("01_worry", "worry", "フクロモモンガの体調管理", "体重の減りと", "毛のかじりに気づく", "甘いもの・寒さのかたよりもお知らせ"),
    ("02_tonight", "tonight", "夜ごはんを4つに分けて", "果物・野菜・", "たんぱく質・ネクター", "0〜5をタップするだけ・カルシウムも"),
    ("03_weight", "weight", "体重のグラフ", "数グラムの変化を", "3か月で見返す", "2週間で5%へったらお知らせ"),
    ("04_diet", "diet", "1週間のごはんの割合", "甘いものに", "かたよっていない？", "皿の中身が色でひと目でわかる"),
    ("05_night", "night", "夜のようすとふれあい", "鳴き声・動き・毛を", "2週間の表に", "記録は iPhone の中だけ・会員登録なし"),
]


def build(shot, tag, a, b, sub):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:linear-gradient(#2E3170,#5A5FB8 55%,#ECEAF6 55%);font-family:'Hiragino Sans',sans-serif;color:#fff;text-align:center;position:relative}}
.star{{position:absolute;width:10px;height:10px;border-radius:50%;background:#fff;opacity:.7}}
.moon{{position:absolute;right:90px;top:90px;width:120px;height:120px;border-radius:50%;background:#F5D77A}}
.tag{{margin-top:130px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:rgba(255,255,255,.16);font-size:40px;font-weight:700}}
.tag img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:90px;line-height:1.3;font-weight:800}}
h1 span{{color:#F5D77A}}
p{{margin-top:26px;font-size:38px;font-weight:600;color:#D9DAF4}}
.frame{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#1E1E2A;box-shadow:0 40px 90px rgba(20,20,40,.35)}}
.frame img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="moon"></div><div class="star" style="left:120px;top:120px"></div><div class="star" style="left:300px;top:70px"></div><div class="star" style="left:90px;top:520px"></div><div class="star" style="right:160px;top:560px"></div>
<div class="tag"><img src="{ICON.as_uri()}">{tag}</div>
<h1>{a}<br><span>{b}</span></h1>
<p>{sub}</p>
<div class="frame"><img src="{shot}"></div>
</body></html>"""


def shoot(html, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "c.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'c.png'}", (t / "c.html").as_uri()], check=True, capture_output=True)
        # 透過なしにする（ASC が透過つき PNG を受けつけないため）。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "c.png"), "--out", str(t / "c.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "c.jpg"), "--out", str(dest)], check=True, capture_output=True)


(DIR / "out").mkdir(exist_ok=True)
for name, src, tag, a, b, sub in CARDS:
    shoot(build((DIR / "src" / f"{src}.png").as_uri(), tag, a, b, sub), DIR / "out" / f"{name}.png")
    print(name)
