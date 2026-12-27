#!/usr/bin/env python3
"""しましっぽのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-stage a -page 0〜4`、寒い日は `-stage cold`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_season', '#3D613F', 'シマリスの 1年が', 'きげんの輪になる', '荒ぶる季節が ひと目でわかる'),
    ('02_now', '#A8602A', 'きょうの きげんを', 'えらぶだけ', '室温も 体重も この1画面'),
    ('03_cold', '#B2391C', '冬眠しかけの サインに', '早めに気づく', '巣から出ない日 × 部屋の温度'),
    ('04_food', '#6B4A2C', 'あげていいもの', '3つの棚で 早見', '巣箱の ためこみも 忘れない'),
    ('05_notes', '#49663A', 'ほおぶくろに 何こ？', '毎日を 手帳に', '記録は iPhone の中だけ'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{color:#fff;font-family:'Hiragino Mincho ProN',serif}img{position:absolute;right:-60px;top:560px;width:1060px;border-radius:130px 40px 130px 40px;box-shadow:-24px 24px 0 rgba(0,0,0,.22)}header{position:absolute;left:78px;top:104px}p{font-size:58px;font-weight:600}h1{margin-top:10px;font-size:116px;font-weight:900;letter-spacing:-5px;white-space:nowrap}span{display:block;margin-top:24px;font-family:'Hiragino Sans';font-size:42px;font-weight:600;opacity:.95}"""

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
