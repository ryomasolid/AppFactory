#!/usr/bin/env python3
"""ふぇれびよりの App Store 用スクショ（6.3インチ 1206x2622・透過なし）を out/ に書き出す。

src/ は iPhone 17 Pro の Release を -demo で起動して撮る（ほかのシミュレータを動かしながら撮ると白くなる）：
  home `-tab 0` / worry `-tab 0 -worry` / diary `-tab 1` / body `-tab 2 -worry` / chore `-tab 3`
価格の言葉は書かない（2.3.7）。
"""
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SHOTS = [
    ("01_home", "home", "#BFDDD4", "フェレットとの毎日を", "1日1ページの日記に", "写真・ひとこと・体調をまとめて"),
    ("02_worry", "worry", "#F3D9D2", "いつもとちがう、に", "早めに気づける", "ふらつき・体重・毛の変化をお知らせ"),
    ("03_body", "body", "#D5E6E0", "冬は重く、夏は軽い", "季節でみる体重グラフ", "毛のうすい所は「毛の地図」に"),
    ("04_diary", "diary", "#EBD9E4", "月ごとに見返す", "うちの子アルバム", "お気に入りのページは画像でシェア"),
    ("05_chore", "chore", "#F6E6C4", "爪切りもワクチンも", "忘れずにお世話", "記録は iPhone の中だけ・会員登録なし"),
]
CSS = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative;text-align:center;
font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif;color:#33272E}
.lead{padding-top:150px;font-size:62px;font-weight:700}h1{margin-top:14px;font-size:100px;line-height:1.25;color:#7A4A66;white-space:nowrap}
.sub{display:inline-block;margin-top:34px;padding:16px 44px;border-radius:60px;background:#fff;font-size:40px;font-weight:700}
img{position:absolute;left:138px;top:640px;width:930px;border:16px solid #33272E;border-radius:120px}"""

(ROOT / "out").mkdir(exist_ok=True)
for name, src, color, lead, head, sub in SHOTS:
    page = f'<!doctype html><meta charset="utf-8"><style>{CSS}body{{background:{color}}}</style><p class="lead">{lead}</p><h1>{head}</h1><p class="sub">{sub}</p><img src="{(ROOT / "src" / (src + ".png")).as_uri()}">'
    with tempfile.TemporaryDirectory() as d:
        html, png, jpg = (Path(d) / n for n in ("a.html", "a.png", "a.jpg"))
        html.write_text(page, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--hide-scrollbars", "--allow-file-access-from-files", "--window-size=1206,2622", f"--screenshot={png}", html.as_uri()], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", png, "--out", jpg], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", jpg, "--out", ROOT / "out" / f"{name}.png"], check=True, capture_output=True)
