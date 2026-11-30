#!/usr/bin/env python3
"""えらふさの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で Release を `-demo` 起動して撮った画面（起動5秒後）：
  sick `-tab 0 -sick` / today `-tab 0` / temp `-tab 1` / food `-tab 2` / body `-tab 3 -second`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
「無料」など価格の言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent
ICON = ROOT.parent.parent / "EraFusa/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

PAGES = [
    ("01_sick", "sick", "ウーパールーパーの夏対策", "エラの縮みと暑さに", "早めに気づく", "22℃をこえた日・食べない日もお知らせ", "#FBE7EC", "#2A8C96"),
    ("02_today", "today", "毎日の記録はタップだけ", "水温・ごはん・", "フン取りを1画面で", "全長から次のごはんの日がわかる", "#E2F2F3", "#D9567A"),
    ("03_temp", "temp", "水温のグラフ", "15〜20℃に", "保てているか", "水換えとフン取りの記録もいっしょに", "#E6EEF8", "#D9567A"),
    ("04_food", "food", "4週のごはんカレンダー", "食べた日・", "食べなかった日", "おとなは3日に1回が目安", "#FBEDE9", "#2A8C96"),
    ("05_body", "body", "エラ・からだ・全長", "成長のグラフで", "育ちを見返す", "記録は iPhone の中だけ・会員登録なし", "#EAF3EE", "#D9567A"),
]


def page(shot, kicker, l1, l2, sub, bg, accent):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:{bg};font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif;color:#23303A;text-align:center;position:relative}}
.bub{{position:absolute;border-radius:50%;border:10px solid rgba(255,255,255,.7)}}
.chip{{margin-top:122px;display:inline-flex;align-items:center;gap:16px;padding:10px 34px 10px 10px;border-radius:999px;background:#fff;font-size:40px;font-weight:700;color:{accent}}}
.chip img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:44px;font-size:92px;line-height:1.3;font-weight:800}}
h1 span{{color:{accent}}}
p{{margin-top:26px;font-size:38px;font-weight:600;color:#5E6B74}}
.phone{{position:absolute;left:50%;top:740px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#23303A;box-shadow:0 40px 90px rgba(35,48,58,.2)}}
.phone img{{display:block;width:100%;border-radius:102px}}
</style></head><body>
<div class="bub" style="left:70px;top:560px;width:110px;height:110px"></div><div class="bub" style="right:80px;top:470px;width:150px;height:150px"></div><div class="bub" style="right:200px;top:640px;width:60px;height:60px"></div>
<div class="chip"><img src="{ICON.as_uri()}">{kicker}</div>
<h1>{l1}<br><span>{l2}</span></h1>
<p>{sub}</p>
<div class="phone"><img src="{shot}"></div>
</body></html>"""


def shoot(markup, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(markup, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
        # 透過つきの PNG は ASC に弾かれるので、いったん JPEG にしてから PNG に戻す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(dest)], check=True, capture_output=True)


(ROOT / "out").mkdir(exist_ok=True)
for name, src, kicker, l1, l2, sub, bg, accent in PAGES:
    shoot(page((ROOT / "src" / f"{src}.png").as_uri(), kicker, l1, l2, sub, bg, accent), ROOT / "out" / f"{name}.png")
    print(name)
