"""KM2 Sans を作る。Noto Sans JP から、JIS X 0208 の字と、よく使う記号だけを取り出す（1 つ約 2.7 MB）。
使い方: pip install fonttools
        python3 gen/km2_font.py <NotoSansJP の 400.ttf> <600.ttf> flutter/km2/fonts
もとの書体は npm の @expo-google-fonts/noto-sans-jp（400Regular と 600SemiBold）"""
import subprocess, sys

codes = {c for a, b in ((0x20, 0x7E), (0xA0, 0xFF), (0x2000, 0x206F), (0x2190, 0x21FF), (0x2460, 0x24FF), (0x25A0, 0x25FF), (0x3000, 0x30FF), (0xFF00, 0xFFEF)) for c in range(a, b + 1)}
for r in range(0x21, 0x7F):
    for c in range(0x21, 0x7F):
        try:
            codes.add(ord((b"\x1b$B" + bytes([r, c])).decode("iso2022_jp")))
        except (UnicodeDecodeError, TypeError):
            pass
for src, name in zip(sys.argv[1:3], ("Regular", "SemiBold")):
    out = f"{sys.argv[3]}/KM2Sans-{name}.ttf"
    subprocess.run([sys.executable, "-m", "fontTools.subset", src, "--unicodes=" + ",".join(f"{c:X}" for c in sorted(codes)), "--layout-features=*", "--output-file=" + out], check=True)
    print(out)
