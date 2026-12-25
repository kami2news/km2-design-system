# 幅 11 通りのはみ出しとつながり、操作の流れ、明暗の差、押す大きさを確かめる（pip install playwright）
import asyncio, glob, pathlib
from playwright.async_api import async_playwright
exe=(glob.glob('/opt/pw-browsers/chromium-*/chrome-linux*/chrome')+glob.glob('/root/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')+[None])[0]
U=pathlib.Path(__file__).with_name('index.html').as_uri(); ok=ng=0
def chk(n,c,x=''):
    global ok,ng
    if c: ok+=1
    else: ng+=1; print('×',n,x)
OVER="""()=>{const o=[];if(document.documentElement.scrollWidth>innerWidth)o.push('page');for(const e of document.querySelectorAll('.pane .in')){if(e.scrollWidth>e.clientWidth+1&&e.closest('.pane').clientWidth>0)o.push(e.parentNode.id+':'+e.scrollWidth+'>'+e.clientWidth)}for(const e of document.querySelectorAll('.lh,.hd')){const p=e.closest('.pane').getBoundingClientRect();if(p.width<5)continue;for(const c of e.children){const r=c.getBoundingClientRect();if(r.width&&r.right>p.right+1)o.push(c.className+' 右')}}return o}"""
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'],ignore_default_args=['--hide-scrollbars'])
        async def pg(w,h,t=False):
            c=await b.new_context(viewport={'width':w,'height':h},device_scale_factor=1.5,has_touch=t,is_mobile=t,locale='ja-JP'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.wait_for_timeout(300); return q
        for w,h,t in [(320,640,True),(360,740,True),(390,800,True),(600,900,True),(720,900,True),(820,1100,True),(1024,768,False),(1100,650,False),(1280,720,False),(1366,768,False),(1920,1000,False)]:
            q=await pg(w,h,t); n=f'{w}'
            for step in [None,'[data-field="state"]','[data-field="who"]','[data-field="place"]','[data-field="due"]','[data-tab="記録"]','[data-item="n2"]','[data-tab="設定"]','[data-field="sort"]','[data-tab="備品"]']:
                if step: await q.click(step); await q.wait_for_timeout(320)
                o=await q.evaluate(OVER); chk(f'{n} {step} はみ出し',not o,o)
                if w>=1100:
                    g=await q.evaluate("""()=>[...document.querySelectorAll('.pane:not([inert]) .row.on.cx')].map(r=>{const a=r.getBoundingClientRect(),P=r.closest('.pane'),p=P.getBoundingClientRect(),n=P.nextElementSibling,m=n.getBoundingClientRect();return [Math.abs(a.right-m.left)<1,getComputedStyle(r).backgroundColor==getComputedStyle(n).backgroundColor,m.width>100]})""")
                    chk(f'{n} {step} つながり',all(all(x) for x in g),g)
            chk(n+' エラー',not q.er,q.er); await q.context.close()
        # 罫線が面をまたいでそろう
        q=await pg(1280,720); y=await q.evaluate("()=>['#P1','#P2'].map(p=>[...document.querySelectorAll(p+' .row')].slice(0,5).map(r=>Math.round(r.getBoundingClientRect().top*10)/10))"); chk('罫線',y[0]==y[1],y)
        # 流れ: 変える → 戻す
        await q.click('.op:nth-of-type(3)'); await q.wait_for_timeout(300); chk('変わる','1/1' in await q.inner_text('[data-item="4"]')); chk('戻す先','12/28（月）に戻す' in await q.inner_text('#P2'))
        await q.click('[data-undo="due"]'); chk('戻る','12/28' in await q.inner_text('[data-item="4"]')); chk('戻すが消える',await q.locator('[data-undo]').count()==0)
        # 消す → 戻す
        await q.click('[data-del]'); chk('消えた印','三脚 2 号を消しました' in await q.inner_text('#P1')); await q.click('[data-back]'); chk('戻った',await q.locator('[data-item="4"]').count()==1)
        # 追加（名前なしで閉じると残らない）
        n0=await q.locator('.row.it').count(); await q.click('[data-add]'); await q.wait_for_timeout(300); chk('名前に入る',await q.evaluate("document.activeElement.id")=='nm'); await q.keyboard.type('Lamp'); chk('行に出る','Lamp' in await q.inner_text('#P1')); await q.keyboard.press('Escape'); chk('増えた',await q.locator('.row.it').count()==n0+1)
        await q.click('[data-add]'); await q.keyboard.press('Escape'); chk('空は残らない',await q.locator('.row.it').count()==n0+1,await q.locator('.row.it').count())
        # 探す・絞る
        await q.fill('#q','カメラ'); chk('探す',await q.locator('.row.it').count()==2); await q.fill('#q','ない'); chk('空の案内','すべて見る' in await q.inner_text('#P1')); await q.click('[data-clear]'); await q.click('[data-filter="期限切れ"]'); chk('絞る',await q.locator('.row.it').count()==1); await q.click('[data-filter="すべて"]')
        # キーボードだけ: 行 → 中身 → 選ぶ → 選んで戻る → 閉じる
        await q.focus('[data-item="1"]'); await q.keyboard.press('ArrowDown'); await q.keyboard.press('Enter'); await q.wait_for_timeout(300); await q.keyboard.press('ArrowRight'); chk('中身へ',await q.evaluate("document.activeElement.dataset.field")=='state')
        for _ in range(3): await q.keyboard.press('ArrowDown')
        await q.keyboard.press('Enter'); await q.wait_for_timeout(300); await q.keyboard.press('ArrowRight'); await q.keyboard.press('ArrowDown'); await q.keyboard.press('Enter'); await q.wait_for_timeout(200)
        chk('選んで元の行へ',await q.evaluate("document.activeElement.dataset.field")=='place',await q.evaluate("document.activeElement.outerHTML.slice(0,80)")); await q.keyboard.press('Escape'); chk('閉じて一覧の行へ',await q.evaluate("document.activeElement.dataset.item||''")!='' )
        # 開いた行は、送っても端に残る
        q=await pg(1280,420); await q.evaluate("document.querySelector('#P1 .in').scrollTop=9999"); await q.wait_for_timeout(200); v=await q.evaluate("()=>{const r=document.querySelector('.row.on.it').getBoundingClientRect(),p=document.querySelector('#P1').getBoundingClientRect();return r.top>=p.top-1&&r.bottom<=p.bottom+1}"); chk('開いた行が残る',v)
        # スクロールバーが場所を取っても、つながりが切れない
        g=await q.evaluate("()=>{const p=document.querySelector('#P1 .in'),r=document.querySelector('.row.on.it').getBoundingClientRect(),n=document.querySelector('#P2').getBoundingClientRect();return [p.offsetWidth-p.clientWidth,n.left-r.right]}"); chk('スクロールバー',g[0]>0 and abs(g[1])<1,g)
        # 明暗の差
        c=await q.evaluate("""()=>{const L=h=>{const v=[1,3,5].map(i=>parseInt(h.substr(i,2),16)/255).map(x=>x<=.03928?x/12.92:((x+.055)/1.055)**2.4);return .2126*v[0]+.7152*v[1]+.0722*v[2]},K=(a,b)=>{const x=L(a),y=L(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)},o=[];for(const d of [0,1]){document.documentElement.classList.toggle('dark',!!d);const g=n=>{const v=getComputedStyle(document.documentElement).getPropertyValue(n).trim();return v.length==4?'#'+[...v.slice(1)].map(x=>x+x).join(''):v};for(const f of ['--ink','--ink2','--ink3','--acc','--red'])for(const b of ['--p0','--p1','--p2'])o.push([d,f,b,+K(g(f),g(b)).toFixed(2)]);o.push([d,'白','--navy',+K('#ffffff',g('--navy')).toFixed(2)],[d,'白','--bar',+K('#ffffff',g('--bar')).toFixed(2)])}return o}""")
        low=[x for x in c if x[3]<4.5]; chk('明暗の差',not low,low); print('いちばん低い差',min(x[3] for x in c))
        # 指で押す大きさ
        q=await pg(390,800,True); s=await q.evaluate("()=>[...document.querySelectorAll('button')].filter(b=>b.offsetParent).map(b=>[b.innerText.slice(0,8),Math.round(b.getBoundingClientRect().height)]).filter(x=>x[1]<44)"); chk('44 px',not s,s)
        await b.close(); print('通った',ok,'／だめ',ng)
asyncio.run(main())
