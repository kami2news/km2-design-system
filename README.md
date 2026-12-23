# KM2 デザイン標準（試作）

時間・日数・金額を「位置」で読ませる UI のデザイン標準です。[KM1](https://github.com/kami2news/km1-design-system) の次の版で、いまは Flutter の試作の段階です。

## 中身

| 場所 | 中身 |
|---|---|
| `flutter/km2` | 部品のパッケージ（色・書体・針のメニュー・時刻の軸・日数の軸・金額の軸） |
| `flutter/demo` | 動く試作（今日・締め切り・支出・設定） |
| `gen/km2_font.py` | 書体を作るスクリプト |

## 決まったこと

- **見た目:** 時刻・日数・量・順番を軸の上の位置で見せる。紺 `#10218B` は「いまの位置と次の一歩」だけに使う。
- **メニュー:** 針。いまの画面を、線の上を滑る紺の縦棒と淡い面で示す。ほかの項目には要点の値を添える。アイコンは付けない。
- **書体:** BIZ UDPGothic の「1」をほかの数字と同じ幅に直した版（KM2 Gothic）。

## 試作で決めた動き

- 1 時間の高さは、その日でいちばん短い予定が、指なら 44 px、マウスなら 24 px になるまで広げる。上限は 96 px。
- 重なる予定は横に割る。1 列 76 px を切るときは「ほか n 件」にまとめ、押すと一覧が出る。
- 入らない情報は途中で切らずに減らす。分類、終わりの時刻、場所の順に外す。
- 進行中の予定は、過ぎた分の面を薄くする。「いま」の線は文字に重ねない。
- 近い日の締め切りは、文字だけを下へ送って線でつなぐ。日付の位置は動かさない。
- 幅 ÷ 文字の拡大率が 720 を切ったら、メニューを下に移す。

## 動かす・確かめる

```sh
cd flutter/demo
flutter run -d chrome
flutter test                                     # 幅 4 通り × 文字 100%・200% × 場面、使う流れ、キーボード
KM2_SHOTS=1 flutter test --update-goldens        # 画面を test/shots/ に書き出す
```

書体を作り直すとき（`pip install fonttools`）:

```sh
python3 gen/km2_font.py <BIZUDPGothic の ttf があるフォルダ> flutter/km2/fonts
```

## 分かっている限界

- 15 分の予定が前後に詰まると、押せる範囲が 28 px になる（指の目安の 44 px に届かない）。
- 幅 320 px で文字 200% のとき、長い題名は途中で省く。押すと全部出る。

## ライセンス

コードは MIT。書体（`flutter/km2/fonts`）は [SIL OFL 1.1](flutter/km2/fonts/OFL.txt) で、元は [BIZ UDPGothic](https://github.com/google/fonts/tree/main/ofl/bizudpgothic) です。
