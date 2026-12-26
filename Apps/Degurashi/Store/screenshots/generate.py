#!/usr/bin/env python3
"""でぐらしのストア用スクショ（6.3インチ 1206x2622・透過なし）。src/ の画面に見出しをつけて out/ へ。

src/ は iPhone 17 Pro の Release で撮る（テストと同時に撮らない）。起動引数：`-demoCage -open today/journal/health/food`、pale と health は `-pale`
価格にふれる言葉は入れない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PAGES = [
    ('01_today', '#B8C78F', 'デグーと暮らす毎日を', '1日1枚の日記に', 'みんなのようすを 1画面で'),
    ('02_health', '#F3C48A', '前歯のオレンジ色は', '元気のしるし', '5段階から選んで うつりかわりを見る'),
    ('03_pale', '#EBC5B4', 'いつもとちがう色に', '早めに気づける', '歯・体重・お水の変化をお知らせ'),
    ('04_food', '#D5DDB8', 'これ、あげていい？', '食べもの早見つき', '糖が苦手なデグーのおやつ選びに'),
    ('05_journal', '#E8DBC2', 'ことばで探せる', 'みんなの日記帳', '記録は iPhone の中だけ・会員登録なし'),
]
STYLE = """*{margin:0;box-sizing:border-box}body{width:1206px;height:2622px;overflow:hidden;position:relative}body{text-align:center;color:#3D2E21;font-family:'Hiragino Sans',sans-serif}header{margin:90px 70px 0;padding:44px 20px 48px;background:#FFFDF8;border:6px solid #8A6A45;border-radius:36px}p{font-size:50px;font-weight:600}h1{margin-top:8px;font-family:'Hiragino Mincho ProN',serif;font-size:100px;font-weight:800;color:#A24C12;white-space:nowrap}span{display:block;margin-top:14px;font-size:40px;font-weight:600}img{position:absolute;left:148px;top:600px;width:910px;border:14px solid #8A6A45;border-radius:120px}"""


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
