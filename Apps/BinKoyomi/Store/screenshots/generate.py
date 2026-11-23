#!/usr/bin/env python3
"""ビンこよみの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-sample` を起動して撮った画面：
  plan `-tab 0` / larva `-tab 1 -open OK-01` / herc `-tab 1 -open HH-01` / pupa `-tab 1 -open OK-06` / room `-tab 2`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
"""
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent
ICON = ROOT.parent.parent / "BinKoyomi/Resources/Assets.xcassets/AppIcon.appiconset/icon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

FRAMES = [
    # 名前, 素材, 札, 見出し（2行）, 説明
    ("01_plan", "plan", "クワガタ・カブトムシのブリード", ("ビン交換の日が", "ひと目でわかる"), "すぎた日数も・見回りで気になる個体も"),
    ("02_larva", "larva", "1頭ずつ番号で管理", ("幼虫の体重の伸びを", "グラフで"), "次のビンの大きさのおすすめつき"),
    ("03_herc", "herc", "大型カブトのマットも", ("ヘラクレスは", "30日ごとに交換"), "種類・齢・エサで間隔が変わる"),
    ("04_pupa", "pupa", "蛹になったら", ("羽化の予定日を", "自動で計算"), "前蛹・蛹のあいだは交換を止める"),
    ("05_room", "room", "飼育部屋の温度", ("種類ごとの目安より", "暑いとお知らせ"), "記録は iPhone の中だけ・会員登録なし"),
]


def page(shot, tag, lines, note):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:linear-gradient(170deg,#F7F1E6 0%,#E3D3B8 60%,#C9AE85 100%);font-family:'Hiragino Sans','Hiragino Kaku Gothic ProN',sans-serif;color:#3B2A1E;position:relative}}
.top{{padding:120px 80px 0}}
.tag{{display:inline-flex;align-items:center;gap:16px;font-size:40px;font-weight:700;color:#4F7D3A}}
.tag img{{width:72px;height:72px;border-radius:17px;box-shadow:0 6px 16px rgba(59,42,30,.2)}}
h1{{margin-top:40px;font-size:96px;line-height:1.25;font-weight:800}}
h1 span{{display:block}}
h1 span:last-child{{color:#7A4E2D}}
p{{margin-top:28px;font-size:42px;font-weight:600;color:#6B5A48}}
.phone{{position:absolute;left:50%;top:760px;transform:translateX(-50%) rotate(-2deg);width:860px;padding:18px;border-radius:118px;background:#2A1E15;box-shadow:0 36px 80px rgba(59,42,30,.35)}}
.phone img{{display:block;width:100%;border-radius:100px}}
</style></head><body>
<div class="top">
<div class="tag"><img src="{ICON.as_uri()}">{tag}</div>
<h1><span>{lines[0]}</span><span>{lines[1]}</span></h1>
<p>{note}</p>
</div>
<div class="phone"><img src="{shot}"></div>
</body></html>"""


def snap(markup, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "a.html").write_text(markup, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'a.png'}", (t / "a.html").as_uri()], check=True, capture_output=True)
        # ASC は透過つき PNG を受けつけないので、JPEG を経由する。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "a.png"), "--out", str(t / "a.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "a.jpg"), "--out", str(dest)], check=True, capture_output=True)


(ROOT / "out").mkdir(exist_ok=True)
for name, src, tag, lines, note in FRAMES:
    snap(page((ROOT / "src" / f"{src}.png").as_uri(), tag, lines, note), ROOT / "out" / f"{name}.png")
    print(name)
