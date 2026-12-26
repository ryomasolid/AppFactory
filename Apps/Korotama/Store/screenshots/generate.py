#!/usr/bin/env python3
"""ころたまのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-mihonGoya -heya 0〜3`、worry は `-shinpai`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_home', '#F9B826', 'きょうのたまごは何こ？', '押すだけで 残せる', '1こずつ もようがちがう たまごトレー'),
    ('02_cal', '#A9BFA2', 'ひろった数が ならぶ', 'たまごカレンダー', 'ひと月分を カードにしてシェア'),
    ('03_hatch', '#8FA3D6', '検卵の日も 予定日も', 'ふ化まで あと何日？', 'はじめた日を 入れるだけ'),
    ('04_worry', '#E9A79B', '殻や 体のサインに', '早めに気づける', '卵づまり・弱い殻・急なへりをお知らせ'),
    ('05_flock', '#D8CDB8', '1羽ずつの体重も', 'うずらたちの アルバム', '記録は iPhone の中だけ・会員登録なし'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{text-align:center;color:#212E40;font-family:'Hiragino Sans',sans-serif}header{padding:120px 40px 0}p{display:inline-block;font-size:50px;font-weight:700;background:#212E40;color:#fff;padding:14px 44px;border-radius:14px}h1{margin-top:26px;font-size:98px;font-weight:900;white-space:nowrap;letter-spacing:-3px}span{display:block;margin-top:18px;font-size:42px;font-weight:600}img{position:absolute;left:103px;top:570px;width:1000px;border-radius:120px;box-shadow:0 0 0 16px #fff,0 30px 60px rgba(33,46,64,.35)}"""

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
