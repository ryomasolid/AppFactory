#!/usr/bin/env python3
"""へらカフェの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro シミュレータの Release を `-demo` で起動して撮る：
  today `-tab 0` / stairs `-tab 1` / history `-tab 2` / sleep `-tab 2 -low`
start は `-demo` なしの最初の画面。価格の言葉はスクショに書かない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
# 出力名, 元, 地, 段の色, 文字, 見出し1, 見出し2, 小見出し
SHOTS = [
    ("01_stairs", "stairs", "#2E8068", "#256B57", "#FFF8EA", "カフェインは", "1段ずつへらす", "急にやめない。1週間に1段"),
    ("02_today", "today", "#F8E9CF", "#EED7B0", "#3B2618", "きょうの残りが", "マグでわかる", "飲んだらワンタップ"),
    ("03_history", "history", "#6F4327", "#5C3620", "#FFF1DC", "へった量が", "見えるとつづく", "4週間のグラフ"),
    ("04_sleep", "sleep", "#26364F", "#1D2A3F", "#EAF1FF", "遅い1杯と", "眠りをくらべる", "頭痛・眠気もいっしょに記録"),
    ("05_start", "start", "#FBF5EA", "#F0E3CB", "#3B2618", "いつもの杯数から", "あなたの階段を", "記録は iPhone の中だけ・会員登録なし"),
]

for name, src, bg, step, ink, a, b, sub in SHOTS:
    html = f"""<!doctype html><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
body{{width:1206px;height:2622px;overflow:hidden;position:relative;background:{bg};color:{ink};text-align:center;font-family:'Hiragino Sans',sans-serif}}
b.s{{position:absolute;bottom:0;background:{step}}}
h1{{padding-top:150px;font-size:108px;line-height:1.3;font-weight:800}}
p{{margin-top:22px;font-size:44px;font-weight:600;opacity:.85}}
img{{position:absolute;left:123px;top:700px;width:960px;border-radius:104px;outline:14px solid #17120E}}
</style><b class="s" style="left:0;width:402px;height:1750px"></b><b class="s" style="left:402px;width:402px;height:1300px"></b><b class="s" style="left:804px;width:402px;height:850px"></b>
<h1>{a}<br>{b}</h1><p>{sub}</p><img src="{(HERE / 'src' / f'{src}.png').as_uri()}">"""
    with tempfile.TemporaryDirectory() as d:
        t = pathlib.Path(d)
        (t / "a.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        "--window-size=1206,2622", f"--screenshot={t / 'a.png'}", (t / "a.html").as_uri()], check=True, capture_output=True, timeout=60)
        # 透過を落とすため JPEG を通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", t / "a.png", "--out", t / "a.jpg"], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", t / "a.jpg", "--out", HERE / "out" / f"{name}.png"], check=True, capture_output=True)
