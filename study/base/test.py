# 5 つの見本を同じ土台に入れたまま、崩れ・約束ごと・操作を確かめる。使い方: python3 test.py
import asyncio, glob, pathlib
from playwright.async_api import async_playwright
exe=(glob.glob('/opt/pw-browsers/chromium-*/chrome-linux*/chrome')+glob.glob('/root/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')+[None])[0]
U=pathlib.Path(__file__).with_name('index.html').as_uri(); ok=ng=0
def chk(n,c,x=''):
    global ok,ng
    if c: ok+=1
    else: ng+=1; print('×',n,x)
LOOK="""(touch)=>{const o=[],vis=e=>{const r=e.getBoundingClientRect();return r.width&&r.height&&getComputedStyle(e).visibility!='hidden'},phone=innerWidth<=900,sl=document.querySelector(phone?'#body':'#slot'),S0=sl.getBoundingClientRect(),C=document.querySelector('#card'),nm=e=>(e.innerText||e.value||'').replace(/\\s+/g,'').slice(0,12);
 if(document.documentElement.scrollWidth>innerWidth)o.push('page '+document.documentElement.scrollWidth);for(const q of ['#body','#slot','.s2'])for(const e of document.querySelectorAll(q))if(vis(e)&&e.scrollWidth>e.clientWidth+1)o.push(q+'が横にはみ出す '+e.scrollWidth+'>'+e.clientWidth);if(S0.height<innerHeight*.6)o.push('主役がせまい '+Math.round(S0.height));
 const K=[...document.querySelectorAll('#edge button,#side button,#side h1,#side p,#side b,#side span,#card button,#card input,#card h2>span,.auto button,.auto b,#in button,#in input,#in h2,#in td.s')].filter(e=>vis(e)&&!e.closest('svg'));
 for(const e of K){const r=e.getBoundingClientRect(),n=nm(e);if(r.right>innerWidth+1||r.left<-1)o.push('外 '+n+Math.round(r.right));if(touch&&/BUTTON|INPUT/.test(e.nodeName)&&r.height<43.5&&!(e.closest('h2')&&r.height>=39.5))o.push('44未満 '+n+Math.round(r.height));
  if(e.nodeName=='BUTTON'){const c=getComputedStyle(e);if(c.backgroundColor=='rgba(0, 0, 0, 0)'&&!parseFloat(c.borderLeftWidth)&&!e.querySelector('.ic')&&!e.closest('.dd,.sp,.seg,.tl,.off,.r,.tb')&&!e.matches('.rd'))o.push('押せる形がない '+n)}}
 for(const e of document.querySelectorAll('.ti b,.li>span,.stp b,.rd b,.c,.a,.sb,nav button,.s1 h1,.fee b,.cb b,.pl text'))if(vis(e)&&e.scrollWidth>e.clientWidth+1&&e.clientWidth)o.push('字がはみ出す '+nm(e));
 for(const g of ['#edge .bar','.s1','.s3','#card','.auto','.fm','.li','.stp','.rd','.cb div','.fee p'])for(const G of document.querySelectorAll(g)){const L=[...G.querySelectorAll('button,input,b,h1,p,i,time,.f1,h2 span,.lr i,span,label')].filter(e=>vis(e)&&!e.closest('u'));for(let i=0;i<L.length;i++)for(let j=i+1;j<L.length;j++){if(L[i].contains(L[j])||L[j].contains(L[i]))continue;const a=L[i].getBoundingClientRect(),b=L[j].getBoundingClientRect();if(a.left<b.right-1.5&&b.left<a.right-1.5&&a.top<b.bottom-1.5&&b.top<a.bottom-1.5)o.push('重なり '+g+' '+nm(L[i])+'/'+nm(L[j]))}}
 if(S.view=='main'&&!C.offsetHeight){const g=[...document.querySelectorAll('.a.go')].filter(vis);if(g.length>1)o.push('濃いボタンが 2 つ以上');const z=e=>parseFloat(getComputedStyle(e).fontSize),h=document.querySelector('.s1 h1');if(!h||!vis(h))o.push('見出しがない');else{const m=z(h.querySelector('strong')||h),w=[...document.querySelectorAll('#edge *,#body *')].filter(e=>vis(e)&&!e.closest('svg,h1')&&e.children.length==0&&e.textContent.trim()&&z(e)>m*.95);if(w.length)o.push('見出しより目立つ字 '+w[0].textContent.slice(0,9));if(sl.scrollTop==0&&h.getBoundingClientRect().bottom>innerHeight*.3)o.push('見出しが下すぎる')}
  if(S.app=='map'){const P=[...document.querySelectorAll('.pl')].map(e=>e.getBoundingClientRect()),N=[...document.querySelectorAll('.pin [data-body]')].map(e=>e.getBoundingClientRect()),X=(a,b,t)=>a.left<b.right-t&&b.left<a.right-t&&a.top<b.bottom-t&&b.top<a.bottom-t;P.forEach((a,i)=>{P.forEach((b,j)=>{if(j>i&&X(a,b,2))o.push('名札が重なる '+i+'/'+j)});N.forEach((b,j)=>{if(j!=i&&X(a,b,4))o.push('名札が印に重なる '+i+'/'+j)});const s=document.querySelector('.map').getBoundingClientRect();if(a.left<s.left-1||a.right>s.right+1||a.top<s.top-1||a.bottom>s.bottom+1)o.push('名札が地図の外 '+i)})}}
 if(document.querySelectorAll('nav [aria-current]').length!=1)o.push('いまの画面が分からない');
 if(C.offsetHeight){const c=C.getBoundingClientRect(),m=anchor().getBoundingClientRect(),b=body(anchor());if(c.bottom>innerHeight+1||c.top<S0.top-1||c.right>innerWidth+1)o.push('手元が画面の外 '+Math.round(c.top)+'〜'+Math.round(c.bottom));const q=phone?b:m;if(q.left<c.right-1&&c.left<q.right-1&&q.top<c.bottom-1&&c.top<q.bottom-1)o.push('手元が、触ったものを隠す');if(b.bottom<S0.top||b.top>S0.bottom)o.push('触ったものが見えない')}
 return o}"""
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'])
        async def pg(w,h,t=False):
            c=await b.new_context(viewport={'width':w,'height':h},has_touch=t,is_mobile=t,locale='ja-JP',reduced_motion='reduce'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.evaluate("document.fonts.ready"); return q
        # 1. 崩れと、手元の置き場所
        for w,h,t in [(320,640,True),(390,760,True),(600,900,True),(820,1100,True),(1024,768,False),(1101,700,False),(1280,760,False),(1366,768,False),(1920,1000,False)]:
            for big in 'nb':
                q=await pg(w,h,t); await q.evaluate(f"()=>{{set.size='{big}';render()}}")
                for a in ('pan','map','book','cost','form'):
                    await q.click(f'[data-app="{a}"]')
                    async def see(n):
                        await q.wait_for_timeout(15); r=await q.evaluate(LOOK,t); chk(f'{w} {big} {a} {n}',not r,r[:3])
                    await see('はじめ')
                    for i in await q.evaluate("[...new Set([...document.querySelectorAll('#body [data-pick]')].map(e=>e.dataset.pick))]"):
                        await q.evaluate("i=>{const l=[...document.querySelectorAll(`#body [data-pick=\"${i}\"]`)],n=l.findIndex(e=>e.closest('#in'));l[Math.max(0,n)].scrollIntoView({block:'center'});pick(i,Math.max(0,n))}",i); await see('触る '+i)
                        for k in await q.evaluate("i=>thing(now(),i).vals.filter(v=>v.seq&&!v.bar&&v.opts.length>8).map(v=>v.k)",i):
                            await q.evaluate("k=>{S.open=k;render()}",i+'|'+k); await see('ぜんぶ出す '+i+k)
                    if a in ('map','book'):
                        await q.evaluate("()=>{const e=document.querySelector('#side [data-pick]');e.scrollIntoView({block:'center'});pick(e.dataset.pick,0)}"); await see('内訳から触る')
                    await q.evaluate("pick(null);$('#body').scrollTop=0")
                    await q.evaluate("S.open='*log';render()") ; await see('変えた記録'); await q.evaluate("pick(null)")
                    for v in ('list','set'): await q.click(f'[data-view="{v}"]'); await see(v)
                    await q.click('[data-view="main"]')
                chk(f'{w} {big} エラー',not q.er,q.er[:2]); await q.context.close()
        # 2. 約束ごと: どのアプリのどの値でも、先に見せても中身は変わらず、決めれば変わり、戻せば元どおり
        q=await pg(1280,760)
        for a in ('pan','map','book','cost','form'):
            r=await q.evaluate("""a=>{S.app=a;S.view='main';pick(null);const o=[],Q=()=>J(now());let n=0;const ids=['*',...A().things(now()).map(t=>t.id)];
             for(const id of ids){const t=thing(now(),id);if(id!='*'&&!document.querySelector(['pick="'+id+'"','tap="'+id+'"'].map(x=>'#in [data-'+x+']').join(','))&&!document.querySelector(`#in [data-opt^="${id}|"],#in [data-in^="${id}|"]`))o.push('主役から触れない '+id);
              for(const v of t.vals.filter(v=>!v.ro&&v.opts))for(let i=0;i<v.opts.length;i++){n++;const key=id+'|'+v.k,b=Q(),op=V(now(),key).opts[i],w=op.t;preview('x'+i,op.set);if(Q()!=b)o.push('先に見せて変わった '+key);if(w!=v.v&&J(shown())==b&&!v.num)o.push('先に見えない '+key+i);S.pv=null;const c0=hist().cur;put(key,op);const g=thing(now(),id).vals.find(x=>x.k==v.k);if(g&&g.v!=w)o.push('決めた値と違う '+key+' '+g.v+'≠'+w);if(hist().cur>c0)go(c0);if(Q()!=b)o.push('戻らない '+key)}
              for(const c of t.acts||[]){if(!c.set)continue;n++;const b=Q(),c0=hist().cur;change(c.set,c.said);if(Q()==b)o.push('変わらない '+c.name);go(c0);if(Q()!=b)o.push('戻らない '+c.name)}}
             return [n,o]}""",a); chk(f'{a} の約束ごと {r[0]} 件',not r[1],r[1][:4]); print(' ',a,r[0],'件の値とできることを、先に見せる→決める→戻す')
        # 3. 決めた後に動く先も、手元が隠さない（本棚の全部の本）
        bad=await q.evaluate("""()=>{S.app='book';S.view='main';const o=[];const E=i=>$(`#in [data-pick="${i}"]`);for(const i of BK.keys()){pick(''+i,$$(`#body [data-pick="${i}"]`).indexOf(E(i)));const c=$('#card').getBoundingClientRect();for(const k of [0,1,2]){preview('y'+k,V(now(),i+'|棚').opts[k].set);const m=E(i).getBoundingClientRect(),x=Math.max(0,Math.min(m.right,c.right)-Math.max(m.left,c.left))*Math.max(0,Math.min(m.bottom,c.bottom)-Math.max(m.top,c.top))/(m.width*m.height);if(x>.25)o.push(BK[i][0]+k+' '+x.toFixed(2))}preview(null)}pick(null);return o}"""); chk('動いた先が見える',not bad,bad[:5])
        # 4. キーボードだけ
        await q.click('[data-app="map"]'); await q.focus('#in [data-pick="ichi"]'); await q.keyboard.press('ArrowRight'); chk('矢印で、その向きの場所へ移る',await q.evaluate("document.activeElement.dataset.pick")=='cha',await q.evaluate("document.activeElement.dataset.pick")); await q.keyboard.press('ArrowLeft')
        await q.focus('#in [data-pick="ichi"]'); c0=await q.evaluate("hist().cur"); await q.keyboard.press('Enter'); chk('Enter で手元へ',await q.evaluate("!!document.activeElement.closest('#card')")); await q.focus('#card [data-opt="ichi|順番|5"]'); await q.keyboard.press('ArrowLeft'); await q.keyboard.press('Enter'); await q.keyboard.press('ArrowLeft'); await q.keyboard.press('Enter'); chk('続けて動かしても、記録は 1 つ',await q.evaluate("hist().cur")==c0+1 and await q.evaluate("now().o.indexOf('ichi')")==3); await q.keyboard.press('Escape'); chk('Esc で元の場所へ',await q.evaluate("document.activeElement.dataset.pick")=='ichi' and await q.evaluate("S.sel")==None); await q.keyboard.press('Control+z'); chk('Ctrl+Z で戻る',await q.evaluate("now().o.indexOf('ichi')")==5)
        # 5. マウス
        await q.mouse.move(640,700); b0=await q.evaluate("J(now())"); await q.hover('[data-act="*|0"]'); await q.wait_for_timeout(420); chk('先に見せる間、見出しも変わる','試し見' in await q.inner_text('.s1') and '15:10' in await q.inner_text('.s1 p')); chk('重ねると、押す前に道が変わる',await q.evaluate("!!S.pv&&J(shown())!=J(now())")); await q.mouse.move(700,700); await q.wait_for_timeout(50); chk('離れると元の姿',await q.evaluate("!S.pv"))
        r=await q.evaluate("(()=>{const c=body(document.querySelector('#in [data-pick=ichi]'));return [c.x+c.width/2,c.y+c.height/2]})()"); await q.mouse.move(*r); await q.mouse.down(); await q.mouse.move(r[0]+90,r[1]+60,steps=6); chk('引っぱる間は決まらない',await q.evaluate("J(now())")==b0 and await q.evaluate("!!S.pv")); await q.mouse.up(); await q.wait_for_timeout(100); chk('離すと決まる',await q.evaluate("hist().list[hist().cur].said")=='古本市を動かした'); await q.click('#edge [data-go]:text("戻す")'); chk('戻す',await q.evaluate("J(now())")==b0); await q.click('#edge [data-go]:text("やり直す")'); chk('やり直す',await q.evaluate("J(now())")!=b0)
        await q.click('[data-more="*log"]'); await q.hover('.dd [data-go="0"]'); await q.wait_for_timeout(120); chk('記録に重ねると、その時の姿',await q.evaluate("J(shown())==J(hist().list[0].s)&&J(now())!=J(shown())")); await q.click('.dd [data-go="1"]'); chk('押すと、その時に戻る',await q.evaluate("hist().cur")==1)
        await q.click('#in [data-pick="ichi"]'); await q.click('#in [data-pick="ichi"]'); chk('もう一度押すと閉じる',await q.evaluate("S.sel")==None); await q.click('#in [data-pick="ichi"]'); await q.mouse.click(1240,130); chk('ほかを押しても閉じる',await q.evaluate("S.sel")==None)
        await q.click('[data-app="pan"]'); c0=await q.evaluate("hist().cur")
        for i in ('melon','melon','cof'): await q.click(f'[data-tap="{i}"]')
        chk('続けて入れられる',await q.evaluate("now().n.melon")==2 and await q.evaluate("hist().cur")==c0+2); await q.click('#side [data-step="an|数|-1"]'); chk('1 回で減らせる',await q.evaluate("now().n.an")==1); await q.click('#side [data-act="*|0"]'); chk('会計する',await q.evaluate("now().done")==24 and await q.evaluate("tot(now())")==0)
        await q.click('[data-app="cost"]'); await q.click('[data-pick="1-5"]'); await q.keyboard.type('１５,０００'); chk('書く間に、合計が変わる',await q.evaluate("shown().v[1][5]")==15000 and await q.evaluate("now().v[1][5]")==12400); await q.keyboard.press('Enter'); chk('Enter で決まり、表に戻る',await q.evaluate("now().v[1][5]")==15000 and await q.evaluate("document.activeElement.dataset.pick")=='1-5'); await q.keyboard.press('ArrowUp'); await q.keyboard.press('Enter'); await q.keyboard.type('abc'); await q.keyboard.press('Enter'); chk('数字でないものは入らない',await q.evaluate("now().v[0][5]")==18000); await q.keyboard.press('Enter'); await q.keyboard.type('5'); await q.keyboard.press('Escape'); chk('Esc でやめられる',await q.evaluate("now().v[0][5]")==18000)
        await q.click('[data-app="form"]'); await q.click('#side [data-act="*|0"]'); await q.keyboard.type('山田'); await q.keyboard.press('Enter'); chk('名前が入る',await q.evaluate("now().name")=='山田'); await q.click('[data-opt="day|行く日|2"]'); await q.click('#side [data-act="*|0"]'); chk('出せる',await q.evaluate("now().sent")==1); await q.click('#edge [data-go]:text("戻す")'); chk('出したあとも戻せる',await q.evaluate("now().sent")==0 and await q.evaluate("now().name")=='山田'); chk('エラーなし',not q.er,q.er)
        # 6. 指
        q=await pg(390,760,True); await q.tap('[data-app="book"]'); await q.tap('#in [data-pick="6"]'); s=await q.context.new_cdp_session(q); l=await q.evaluate("[...document.querySelectorAll('#card [data-opt]')].map(e=>{const r=e.getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]})")
        T=lambda k,pt:s.send('Input.dispatchTouchEvent',{'type':k,'touchPoints':[{'x':pt[0],'y':pt[1]}] if pt else []})
        await T('touchStart',l[1]); await T('touchMove',[l[1][0]-20,l[1][1]]); await T('touchMove',l[0]); await q.wait_for_timeout(40); chk('指: なぞると先に見える',await q.evaluate("shown().sh[6]")==0 and await q.evaluate("now().sh[6]")==1,await q.evaluate("shown().sh[6]")); await T('touchEnd',None); await q.wait_for_timeout(80); chk('指: 離すと決まる',await q.evaluate("now().sh[6]")==0)
        await q.tap('#card [data-opt="6|棚|2"]'); chk('指: 押すだけでも決まる',await q.evaluate("now().sh[6]")==2); await q.tap('[data-app="cost"]'); await q.tap('[data-pick="2-2"]'); chk('指: 触っただけでは、キーボードを出さない',await q.evaluate("document.activeElement.nodeName")!='INPUT')
        await q.tap('[data-app="pan"]'); await q.tap('[data-tap="milk"]'); y0=await q.evaluate("document.querySelector('[data-tap=milk]').getBoundingClientRect().top")
        for _ in range(2): await q.tap('[data-tap="milk"]')
        chk('指: 続けて押しても、升目が動かない',await q.evaluate("now().n.milk")==3 and await q.evaluate("document.querySelector('[data-tap=milk]').getBoundingClientRect().top")==y0); chk('指: エラーなし',not q.er,q.er)
        # 7. 明暗の差
        c=await q.evaluate("""()=>{const L=h=>{const v=[1,3,5].map(i=>parseInt(h.substr(i,2),16)/255).map(x=>x<=.03928?x/12.92:((x+.055)/1.055)**2.4);return .2126*v[0]+.7152*v[1]+.0722*v[2]},K=(a,b)=>{const x=L(a),y=L(b);return (Math.max(x,y)+.05)/(Math.min(x,y)+.05)},o=[];for(const d of [0,1]){document.documentElement.classList.toggle('dark',!!d);const g=n=>{const v=getComputedStyle(document.documentElement).getPropertyValue(n).trim();return v.length==4?'#'+[...v.slice(1)].map(x=>x+x).join(''):v};for(const [f,b,m] of [['--ink','--bg',4.5],['--ink2','--bg',4.5],['--ink','--card',4.5],['--ink2','--card',4.5],['--acc','--card',4.5],['--on','--acc',4.5],['--acc','--tint',4.5],['--ink2','--tint',4.5],['--ink','--tint',4.5],['--bw','--band',4.5],['--b2','--band',4.5],['--ink','--side',4.5],['--ink2','--side',4.5],['--acc','--side',4.5],['--ln','--bg',3],['--ln','--card',3]])o.push([d,f,b,+K(g(f),g(b)).toFixed(2),m])}for(const k of KD)o.push([k[0],'#fff',k[1],+K('#ffffff',k[1]).toFixed(2),4.5],[k[0],k[1],'#F3F3F3',+K('#F3F3F3',k[1]).toFixed(2),4.5]);o.push(['印','#fff','#00757A',+K('#ffffff','#00757A').toFixed(2),4.5]);for(const b of BK){o.push([b[0],'#fff',b[1],+K('#ffffff',b[1]).toFixed(2),4.5])}return o}"""); low=[x for x in c if x[3]<x[4]]; chk('明暗の差',not low,low)
        await b.close(); print('通った',ok,'／だめ',ng)
asyncio.run(main())
