#!/usr/bin/env python3
"""くしゅん帳の App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro シミュレータの Release を `-demo` で起動して撮る：
  today `-tab 0` / calendar `-tab 1` / habits `-tab 1 -low` / remedy `-tab 2` / brief `-tab 3`
価格の言葉はスクショに書かない（2.3.7）。
"""
import pathlib
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SHOTS = [
    # 出力名, 元, 地の色, 文字の色, 見出し, 小見出し
    ("01_today", "today", "#1F7A8C", "#fff", "くしゃみが出たら<br>押すだけ記録", "花粉症・鼻炎の手帳"),
    ("02_brief", "brief", "#F6C945", "#27312F", "受診で見せる<br>1枚ができる", "症状と薬をまとめて PDF に"),
    ("03_calendar", "calendar", "#D9534A", "#fff", "つらかった日が<br>色でわかる", "鼻と目の症状をカレンダーに"),
    ("04_remedy", "remedy", "#2C93A6", "#fff", "薬の残りは<br>あと何日？", "飲み薬・点鼻薬・目薬・舌下の薬"),
    ("05_habits", "habits", "#E4EFEC", "#27312F", "外干しした日と<br>しない日をくらべる", "記録は iPhone の中だけ・会員登録なし"),
]


def make(shot):
    name, src, bg, ink, head, sub = shot
    html = f"""<!doctype html><meta charset="utf-8"><style>
*{{margin:0;box-sizing:border-box}}
body{{width:1206px;height:2622px;overflow:hidden;position:relative;background:{bg};color:{ink};font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif}}
i{{position:absolute;border-radius:50%;background:#fff;opacity:.16}}
h1{{position:absolute;left:84px;top:200px;font-size:112px;line-height:1.28;font-weight:900;letter-spacing:-2px}}
p{{position:absolute;left:90px;top:120px;font-size:44px;font-weight:700;opacity:.92}}
img{{position:absolute;left:103px;top:590px;width:1000px;border-radius:110px;border:16px solid #1b2224;box-shadow:0 30px 80px rgba(0,0,0,.28)}}
</style><i style="width:300px;height:300px;right:-90px;top:60px"></i><i style="width:130px;height:130px;right:250px;top:30px"></i><i style="width:420px;height:420px;left:-190px;top:900px"></i>
<p>{sub}</p><h1>{head}</h1><img src="{(HERE / 'src' / (src + '.png')).as_uri()}">"""
    with tempfile.TemporaryDirectory() as d:
        t = pathlib.Path(d)
        (t / "a.html").write_text(html, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", f"--user-data-dir={t / 'u'}", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        "--window-size=1206,2622", f"--screenshot={t / 'a.png'}", (t / "a.html").as_uri()], check=True, capture_output=True, timeout=60)
        # 透過を落とすため JPEG を通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", t / "a.png", "--out", t / "a.jpg"], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", t / "a.jpg", "--out", HERE / "out" / f"{name}.png"], check=True, capture_output=True)


(HERE / "out").mkdir(exist_ok=True)
with ThreadPoolExecutor(3) as pool:
    list(pool.map(make, SHOTS))
