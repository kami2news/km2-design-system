# 文で組む形の見本を、9 通りの幅・日本語と英語と長い言葉・2 通りの文字の大きさで確かめる
import asyncio, glob, pathlib
from playwright.async_api import async_playwright
exe=(glob.glob('/opt/pw-browsers/chromium-*/chrome-linux*/chrome')+glob.glob('/root/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')+[None])[0]
U=pathlib.Path(__file__).with_name('index.html').as_uri(); ok=ng=0
def chk(n,c,x=''):
    global ok,ng
    if c: ok+=1
    else: ng+=1; print('×',n,x)
# はみ出し・重なり・印の決まり（押せるものには必ず線か塗り、押せないものには付けない）
LOOK="""()=>{const o=[],m=document.querySelector('#m'),vis=e=>{const r=e.getBoundingClientRect();return r.width&&r.height};if(document.documentElement.scrollWidth>innerWidth)o.push('page');if(m.scrollWidth>m.clientWidth+1)o.push('main '+m.scrollWidth+'>'+m.clientWidth);
 for(const e of document.querySelectorAll('button,input,textarea')){if(!vis(e))continue;const r=e.getBoundingClientRect();if(r.right>innerWidth+1||r.left<-1)o.push('外 '+e.innerText.slice(0,10));if(e.tagName=='BUTTON'){const c=getComputedStyle(e.querySelector('.t')||e),b=getComputedStyle(e);if(!c.textDecorationLine.includes('underline')&&b.backgroundColor=='rgba(0, 0, 0, 0)')o.push('印なし '+e.innerText.slice(0,10))}}
 for(const e of document.querySelectorAll('#m span,#m p,#m b,#band span')){if(e.closest('button')||e.closest('.fig')||!vis(e))continue;const c=getComputedStyle(e);if(c.textDecorationLine.includes('underline'))o.push('押せないのに線 '+e.innerText.slice(0,10))}
 for(const s of document.querySelectorAll('.ls>.s,.cost>.s,.cost .sub .s')){const k=[...s.children].filter(vis).map(e=>{if(e.className.includes('fig'))return e.style.visibility=='hidden'?{width:0}:e.getBoundingClientRect();const w=document.createTreeWalker(e,4),R=[];while(w.nextNode()){if(!w.currentNode.data.trim())continue;const g=document.createRange();g.selectNodeContents(w.currentNode);R.push(...[...g.getClientRects()].filter(r=>r.width))}if(!R.length)return {width:0};const l=Math.min(...R.map(r=>r.left)),x=Math.max(...R.map(r=>r.right)),p=Math.min(...R.map(r=>r.top)),b=Math.max(...R.map(r=>r.bottom));return {left:l,right:x,top:p,bottom:b,width:x-l}}).filter(r=>r.width);for(let i=0;i<k.length;i++)for(let j=i+1;j<k.length;j++){const a=k[i],b=k[j];if(a.left<b.right-2&&b.left<a.right-2&&a.top<b.bottom-4&&b.top<a.bottom-4){const f=s.querySelector('.fig'),fr=f&&f.getBoundingClientRect();if(fr&&Math.abs(b.left-fr.left)<1&&a.right<fr.left+fr.width*4/28)continue;o.push('重なり '+s.innerText.replace(/\\s+/g,'').slice(0,14)+' '+Math.round(a.right-b.left))}}}return o}"""
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'],ignore_default_args=['--hide-scrollbars'])
        async def pg(w,h,t=False):
            c=await b.new_context(viewport={'width':w,'height':h},device_scale_factor=1.5,has_touch=t,is_mobile=t,locale='ja-JP'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.wait_for_timeout(120); return q
        E='Escape'; ST=[None,'[data-w="head/filter"]',E,'[data-w="row/4/who"]',E,'[data-w="row/4/due"]','.op [data-o]:nth-child(5)','[data-undo="4"]','[data-w="row/4/verb"]',E,'[data-page="4"]','[data-page="4"]','[data-w="band/what"]',E,'[data-w="band/due"]',E,'[data-verb="new"]','[data-verb="lend"]','[data-topic="cost"]','[data-page="k1"]','[data-w="head/cmp"]','[data-o="avg"]','[data-w="head/m"]',E,'[data-topic="notes"]','[data-page="n2"]','[data-topic="set"]','[data-w="set/tell"]',E,'[data-topic="items"]']
        for w,h,t in [(320,640,True),(390,800,True),(600,900,True),(820,1100,True),(1024,768,False),(1100,650,False),(1280,760,False),(1366,768,False),(1920,1000,False)]:
            for lg in ('ja','en','長い言葉'):
                for big in (0,1):
                    q=await pg(w,h,t); await q.evaluate(f"()=>{{set.lang='{'ja' if lg=='ja' else 'en'}';set.size='{'b' if big else 'n'}';set.date={big};if('{lg}'=='長い言葉'){{for(const k in PE)PE[k][1]='the environmental '+PE[k][1].slice(4);X.en.do.ret='Mark as returned'}};render()}}")
                    for st in ST:
                        if st==E: await q.keyboard.press(E)
                        elif st: await q.click(st)
                        o=await q.evaluate(LOOK); chk(f'{w} {lg} 文字{"大" if big else "並"} {st}',not o,o[:4])
                    chk(f'{w} {lg} エラー',not q.er,q.er); await q.context.close()
        q=await pg(1280,760); T=lambda i:q.evaluate(f"document.querySelector('[data-row=\"{i}\"]').innerText.replace(/\\s+/g,' ').trim()"); J=lambda x:x.replace(' ','')
        chk('日本語の文',J(await T(4))=='三脚2号は観測班が12/28（月）まで借りている',await T(4))
        x=await q.evaluate("()=>{document.querySelector('[data-w=\"row/4/due\"]').click();return Math.abs(document.querySelector('.op .o').getBoundingClientRect().left-document.querySelector('[data-w=\"row/4/due\"]').getBoundingClientRect().left)}"); chk('候補は言葉の真下',x<2,x)
        await q.hover('.op [data-t="1/1（金）"]'); chk('重ねると読み替わる','1/1（金）まで' in J(await T(4))); await q.click('.op [data-t="1/1（金）"]'); chk('変わる','12/28（月）だった。戻す' in J(await T(4)),await T(4)); await q.click('[data-undo="4"]'); chk('戻る',J(await T(4))=='三脚2号は観測班が12/28（月）まで借りている')
        await q.click('[data-topic="set"]'); await q.click('[data-w="set/lang"]'); await q.click('[data-o="en"]'); await q.click('[data-topic="items"]')
        chk('英語の文',await T(4)=='Tripod 2 is with the survey team until Mon, Dec 28, on loan',await T(4)); chk('英語の複数',(await T(8))=='Sleeping bags are in the storeroom, available',await T(8)); chk('英語の遅れ',(await T(6))=='Radio set is with the field team, due Tue, Dec 22, overdue',await T(6))
        chk('英語は動詞が先',(await q.inner_text('#band .ln1')).replace('\n',' ').startswith('Lend')); await q.focus('[data-go]'); await q.keyboard.press('Enter')
        for _ in range(3): await q.keyboard.press('ArrowDown'); await q.keyboard.press('Enter'); await q.keyboard.press('Enter')
        r=await T(3); chk('英語で貸せた','on loan' in r or 'Lent.' in r,r)
        # 数字: 合計と差が合っているか、桁がそろうか
        await q.click('[data-topic="cost"]'); v=await q.evaluate("""()=>{const n=t=>+t.replace(/[^0-9]/g,''),R=[...document.querySelectorAll('.cost>.s')].map(s=>[n(s.children[1].innerText),n(s.children[2].querySelector('.n').innerText)*(s.children[2].innerText.includes('less')?-1:1),s.children[1].querySelector('.d').getBoundingClientRect().right]),t=R.pop();return [R.reduce((a,b)=>a+b[0],0)==t[0],R.reduce((a,b)=>a+b[1],0)==t[1],Math.max(...R.map(r=>r[2]))-Math.min(...R.map(r=>r[2]))]}"""); chk('合計・差・桁',v[0] and v[1] and v[2]<1,v)
        await q.click('[data-w="head/csort"]'); await q.click('[data-o="up"]'); chk('増えた順',(await q.evaluate("document.querySelector('.cost>.s [data-page]').innerText"))=='Repairs')
        chk('エラーなし',not q.er,q.er)
        c=await q.evaluate("""()=>{const L=h=>{const v=[1,3,5].map(i=>parseInt(h.substr(i,2),16)/255).map(x=>x<=.03928?x/12.92:((x+.055)/1.055)**2.4);return .2126*v[0]+.7152*v[1]+.0722*v[2]},K=(a,b)=>{const x=L(a),y=L(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)},o=[];for(const d of [0,1]){document.documentElement.classList.toggle('dark',!!d);const g=n=>{const v=getComputedStyle(document.documentElement).getPropertyValue(n).trim();return v.length==4?'#'+[...v.slice(1)].map(x=>x+x).join(''):v};for(const [f,b,m] of [['--ink','--bg',4.5],['--ink2','--bg',4.5],['--acc','--bg',4.5],['--acc','--tint',4.5],['--red','--bg',4.5],['--bw','--band',4.5],['--b2','--band',4.5],['--ln','--bg',3]])o.push([d,f,+K(g(f),g(b)).toFixed(2),m])}return o}""")
        low=[x for x in c if x[2]<x[3]]; chk('明暗の差',not low,low)
        q=await pg(390,800,True); v=await q.evaluate("()=>[...document.querySelectorAll('button')].filter(b=>b.offsetParent).map(b=>[b.innerText.slice(0,8),Math.round(b.getBoundingClientRect().height)]).filter(x=>x[1]<44)"); chk('44 px',not v,v[:6])
        await b.close(); print('通った',ok,'／だめ',ng)
asyncio.run(main())
