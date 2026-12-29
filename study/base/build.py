# 1 枚の HTML にまとめる。使い方: python3 build.py <NotoSansJP の 400.ttf> <600.ttf>
import base64,subprocess,sys,os
r=lambda f:open(f,encoding='utf-8').read()
s=r('shell.html').replace('/*CSS*/',''.join(r(f) for f in ('km2.css','parts.css','kata.css','art.css','demo.css'))).replace('/*JS*/',''.join(r(f)+'\n' for f in ('icons.js','km2.js','parts.js','kata.js','data.js','art.js','samples.js','blank.js','demo.js'))+"start('home');")
kana=''.join(chr(c) for c in [*range(0x20,0x7f),*range(0x3040,0x3100),*range(0xff01,0xff5e)])+'。、・「」『』（）〜ー…　年月日火水木金土名前人私'
open('u.txt','w',encoding='utf-8').write(''.join(sorted(set(s+kana)))); css=''
for w in (400,600):
    subprocess.run(['pyftsubset',sys.argv[1 if w==400 else 2],'--text-file=u.txt','--flavor=woff2','--layout-features=tnum,kern,palt','--output-file=f%d.woff2'%w],check=True)
    b=base64.b64encode(open(f'f{w}.woff2','rb').read()).decode(); css+=f'@font-face{{font-family:"KM2 Sans";font-weight:{w};src:url(data:font/woff2;base64,{b}) format("woff2")}}\n'
for f in ('u.txt','f400.woff2','f600.woff2'): os.remove(f)
open('index.html','w',encoding='utf-8').write(s.replace('/*FONT*/',css)); print(len(s)//1024,'KB +書体',len(css)//1024,'KB')
