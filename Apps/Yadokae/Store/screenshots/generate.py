#!/usr/bin/env python3
"""やどかえの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro の Release を `-demo` で起動して撮った画面（起動5秒後）：
  dry `-tab 0 -dry` / today `-tab 0` / climate `-tab 1` / molt `-tab 2` / food `-tab 3`
python3 Store/screenshots/generate.py で out/ に書き出す。「無料」は書かない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

BASE = pathlib.Path(__file__).resolve().parent
ICON = BASE.parent.parent / "Yadokae/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

SLIDES = [
    ("01_dry", "dry", "オカヤドカリの乾燥対策", "湿度の下がりすぎに", "すぐ気づく", "貝から出た子・海水のかえ忘れもお知らせ"),
    ("02_today", "today", "毎日のお世話を1画面に", "温度・湿度・", "水皿・ごはん", "真水と海水、2つの水皿を記録"),
    ("03_climate", "climate", "湿度と温度のグラフ", "70〜80%を", "保てているか", "2週間の変化がひと目でわかる"),
    ("04_molt", "molt", "脱皮と貝殻の引っ越し", "潜った日数と", "これまでの平均", "掘り起こさずに待てる"),
    ("05_food", "food", "ごはんのかたより", "3週間の献立が", "色でわかる", "記録は iPhone の中だけ・会員登録なし"),
]

CSS = """
*{margin:0;box-sizing:border-box}
html,body{width:%(w)dpx;height:%(h)dpx;overflow:hidden}
body{background:linear-gradient(#DDF0F7 0,#DDF0F7 62%%,#F4E7CC 62%%);font-family:'Hiragino Sans',sans-serif;color:#2B2A26;text-align:center;position:relative}
.badge{margin-top:126px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:24px;background:#fff;font-size:40px;font-weight:700;color:#1F7FA6}
.badge img{width:64px;height:64px;border-radius:15px}
h1{margin-top:44px;font-size:92px;line-height:1.3;font-weight:800}
h1 b{color:#E0704F}
p{margin-top:26px;font-size:38px;font-weight:600;color:#5F5B52}
.device{position:absolute;left:50%%;top:740px;transform:translateX(-50%%);width:860px;padding:18px;border-radius:120px;background:#2B2A26;box-shadow:0 40px 90px rgba(43,42,38,.22)}
.device img{display:block;width:100%%;border-radius:102px}
""" % {"w": W, "h": H}


def markup(shot, badge, a, b, sub):
    return (f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}</style></head><body>'
            f'<div class="badge"><img src="{ICON.as_uri()}">{badge}</div><h1>{a}<br><b>{b}</b></h1><p>{sub}</p>'
            f'<div class="device"><img src="{shot}"></div></body></html>')


def render(html, dest):
    with tempfile.TemporaryDirectory() as tmp:
        d = pathlib.Path(tmp)
        (d / "s.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={d / 's.png'}", (d / "s.html").as_uri()], check=True, capture_output=True)
        # ASC は透過つき PNG を受けつけないので JPEG を通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(d / "s.png"), "--out", str(d / "s.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(d / "s.jpg"), "--out", str(dest)], check=True, capture_output=True)


(BASE / "out").mkdir(exist_ok=True)
for out, src, badge, a, b, sub in SLIDES:
    render(markup((BASE / "src" / f"{src}.png").as_uri(), badge, a, b, sub), BASE / "out" / f"{out}.png")
    print(out)
