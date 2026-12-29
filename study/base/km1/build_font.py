# km1/ で使う書体（Noto Sans JP の要る字だけ、Hind）を作る。使い方: python3 km1/build_font.py <400.ttf> <600.ttf> <Hind の files>
import subprocess,sys,os,shutil
from pathlib import Path
K=Path(__file__).parent; t=''.join((K/f).read_text(encoding='utf-8') for f in ('app.js','../data.js'))+'キャンセル閉じる検索絞り込み条件すべてクリア選択中全件表示中戻す情報注意成功エラー必須増減らす予定締め切り終日並べ替え適用件数件目曜日月火水木金土入力してください数字内容確認問題があります〜・、。「」（）※'
b=(K/'km1-bundle.js').read_text(encoding='utf-8'); kana=''.join(map(chr,[*range(0x20,0x7f),*range(0x3040,0x3100),0x2212,0xa0]))
(K/'u.txt').write_text(''.join(sorted(set(t+kana+''.join(c for c in b if 0x3000<=ord(c)<=0x9fff)))),encoding='utf-8'); css=''
for w,f in ((400,sys.argv[1]),(600,sys.argv[2])):
    subprocess.run(['pyftsubset',f,f'--text-file={K}/u.txt','--flavor=woff2','--layout-features=*',f'--output-file={K}/noto{w}.woff2'],check=True); css+=f'@font-face{{font-family:"Noto Sans JP";font-weight:{w};src:url(noto{w}.woff2) format("woff2")}}\n'
for w in (300,400,600): shutil.copy(f'{sys.argv[3]}/hind-latin-{w}-normal.woff2',K/f'hind{w}.woff2'); css+=f'@font-face{{font-family:Hind;font-weight:{w};src:url(hind{w}.woff2) format("woff2")}}\n'
(K/'font.css').write_text(css); os.remove(K/'u.txt')
