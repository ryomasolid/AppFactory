#!/usr/bin/env python3
"""ねこちっこの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-sample` を起動して撮った画面：
  today `-tab 0` / alert `-tab 0 -sampleAlert` / history `-tab 1 -sampleAlert` / body `-tab 2` / sora `-tab 0 -second`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
"""
import pathlib
import subprocess
import tempfile

BASE = pathlib.Path(__file__).resolve().parent
ICON = BASE.parent.parent / "NekoChikko/Resources/Assets.xcassets/AppIcon.appiconset/icon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

CARDS = [
    ("01_alert", "alert", "猫のおしっこ見守り", "少しずつ何度も、に", "すぐ気づける", "膀胱炎・尿石・オスの尿閉のサインをお知らせ", "#FCE4E8"),
    ("02_today", "today", "トイレそうじのついでに", "おしっこは", "ワンタップで記録", "固まりの大きさで 小・中・大", "#E6F1FA"),
    ("03_history", "history", "14日のグラフ", "ふだんの回数と", "くらべて見える", "大きさ別の積み上げで、変化がひと目で", "#FFF1E0"),
    ("04_body", "body", "飲んだ水と体重", "多飲・体重減少も", "見のがさない", "体重1kgあたりで、ごはんごとの目安とくらべる", "#E7F4EE"),
    ("05_sora", "sora", "多頭飼いにも", "何匹いても", "名前で切りかえ", "記録は iPhone の中だけ・会員登録なし", "#EFEAF6"),
]


def html(shot, kicker, l1, l2, sub, tint):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{tint};font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif;color:#3D3440;text-align:center;position:relative}}
.paw{{position:absolute;width:150px;height:150px;border-radius:50%;background:#fff;opacity:.55}}
.k{{margin-top:130px;display:inline-flex;align-items:center;gap:16px;padding:10px 30px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:#D9667A}}
.k img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:94px;line-height:1.3;font-weight:800}}
h1 b{{color:#D9667A}}
p{{margin-top:28px;font-size:40px;font-weight:600;color:#6E6470}}
.ph{{position:absolute;left:50%;top:730px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#3D3440;box-shadow:0 40px 90px rgba(61,52,64,.25)}}
.ph img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="paw" style="left:-40px;top:560px"></div><div class="paw" style="right:-50px;top:420px;width:220px;height:220px"></div>
<div class="k"><img src="{ICON.as_uri()}">{kicker}</div>
<h1>{l1}<br><b>{l2}</b></h1>
<p>{sub}</p>
<div class="ph"><img src="{shot}"></div>
</body></html>"""


def render(markup, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "x.html").write_text(markup, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'x.png'}", (t / "x.html").as_uri()], check=True, capture_output=True)
        # 透過つきは ASC に弾かれるので JPEG を経由する。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "x.png"), "--out", str(t / "x.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "x.jpg"), "--out", str(dest)], check=True, capture_output=True)


(BASE / "out").mkdir(exist_ok=True)
for name, src, kicker, l1, l2, sub, tint in CARDS:
    render(html((BASE / "src" / f"{src}.png").as_uri(), kicker, l1, l2, sub, tint), BASE / "out" / f"{name}.png")
    print(name)
