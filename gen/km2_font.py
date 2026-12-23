"""KM2 の書体を作る。BIZ UDPGothic の「1」をほかの数字と同じ幅に直し、入れる字をしぼる。

使い方: python3 gen/km2_font.py <BIZUDPGothic の ttf があるフォルダ> <書き出すフォルダ>
元の書体: https://github.com/google/fonts/tree/main/ofl/bizudpgothic （SIL OFL 1.1、予約名の指定なし）
"""
import os
import sys

from fontTools import subset
from fontTools.ttLib import TTFont

NAME = 'KM2 Gothic'  # 元の書体と取り違えないように名前を変える
EXTRA = '\u00a0\u301c\u2212\u2014\u2016\u00a5\u2013\u2022\u20ac\u2192\u2190\u2191\u2193\u203b\u2713'  # cp932 と Unicode で割り当てがずれる字


def wanted():
    """Windows の日本語（cp932）で使える字と EXTRA"""
    out = {ord(c) for c in EXTRA}
    for a in range(0x20, 0x100):
        for raw in [bytes([a])] + [bytes([a, b]) for b in range(0x40, 0xFD)]:
            try:
                out.update(map(ord, raw.decode('cp932')))
            except UnicodeDecodeError:
                pass
    return out


def main(src, dst):
    for w in ('Regular', 'Bold'):
        path = f'{src}/BIZUDPGothic-{w}.ttf'
        f = TTFont(path)
        cmap = f.getBestCmap()
        one, zero = cmap[ord('1')], cmap[ord('0')]
        adv, lsb = f['hmtx'][one]
        want = f['hmtx'][zero][0]
        d = (want - adv) // 2
        g = f['glyf'][one]
        g.coordinates.translate((d, 0))
        g.recalcBounds(f['glyf'])
        f['hmtx'][one] = (want, lsb + d)
        for r in f['name'].names:
            if r.nameID in (1, 3, 4, 6, 16):
                s = str(r)
                for a, b in (('BIZ UDPGothic', NAME), ('BIZUDPGothic', NAME.replace(' ', '')), ('BIZ UDPゴシック', NAME)):
                    s = s.replace(a, b)
                r.string = s
        keep = wanted()
        o = subset.Options(layout_features=['*'], name_IDs=['*'], hinting=False)
        s = subset.Subsetter(o)
        s.populate(unicodes=keep)
        s.subset(f)
        out = f'{dst}/KM2Gothic-{w}.ttf'
        f.save(out)
        c = TTFont(out).getBestCmap()
        widths = {TTFont(out)['hmtx'][c[ord(x)]][0] for x in '0123456789'}
        assert len(widths) == 1, widths
        print(w, len(c), '字', os.path.getsize(out), 'バイト', '元の書体にもない字:', [hex(ord(x)) for x in EXTRA if ord(x) not in c])


if __name__ == '__main__':
    main(*sys.argv[1:3])
