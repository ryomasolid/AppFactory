#!/usr/bin/env python3
"""すなもふのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-mihon -page 0〜3`、hot は `-summer`、bath は `-bathing`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_hot', '#3D4F70', '暑さに弱いチンチラの', '部屋の暑さが 針でわかる', '気温と湿度を合わせて判定'),
    ('02_bath', '#B98E5A', 'くるくる砂浴び', '15分タイマーで 見守る', '7日間の回数も数えます'),
    ('03_album', '#6C7FA3', '好きなときに何枚でも', 'もふもふアルバム', '写真・ひとこと・体重'),
    ('04_trend', '#2F7F73', '体重と暑い日を', 'ならべて見る グラフ', '急なへりは ホームでお知らせ'),
    ('05_room', '#4A4F63', 'きょうの空気も', 'ひと目で安心', '記録は iPhone の中だけ・会員登録なし'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{color:#fff;font-family:'Hiragino Sans',sans-serif}header{padding:130px 84px 0}p{font-size:54px;font-weight:600;opacity:.9}h1{margin-top:14px;font-size:88px;font-weight:800;white-space:nowrap;letter-spacing:-3px}span{display:block;margin-top:24px;font-size:42px;opacity:.9}img{position:absolute;left:84px;top:560px;width:1038px;border-radius:120px 120px 0 0;box-shadow:0 0 0 14px rgba(255,255,255,.25)}"""


def make(name, bg, small, big, note):
    shot = (HERE / "src" / (name.split("_")[1] + ".png")).as_uri()
    html = f'<!doctype html><meta charset="utf-8"><style>{STYLE}</style><body style="background:{bg}"><header><p>{small}</p><h1>{big}</h1><span>{note}</span></header><img src="{shot}">'
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--hide-scrollbars", "--allow-file-access-from-files", "--window-size=1206,2622", f"--screenshot={t}/p.png", (t / "p.html").as_uri()], check=True, capture_output=True)
        # JPEG を通して透過をなくす
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", t / "p.png", "--out", t / "p.jpg"], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", t / "p.jpg", "--out", HERE / "out" / f"{name}.png"], check=True, capture_output=True)


(HERE / "out").mkdir(exist_ok=True)
for page in PAGES:
    make(*page)
