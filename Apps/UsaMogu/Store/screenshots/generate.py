#!/usr/bin/env python3
"""うさもぐの App Store 用スクショ（6.3インチ 1206x2622）。

src/ は iPhone 17 Pro で `-sample` を起動して撮った画面：
  today `-tab 0` / molt `-tab 0 -sampleMolt` / weight `-tab 1` / groom `-tab 2 -sampleMolt` / baby `-tab 0 -pickSecond`
見出しと端末の枠をつけて out/ に書き出す。  python3 Store/screenshots/generate.py
"""
import pathlib
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ICON = HERE.parent.parent / "UsaMogu/Resources/Assets.xcassets/AppIcon.appiconset/icon.png"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
W, H = 1206, 2622

SHOTS = [
    # 書き出し名, 素材, 小見出し, 見出し, ひとこと, 地の色
    ("01_tummy", "today", "うさぎのおなか見守り", "ごはんとうんちを<br><em>朝夜チェック</em>", "押すだけ10秒・いいうんちから何時間かもわかる", "#FFE7CC"),
    ("02_alert", "molt", "うっ滞のサイン", "小さいうんちが続いたら<br><em>すぐ気づける</em>", "食べない・出ないは1回で「急ぎ」をお知らせ", "#FFE1D6"),
    ("03_weight", "weight", "体重グラフ", "1か月で何%減った？<br><em>ひと目でわかる</em>", "品種ごとのおとなの体重の目安も表示", "#F3EBD8"),
    ("04_groom", "groom", "換毛期とお手入れ", "換毛期はブラッシング<br><em>毎日に切りかえ</em>", "爪切り・臭腺・歯・耳・健康診断の次の日も", "#E7F0D9"),
    ("05_baby", "baby", "子うさぎ・多頭飼いにも", "ペレットの量を<br><em>体重と年齢から</em>", "何羽でも登録・記録は iPhone の中だけ・無料", "#FDEFD9"),
]


def html(shot, kicker, title, lead, ground):
    return f"""<!doctype html><html><head><meta charset="utf-8"><style>
*{{box-sizing:border-box;margin:0}}
html,body{{width:{W}px;height:{H}px;overflow:hidden}}
body{{background:radial-gradient(circle at 20% 0%,#FFFFFF 0,{ground} 55%);font-family:'Hiragino Maru Gothic ProN','Hiragino Sans',sans-serif;color:#4A3A2E;text-align:center;position:relative}}
.kicker{{display:inline-flex;align-items:center;gap:18px;margin-top:130px;padding:12px 34px 12px 12px;border-radius:60px;background:#fff;font-size:42px;font-weight:700;color:#E07A2E;box-shadow:0 8px 24px rgba(224,122,46,.18)}}
.kicker img{{width:64px;height:64px;border-radius:15px}}
h1{{margin-top:48px;font-size:98px;line-height:1.28;font-weight:800;letter-spacing:.01em}}
h1 em{{font-style:normal;color:#E07A2E}}
p{{margin-top:32px;font-size:42px;font-weight:600;color:#7A6656}}
.phone{{position:absolute;left:50%;top:720px;transform:translateX(-50%);width:860px;padding:18px;border-radius:120px;background:#3B2F27;box-shadow:0 40px 90px rgba(74,58,46,.3)}}
.phone img{{display:block;width:100%;border-radius:102px}}
.dot{{position:absolute;border-radius:50%;background:#E07A2E;opacity:.08}}
</style></head><body>
<div class="dot" style="width:380px;height:380px;right:-120px;top:520px"></div>
<div class="dot" style="width:260px;height:260px;left:-90px;top:980px;background:#7A9A3A"></div>
<div class="kicker"><img src="{ICON.as_uri()}">{kicker}</div>
<h1>{title}</h1>
<p>{lead}</p>
<div class="phone"><img src="{shot}"></div>
</body></html>"""


def render(markup, dest):
    with tempfile.TemporaryDirectory() as tmp:
        t = pathlib.Path(tmp)
        (t / "p.html").write_text(markup, encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                        f"--window-size={W},{H}", f"--screenshot={t / 'p.png'}", (t / "p.html").as_uri()], check=True, capture_output=True)
        # 透過があると ASC に弾かれるので JPEG を一度通す。
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(t / "p.png"), "--out", str(t / "p.jpg")], check=True, capture_output=True)
        subprocess.run(["sips", "-s", "format", "png", str(t / "p.jpg"), "--out", str(dest)], check=True, capture_output=True)


out = HERE / "out"
out.mkdir(exist_ok=True)
for name, src, kicker, title, lead, ground in SHOTS:
    render(html((HERE / "src" / f"{src}.png").as_uri(), kicker, title, lead, ground), out / f"{name}.png")
    print(name)
