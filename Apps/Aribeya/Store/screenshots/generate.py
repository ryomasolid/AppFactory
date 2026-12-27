#!/usr/bin/env python3
"""ありべやのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-show a|queen|winter -tab 0〜3`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_nest', '#2A1A13', '数えた数が', 'そのまま 巣に住む', 'アリを飼う人の 観察帳'),
    ('02_queen', '#5C3A1E', '女王アリ 1匹から', 'はじめの働きアリは いつ？', '卵の日と 種類から 見こみを'),
    ('03_growth', '#3F5A2C', 'ふえていく 家族を', 'グラフで 見わたす', 'はじめての卵から 100匹まで'),
    ('04_winter', '#36506B', '冬は 雪景色', '冬ごしも 見守る', '給水の日と 起こすころ'),
    ('05_journal', '#7A4A16', 'だれが どこで なにを', '写真つき 観察ノート', '自由研究の 記録にも'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{color:#FFF2DB;font-family:'Hiragino Sans',sans-serif;text-align:center}body:before{content:'';position:absolute;left:0;right:0;top:0;height:26px;background:#8CC267}img{position:absolute;left:143px;top:120px;width:920px;border-radius:112px;box-shadow:0 0 0 14px #FFBF4F}header{position:absolute;left:0;right:0;top:2200px}p{font-size:52px;font-weight:700;color:#FFBF4F}h1{margin-top:8px;font-size:98px;font-weight:900;letter-spacing:-4px;white-space:nowrap}span{display:block;margin-top:20px;font-size:42px;font-weight:600}"""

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
