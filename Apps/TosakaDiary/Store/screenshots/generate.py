#!/usr/bin/env python3
"""とさか日記のストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-sample -tab 0〜3`、alarm は `-alarming`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_home', '#FBDD66', 'オカメインコの日記帳', 'きょうのとさかは？', '選ぶだけで、ごきげんが残る'),
    ('02_night', '#C9D0F2', 'オカメパニックを記録', '起きやすい夜がわかる', '時間・きっかけ・明かりをまとめて'),
    ('03_alarm', '#F9D3C2', '小さな体の変化に', '体重の急なへりを お知らせ', '2週間以内の体重とくらべます'),
    ('04_album', '#CFE6DB', '1日1枚', 'とさかで見返す こよみ', '写真とひとことも いっしょに'),
    ('05_scale', '#FFF0B0', '毎朝の体重を', 'この子のふつうと くらべる', '記録は iPhone の中だけ・会員登録なし'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{text-align:center;color:#3B383D;font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif}header{padding-top:140px}p{font-size:58px;font-weight:700}h1{margin-top:12px;font-size:88px;color:#1F5B50;white-space:nowrap;letter-spacing:-2px}span{display:inline-block;margin-top:30px;font-size:42px;font-weight:700;border-bottom:12px solid #F07D45;padding-bottom:8px}img{position:absolute;left:123px;top:610px;width:960px;border:14px solid #fff;border-radius:130px}"""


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
