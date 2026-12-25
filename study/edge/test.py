# 5 つの見本を同じ土台に入れたまま、崩れ・約束ごと・操作を確かめる。使い方: python3 test.py
import asyncio, glob, pathlib
from playwright.async_api import async_playwright
exe=(glob.glob('/opt/pw-browsers/chromium-*/chrome-linux*/chrome')+glob.glob('/root/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')+[None])[0]
U=pathlib.Path(__file__).with_name('index.html').as_uri(); ok=ng=0
def chk(n,c,x=''):
    global ok,ng
    if c: ok+=1
    else: ng+=1; print('×',n,x)
LOOK="""(touch)=>{const o=[],vis=e=>{const r=e.getBoundingClientRect();return r.width&&r.height&&getComputedStyle(e).visibility!='hidden'},sl=document.querySelector('#slot'),S0=sl.getBoundingClientRect();
 if(document.documentElement.scrollWidth>innerWidth)o.push('page');if(sl.scrollWidth>sl.clientWidth+1)o.push('主役が横にはみ出す '+sl.scrollWidth+'>'+sl.clientWidth);if(S0.height<innerHeight*.45)o.push('主役がせまい '+Math.round(S0.height));
 const K=[...document.querySelectorAll('#edge button,#edge .nm,#edge span.v,.auto button,.auto .sd')].filter(vis);
 for(const e of K){const r=e.getBoundingClientRect(),n=e.innerText.replace(/\\s+/g,'').slice(0,12);if(r.right>innerWidth+1||r.left<-1)o.push('外 '+n);if(touch&&e.nodeName=='BUTTON'&&r.height<43.5)o.push('44未満 '+n+Math.round(r.height));
  if(e.nodeName=='BUTTON'){const c=e.querySelector('.t'),u=c&&getComputedStyle(c).textDecorationLine.includes('underline'),f=getComputedStyle(e).backgroundColor!='rgba(0, 0, 0, 0)';if(!u&&!f&&!e.hasAttribute('aria-current'))o.push('印なし '+n)}}
 const B=[...document.querySelectorAll('#edge .bar button,#edge .bar .nm,#edge .bar span.v,#edge .rl')].filter(vis);const T=[...document.querySelectorAll('#edge .up button,#edge .up .nm,#edge .up span.v,#edge .up input')].filter(vis);
 for(const L of [B,T])for(let i=0;i<L.length;i++)for(let j=i+1;j<L.length;j++){const a=L[i].getBoundingClientRect(),b=L[j].getBoundingClientRect();if(a.left<b.right-1&&b.left<a.right-1&&a.top<b.bottom-1&&b.top<a.bottom-1)o.push('重なり '+L[i].innerText.slice(0,8)+'/'+L[j].innerText.slice(0,8))}
 const up=document.querySelector('.up');if(S.sel&&up.offsetHeight&&S.view=='main'){const l=[...document.querySelectorAll(`#in [data-pick="${S.sel}"]`)],m=l[Math.min(S.nth||0,l.length-1)].getBoundingClientRect(),t=up.getBoundingClientRect().top;if(m.top<S0.top-1||(m.bottom>t+1&&m.height<t-S0.top))o.push('選んだものが隠れる '+Math.round(m.top)+'〜'+Math.round(m.bottom)+' / '+Math.round(t))}
 return o}"""
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'])
        async def pg(w,h,t=False):
            c=await b.new_context(viewport={'width':w,'height':h},has_touch=t,is_mobile=t,locale='ja-JP',reduced_motion='reduce'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.evaluate("document.fonts.ready"); return q
        # 1. 崩れ
        for w,h,t in [(320,640,True),(390,760,True),(600,900,True),(820,1100,True),(1024,768,False),(1101,700,False),(1280,760,False),(1366,768,False),(1920,1000,False)]:
            for big in 'nb':
                q=await pg(w,h,t); await q.evaluate(f"()=>{{set.size='{big}';render()}}")
                for a in ('pan','map','book','cost','form'):
                    await q.click(f'[data-app="{a}"]'); ids=await q.evaluate("A().things(now()).map(t=>t.id)")
                    async def see(n): 
                        await q.wait_for_timeout(15); r=await q.evaluate(LOOK,t); chk(f'{w} {big} {a} {n}',not r,r[:3])
                    await see('はじめ')
                    for i in ids if len(ids)<12 else ids[::5]+[ids[-1]]:
                        await q.evaluate("i=>pick(i)",i); await see('選ぶ '+i)
                        for k in await q.evaluate("i=>thing(now(),i).vals.filter(v=>!v.ro).map(v=>v.k)",i):
                            await q.evaluate("k=>{S.open=k;render()}",i+'|'+k); await see('候補 '+i+k)
                    await q.evaluate("pick(null)")
                    for v in ('list','log','set'): await q.click(f'[data-view="{v}"]'); await see(v)
                    await q.click('[data-view="main"]')
                chk(f'{w} {big} エラー',not q.er,q.er[:2]); await q.context.close()
        # 2. 約束ごと: 5 つのアプリのどの値でも、先に見せても中身は変わらず、決めれば変わり、戻せば元どおり
        q=await pg(1280,760)
        for a in ('pan','map','book','cost','form'):
            r=await q.evaluate("""a=>{S.app=a;S.view='main';S.sel=S.open=null;render();const o=[],J=()=>JSON.stringify(now());let n=0;const ids=['*',...A().things(now()).map(t=>t.id)];
             for(const id of ids){const t=thing(now(),id);if(id!='*'&&!document.querySelector(`#in [data-pick="${id}"]`))o.push('主役から選べない '+id);
              for(const v of t.vals.filter(v=>!v.ro))for(let i=0;i<v.opts.length;i++){n++;const b=J();S.sel=id=='*'?null:id;S.open=id+'|'+v.k;render();preview('o'+i,PO[i].set);if(J()!=b)o.push('先に見せて変わった '+id+v.k);if(PO[i].t!=v.v&&JSON.stringify(shown())==b&&!v.num)o.push('先に見えない '+id+v.k+i);const w=PO[i].t;choose(i);const g=thing(now(),id).vals.find(x=>x.k==v.k);if(g&&g.v!=w)o.push('決めた値と違う '+id+v.k+' '+g.v+'≠'+w);if(J()!=b)go(hist().cur-1);if(J()!=b)o.push('戻らない '+id+v.k)}
              for(const c of t.acts||[]){if(!c.set)continue;n++;const b=J();change(c.set,c.said);if(J()==b)o.push('変わらない '+c.name);go(hist().cur-1);if(J()!=b)o.push('戻らない '+c.name)}}
             return [n,o]}""",a); chk(f'{a} の約束ごと {r[0]} 件',not r[1],r[1][:4]); print(' ',a,r[0],'件の値とできることを、先に見せる→決める→戻す')
        # 3. キーボードだけ
        await q.click('[data-app="map"]'); await q.evaluate("pick(null)"); await q.focus('[data-pick="ichi"]'); await q.keyboard.press('Enter'); await q.keyboard.press('Enter'); await q.keyboard.press('Tab')
        chk('キー: 候補へ移れる',await q.evaluate("!!document.activeElement.closest('[data-opt],[data-val]')"),await q.evaluate("document.activeElement.outerHTML.slice(0,120)"))
        await q.evaluate("document.querySelector('[data-opt]').focus()"); c0=await q.evaluate("hist().cur"); await q.keyboard.press('ArrowRight'); chk('キー: 移ると先に見える',await q.evaluate("!!S.pv")); await q.keyboard.press('Enter'); chk('キー: 決まる',await q.evaluate("hist().cur")==c0+1); chk('キー: 元の値に戻る',await q.evaluate("!!document.activeElement.closest('[data-val]')")); await q.keyboard.press('Control+z'); chk('キー: 戻せる',await q.evaluate("hist().cur")==c0)
        # 4. マウス: 重ねる・できることに重ねる・目盛り・地図を引っぱる
        await q.evaluate("pick(null)"); b0=await q.evaluate("JSON.stringify(now())"); await q.hover('[data-act="w0"]'); await q.wait_for_timeout(250); chk('重ねると、押す前に道が変わる',await q.evaluate("!!S.pv&&JSON.stringify(shown())!=JSON.stringify(now())")); await q.mouse.move(600,300); await q.wait_for_timeout(50); chk('離れると元の姿',await q.evaluate("!S.pv"))
        r=await q.evaluate("(()=>{const r=document.querySelector('[data-pick=ichi]').getBoundingClientRect(),c=document.querySelector('[data-pick=ichi] circle').getBoundingClientRect();return [c.x+c.width/2,c.y+c.height/2]})()"); await q.mouse.move(*r); await q.mouse.down(); await q.mouse.move(r[0]+90,r[1]+60,steps=6); chk('引っぱる間は決まらない',await q.evaluate("JSON.stringify(now())")==b0); await q.mouse.up(); await q.wait_for_timeout(100); chk('離すと決まる',await q.evaluate("hist().list[hist().cur].said")=='古本市を 動かした'); await q.click('[data-back]'); chk('戻す',await q.evaluate("JSON.stringify(now())")==b0)
        await q.click('[data-app="pan"]'); 
        for i in ('melon','melon','cof'): await q.click(f'[data-tap="{i}"]')
        chk('続けて押せる',await q.evaluate("now().n.melon")==2); l=await q.evaluate("[...document.querySelectorAll('.rl i')].map(e=>{const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]})"); await q.mouse.move(*l[-1]); await q.mouse.down(); await q.mouse.move(*l[1],steps=5); chk('なぞる間は、前の姿',await q.evaluate("shown().n.melon")==0 and await q.evaluate("now().n.melon")==2); await q.mouse.up(); chk('離すと、その時に戻る',await q.evaluate("hist().cur")==1); await q.focus('.rl'); 
        for _ in range(6): await q.keyboard.press('ArrowRight')
        chk('先へも進める',await q.evaluate("now().n.melon")==2)
        # 5. 申込書を書いて出す
        await q.click('[data-app="form"]'); await q.click('[data-act="w0"]'); await q.fill('[data-in="name"]','山田'); chk('書いている間に、残りが減る','あと 1 つ' in await q.inner_text('#edge') or '行く日を' in await q.inner_text('#edge')); await q.keyboard.press('Enter'); await q.click('[data-val="day|行く日"]'); await q.click('[data-here] [data-opt="2"]'); await q.click('[data-act="w0"]'); chk('出せる',await q.evaluate("now().sent")==1); await q.click('[data-back]'); chk('出したあとも戻せる',await q.evaluate("now().sent")==0 and await q.evaluate("now().name")=='山田')
        await q.click('[data-app="cost"]'); await q.click('[data-pick="1-5"]'); await q.click('#edge [data-val]'); await q.fill('[data-ask]','１５,０００'); chk('数字を入れる間に、合計が変わる',await q.evaluate("shown().v[1][5]")==15000 and await q.evaluate("now().v[1][5]")==12400); await q.keyboard.press('Enter'); chk('入れた数に決まる',await q.evaluate("now().v[1][5]")==15000); chk('エラーなし',not q.er,q.er)
        # 6. 指でなぞる
        q=await pg(390,760,True); await q.tap('[data-app="book"]'); await q.tap('[data-pick="6"]'); await q.tap('#edge [data-val="6|棚"]'); s=await q.context.new_cdp_session(q); l=await q.evaluate("[...document.querySelectorAll('[data-opt]')].map(e=>{const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]})")
        T=lambda k,pt:s.send('Input.dispatchTouchEvent',{'type':k,'touchPoints':[{'x':pt[0],'y':pt[1]}] if pt else []})
        await T('touchStart',l[1]); await T('touchMove',l[2]); await q.wait_for_timeout(40); chk('指: なぞると先に見える',await q.evaluate("shown().sh[6]")==2 and await q.evaluate("now().sh[6]")==1); await T('touchMove',l[0]); await q.wait_for_timeout(40); await T('touchEnd',None); await q.wait_for_timeout(80); chk('指: 離すと決まる',await q.evaluate("now().sh[6]")==0,await q.evaluate("now().sh[6]"))
        await q.tap('[data-app="pan"]'); 
        for _ in range(3): await q.tap('[data-tap="milk"]')
        chk('指: 続けて押しても、升目が動かない',await q.evaluate("now().n.milk")==3 and await q.evaluate("document.querySelector('.up').offsetHeight")==0); chk('指: エラーなし',not q.er,q.er)
        # 7. 明暗の差
        c=await q.evaluate("""()=>{const L=h=>{const v=[1,3,5].map(i=>parseInt(h.substr(i,2),16)/255).map(x=>x<=.03928?x/12.92:((x+.055)/1.055)**2.4);return .2126*v[0]+.7152*v[1]+.0722*v[2]},K=(a,b)=>{const x=L(a),y=L(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)},o=[];for(const d of [0,1]){document.documentElement.classList.toggle('dark',!!d);const g=n=>{const v=getComputedStyle(document.documentElement).getPropertyValue(n).trim();return v.length==4?'#'+[...v.slice(1)].map(x=>x+x).join(''):v};for(const [f,b,m] of [['--ink','--bg',4.5],['--ink2','--bg',4.5],['--acc','--bg',4.5],['--acc','--tint',4.5],['--ink','--tint',4.5],['--bw','--band',4.5],['--b2','--band',4.5],['--bw','--up',4.5],['--b2','--up',4.5],['--ln','--bg',3]])o.push([d,f,b,+K(g(f),g(b)).toFixed(2),m])}for(const b of BK){o.push([b[0],'#fff',b[1],+K('#ffffff',b[1]).toFixed(2),4.5])}return o}"""); low=[x for x in c if x[3]<x[4]]; chk('明暗の差',not low,low)
        await b.close(); print('通った',ok,'／だめ',ng)
asyncio.run(main())
