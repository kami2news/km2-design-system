# 幅 11 通り × 文字 2 通りのはみ出し、文の読み、操作の流れ、明暗の差、押す大きさを確かめる（pip install playwright）
import asyncio, glob, pathlib
from playwright.async_api import async_playwright
exe=(glob.glob('/opt/pw-browsers/chromium-*/chrome-linux*/chrome')+glob.glob('/root/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')+[None])[0]
U=pathlib.Path(__file__).with_name('index.html').as_uri(); ok=ng=0
def chk(n,c,x=''):
    global ok,ng
    if c: ok+=1
    else: ng+=1; print('×',n,x)
OVER="""()=>{const o=[],m=document.querySelector('#m');if(document.documentElement.scrollWidth>innerWidth)o.push('page');if(m.scrollWidth>m.clientWidth+1)o.push('main '+m.scrollWidth+'>'+m.clientWidth);for(const e of document.querySelectorAll('button,input,textarea')){const r=e.getBoundingClientRect();if(r.width&&(r.right>innerWidth+1||r.left<-1))o.push(e.innerText.slice(0,10)+' '+Math.round(r.right))}
 for(const r of document.querySelectorAll('.ls .s')){const c=[...r.children].filter(x=>getComputedStyle(x).display!='none');const f=r.querySelector('.fig'),k=r.querySelector('.r');if(f&&k&&getComputedStyle(f).display!='none'){const x=[...k.children].pop().getBoundingClientRect().right,l=f.getBoundingClientRect().left+f.clientWidth*4/28;if(x>l)o.push('図に重なる '+r.innerText.slice(0,8)+' '+Math.round(x-l))}}return o}"""
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'],ignore_default_args=['--hide-scrollbars'])
        async def pg(w,h,t=False):
            c=await b.new_context(viewport={'width':w,'height':h},device_scale_factor=1.5,has_touch=t,is_mobile=t,locale='ja-JP'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.wait_for_timeout(150); return q
        E='Escape'
        for w,h,t in [(320,640,True),(360,740,True),(390,800,True),(600,900,True),(720,900,True),(820,1100,True),(1024,768,False),(1100,650,False),(1280,720,False),(1366,768,False),(1920,1000,False)]:
            q=await pg(w,h,t)
            for big in (0,1):
                if big: await q.click('[data-topic="設定"]'); await q.click('[data-w="set/文字"]'); await q.click('[data-o="大きい"]'); await q.click('[data-w="set/日付"]'); await q.click('[data-o="1月7日（木）"]'); await q.click('[data-topic="備品"]')
                for st in [None,'[data-w="head/filter"]',E,'[data-w="head/topic"]',E,'[data-w="row/4/who"]',E,'[data-w="row/4/due"]',E,'[data-w="row/4/verb"]',E,'[data-page="4"]','[data-page="4"]','[data-w="band/what"]',E,'[data-w="band/who"]',E,'[data-w="band/due"]',E,'[data-topic="記録"]','[data-page="n2"]','[data-topic="設定"]','[data-w="set/期限"]',E,'[data-topic="備品"]']:
                    if st==E: await q.keyboard.press(E)
                    elif st: await q.click(st)
                    o=await q.evaluate(OVER); chk(f'{w} 文字{"大" if big else "並"} {st}',not o,o)
            chk(f'{w} エラー',not q.er,q.er); await q.context.close()
        q=await pg(1280,760); T=lambda i:q.evaluate(f"document.querySelector('[data-row=\"{i}\"]').innerText.replace(/\\s+/g,'')")
        chk('読める文',(await T(4))=='三脚2号は観測班が12/28（月）まで借りている',await T(4)); chk('遅れた文',(await T(6))=='無線機3台組は野外班が12/22（火）までに返していない',await T(6))
        # 言葉を替える → 戻す
        await q.click('[data-w="row/4/due"]'); await q.hover('.op [data-t="1/1（金）"]'); chk('重ねると読み替わる','1/1（金）まで' in await T(4),await T(4)); await q.mouse.move(900,300); chk('離すと戻る','12/28（月）まで' in await T(4),await T(4))
        await q.click('.op [data-t="1/1（金）"]'); chk('変わる','1/1（金）まで借りている12/28（月）だった。戻す' in await T(4),await T(4)); o=await q.evaluate(OVER); chk('戻すが図に重ならない',not o,o); await q.click('[data-undo="4"]'); chk('戻る',(await T(4))=='三脚2号は観測班が12/28（月）まで借りている',await T(4))
        # 動詞で進める
        await q.click('[data-page="4"]'); await q.click('[data-do="ret/4"]'); chk('返った','棚Bにある返してもらった。戻す' in await T(4),await T(4)); await q.click('[data-undo="4"]')
        await q.click('[data-page="4"]'); await q.click('[data-do="del/4"]'); chk('消した',(await T(4))=='三脚2号を消した。戻す',await T(4)); await q.click('[data-undo="4"]'); chk('消したのを戻す','借りている' in await T(4))
        # 下の文: 空いた言葉を順に埋める（キーボードだけ）
        await q.focus('[data-go]'); await q.keyboard.press('Enter'); chk('空いた言葉から始まる',await q.evaluate("document.querySelector('.op').dataset.for")=='band/what'); await q.keyboard.press('ArrowDown'); await q.keyboard.press('Enter')
        chk('次の空いた言葉へ',await q.evaluate("document.activeElement.dataset.w")=='band/who',await q.evaluate("document.activeElement.outerHTML.slice(0,90)")); await q.keyboard.press('Enter'); await q.keyboard.press('ArrowDown'); await q.keyboard.press('Enter'); await q.keyboard.press('Enter'); await q.keyboard.press('ArrowDown'); await q.keyboard.press('Enter'); chk('動詞へ',await q.evaluate("'go' in document.activeElement.dataset")); await q.keyboard.press('Enter'); r=await T(3); chk('貸せた','観測班が' in r and '借りている貸した。戻す' in r,r)
        await q.click('[data-verb="加える"]'); await q.keyboard.type('Lamp'); await q.click('[data-go]'); await q.click('[data-o="棚 C"]'); await q.click('[data-go]'); chk('加わった','Lampは棚Cにある加えた。戻す' in (await q.inner_text('#m')).replace(' ','').replace('\n','').replace('\t',''))
        await q.click('[data-w="head/filter"]'); await q.click('[data-o="期限切れ"]'); chk('絞る',await q.locator('[data-row]').count()==1,await q.locator('[data-row]').count())
        await q.click('[data-w="head/filter"]'); await q.click('[data-o="?"]'); await q.keyboard.type('10 m'); chk('探す',await q.locator('[data-row]').count()==1); chk('エラーなし',not q.er,q.er)
        c=await q.evaluate("""()=>{const L=h=>{const v=[1,3,5].map(i=>parseInt(h.substr(i,2),16)/255).map(x=>x<=.03928?x/12.92:((x+.055)/1.055)**2.4);return .2126*v[0]+.7152*v[1]+.0722*v[2]},K=(a,b)=>{const x=L(a),y=L(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)},o=[];for(const d of [0,1]){document.documentElement.classList.toggle('dark',!!d);const g=n=>{const v=getComputedStyle(document.documentElement).getPropertyValue(n).trim();return v.length==4?'#'+[...v.slice(1)].map(x=>x+x).join(''):v};for(const [f,b] of [['--ink','--bg'],['--ink2','--bg'],['--acc','--bg'],['--red','--bg'],['--bw','--band'],['--b2','--band']])o.push([d,f,+K(g(f),g(b)).toFixed(2)])}return o}""")
        low=[x for x in c if x[2]<4.5]; chk('明暗の差',not low,low); print('いちばん低い差',min(x[2] for x in c))
        q=await pg(390,800,True); v=await q.evaluate("()=>[...document.querySelectorAll('button')].filter(b=>b.offsetParent).map(b=>[b.innerText.slice(0,8),Math.round(b.getBoundingClientRect().height)]).filter(x=>x[1]<44)"); chk('44 px',not v,v[:6]); print('スマホで見える行',await q.evaluate("[...document.querySelectorAll('[data-row]')].filter(r=>r.getBoundingClientRect().bottom<=document.querySelector('#band').getBoundingClientRect().top).length"))
        await b.close(); print('通った',ok,'／だめ',ng)
asyncio.run(main())
