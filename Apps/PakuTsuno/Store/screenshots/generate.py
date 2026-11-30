#!/usr/bin/env python3
"""ぱくつのの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro の Release を `-demo` で起動して撮った画面（起動5秒後）：
  trouble `-tab 0 -trouble` / today `-tab 0` / weight `-tab 1` / meal `-tab 2 -second` / home `-tab 3`
python3 Store/screenshots/generate.py で out/ に書き出す。「無料」は書かない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = (HERE.parent.parent / "PakuTsuno/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png").as_uri()
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

PAGES = [
    ("01_trouble", "trouble", "ツノガエルの吐き戻し・温度", "食べたあとの", "不調に気づく", "温度の低さ・床材の水換えおくれもお知らせ", "#F3F7E8"),
    ("02_today", "today", "体重から次のごはんの日", "ごはん・体重・", "床材を1画面で", "食べた・食べない・吐き戻しをタップで", "#FBF2D9"),
    ("03_weight", "weight", "体重のグラフ", "ベビーから", "アダルトまで", "1か月で1割減ったらお知らせ", "#EAF3E3"),
    ("04_meal", "meal", "8週のごはん", "食べない週が", "ひと目でわかる", "ヤングは4日・アダルトは7日に1回が目安", "#FBF2D9"),
    ("05_home", "home", "床材と温度・脱皮・休眠", "水換えの日と", "温度を見返す", "記録は iPhone の中だけ・会員登録なし", "#EAF3E3"),
]


def page(src, chip, l1, l2, sub, bg):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif;color:#24302A;text-align:center;position:relative}}
.leaf{{position:absolute;width:220px;height:110px;border-radius:110px 0;background:rgba(62,142,78,.12)}}
.chip{{margin-top:124px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#3E8E4E}}
.chip img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:92px;line-height:1.3;font-weight:800}}
h1 i{{font-style:normal;color:#3E8E4E}}
p{{margin-top:26px;font-size:38px;font-weight:600;color:#5C6A60}}
.ph{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#24302A;box-shadow:0 40px 90px rgba(36,48,42,.2)}}
.ph img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="leaf" style="left:-60px;top:560px;transform:rotate(-20deg)"></div><div class="leaf" style="right:-70px;top:470px;transform:rotate(25deg)"></div>
<div class="chip"><img src="{ICON}">{chip}</div>
<h1>{l1}<br><i>{l2}</i></h1>
<p>{sub}</p>
<div class="ph"><img src="{src}"></div>
</body></html>"""


def snap(html, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "x.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'x.png'}", (t / "x.html").as_uri()], check=True, capture_output=True)
        # 透過を落とす（ASC は透過つき PNG を受けつけない）。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "x.png"), "--out", str(t / "x.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "x.jpg"), "--out", str(dest)], check=True, capture_output=True)


(HERE / "out").mkdir(exist_ok=True)
for name, src, chip, l1, l2, sub, bg in PAGES:
    snap(page((HERE / "src" / f"{src}.png").as_uri(), chip, l1, l2, sub, bg), HERE / "out" / f"{name}.png")
    print(name)
