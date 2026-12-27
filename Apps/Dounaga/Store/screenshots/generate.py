#!/usr/bin/env python3
"""どうなが日記のストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-studio -room 0〜4`、受診の知らせは `-ouch`、安静は `-calm`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_home', '#2F7F86', 'ミニチュアダックスの日記', '毎日 ひと節 のびる', '書いた日だけ 体がつながる'),
    ('02_ouch', '#A5281F', 'ふらつき・痛みに', '早めに気づく', '急ぐサインを ホームでお知らせ'),
    ('03_diary', '#8C4420', '散歩も 写真も', '1か月が 長い1匹に', '月ごとの長さで 見返せる'),
    ('04_weight', '#5B4636', '腰のために', '理想の体重を 帯で', '±10%の中かを グラフで'),
    ('05_rest', '#1F5F66', '「安静に」と言われたら', 'あと何日か わかる', '腰にやさしい家の リストも'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{color:#fff;font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif}header{padding:96px 84px 0}p{font-size:54px;font-weight:700;opacity:.92}h1{margin-top:12px;font-size:112px;font-weight:900;letter-spacing:-4px;white-space:nowrap}span{display:inline-block;margin-top:26px;padding:12px 34px;font-size:42px;font-weight:700;background:#F7EBDD;color:#43281C;border-radius:18px}img{position:absolute;left:84px;top:600px;width:1038px;border-radius:120px;border:16px solid #F7EBDD}"""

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
