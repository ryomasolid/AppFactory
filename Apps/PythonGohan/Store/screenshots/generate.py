#!/usr/bin/env python3
"""パイソンごはんの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-demo` を起動して撮った画面：
  alert `-tab 0 -demoAlert` / blue `-tab 0 -second -demoBlue` / meals `-tab 1` / body `-tab 3` / today `-tab 0 -second`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
「無料」など価格の言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "PythonGohan/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

PAGES = [
    ("01_fasting", "alert", "ボールパイソンの拒食", "この拒食、心配？", "体重の減りでわかる", "食べない日数と −% を並べて、1割をこえたらお知らせ", "#F3E6CF"),
    ("02_molt", "blue", "目が青くなったら", "脱皮の時期も", "ごはんの日も", "脱皮前は「ごはんはお休み」と教えてくれる", "#E2ECF4"),
    ("03_meals", "meals", "食べた・食べなかった", "12週のごはんが", "ひと目でわかる", "吐き戻しも記録。次は2週間あけて小さめに", "#E6EDD5"),
    ("04_body", "body", "体重のグラフ", "拒食のあいだの", "減り方が見える", "食べた日の ▲ と拒食の帯をいっしょに", "#F5E9DA"),
    ("05_today", "today", "体重から自動で", "ごはんの間隔と", "餌の大きさの目安", "記録は iPhone の中だけ・会員登録なし", "#ECE6F2"),
]


def page(shot, kicker, l1, l2, sub, tint):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{tint};font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;color:#3B2F22;text-align:center;position:relative}}
.ring{{position:absolute;border-radius:50%;border:28px solid rgba(168,111,34,.10)}}
.k{{margin-top:130px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#A86F22}}
.k img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:96px;line-height:1.28;font-weight:800}}
h1 b{{color:#A86F22}}
p{{margin-top:28px;font-size:38px;font-weight:600;color:#6F604F}}
.ph{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#3B2F22;box-shadow:0 40px 90px rgba(59,47,34,.25)}}
.ph img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="ring" style="left:-120px;top:560px;width:300px;height:300px"></div><div class="ring" style="right:-90px;top:420px;width:260px;height:260px"></div>
<div class="k"><img src="{ICON.as_uri()}">{kicker}</div>
<h1>{l1}<br><b>{l2}</b></h1>
<p>{sub}</p>
<div class="ph"><img src="{shot}"></div>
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
