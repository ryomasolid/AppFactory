#!/usr/bin/env python3
"""つぶえびのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-aquarium -tab=tank/brood/water/log`、hot は `-hotwater`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_tank', '#0F5A66', 'エビの水そうを', 'ひと目で見わたす', '水質も 抱卵も このひとつで'),
    ('02_brood', '#B23A2E', '抱卵を見つけたら', 'ふ化まで あと何日？', '水温と あなたの水そうの記録から'),
    ('03_water', '#2B6B4A', '水温・pH・GH・TDS', 'めやすの帯で わかる', '水換えの日も グラフに重なります'),
    ('04_hot', '#8A5A1E', '高い水温や 急な変化に', '早めに気づける', '☆が続いたときも お知らせ'),
    ('05_log', '#34445E', '水換えも 水草も', '水そうの日誌', '記録は iPhone の中だけ・会員登録なし'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{text-align:center;color:#fff;font-family:'Hiragino Sans',sans-serif}img{position:absolute;left:113px;top:70px;width:980px;border-radius:110px;box-shadow:0 0 0 12px rgba(255,255,255,.28)}header{position:absolute;left:0;right:0;bottom:0;height:600px;padding-top:92px;z-index:2;background:inherit;border-radius:80px 80px 0 0;box-shadow:0 -30px 60px rgba(0,0,0,.35)}p{font-size:54px;font-weight:600;opacity:.92}h1{margin-top:14px;font-size:104px;font-weight:900;white-space:nowrap;letter-spacing:-3px}span{display:block;margin-top:26px;font-size:42px;font-weight:600;opacity:.92}"""

(HERE / "out").mkdir(exist_ok=True)
for name, color, small, big, note in PAGES:
    shot = (HERE / "src" / (name.split("_")[1] + ".png")).as_uri()
    html = f'<!doctype html><meta charset="utf-8"><style>{STYLE}</style><body style="background:{color}"><header><p>{small}</p><h1>{big}</h1><span>{note}</span></header><img src="{shot}">'
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(html, encoding="utf-8")
        for cmd in (
            [CHROME, "--headless=new", "--hide-scrollbars", "--allow-file-access-from-files", "--window-size=1206,2622", f"--screenshot={t}/p.png", (t / "p.html").as_uri()],
            # JPEG を通して透過をなくす
            ["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", t / "p.png", "--out", t / "p.jpg"],
            ["sips", "-s", "format", "png", t / "p.jpg", "--out", HERE / "out" / f"{name}.png"],
        ):
            subprocess.run(cmd, check=True, capture_output=True)
