#!/usr/bin/env python3
"""ぽかドラのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-showcase -spot sun/diary/meal/body`、cold は `-coldrock`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_sun', '#F28A4B', 'フトアゴの', 'ひなたぼっこ帳', 'ケージの温度が ひと目でわかる'),
    ('02_meal', '#7FA65A', '足りてる？ 野菜と虫', 'ごはんのバランス', '月齢のめやすと くらべます'),
    ('03_cold', '#D9A06B', 'いつもとちがう日に', '早めに気づける', '温度・体重・ライトの交換をお知らせ'),
    ('04_diary', '#E5B14C', 'まったり？ 黒ひげ？', '1日1件の写真日記', 'はがき風のカードで シェアも'),
    ('05_body', '#6FA3AC', '体重と温度の', 'うつりかわりを見る', '記録は iPhone の中だけ・会員登録なし'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{text-align:left;color:#3A2620;font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif}header{padding:128px 90px 0}p{font-size:58px;font-weight:700}h1{margin-top:6px;font-size:112px;font-weight:800;color:#fff;white-space:nowrap;letter-spacing:-4px;text-shadow:0 5px 0 rgba(58,38,32,.55)}span{display:inline-block;margin-top:22px;font-size:42px;font-weight:700;background:#FFF1DC;padding:12px 34px;border-radius:60px}img{position:absolute;left:133px;top:590px;width:940px;border:16px solid #3A2620;border-radius:140px}"""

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
