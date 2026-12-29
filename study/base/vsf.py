# 同じ用事を、見本（index.html）と Flutter 版で実際に押して、回数とマウスの移動を比べる。使い方: python3 vsf.py <flutter の web を置いたアドレス>
import asyncio,math,sys
from pathlib import Path
from playwright.async_api import async_playwright
P=Path(__file__).parent; URL=sys.argv[1]
class M:
    def __init__(s,q,fl): s.q=q; s.fl=fl; s.n=0; s.d=0; s.at=(640,380)
    async def box(s,sel,nth=0):
        if not s.fl: e=s.q.locator(sel).nth(nth); await e.wait_for(state='attached',timeout=4000); await e.scroll_into_view_if_needed(); return await e.bounding_box()
        for _ in range(40):
            r=await s.q.evaluate('''([t,n])=>{const l=[...document.querySelector('flt-semantics-host').querySelectorAll('*')].filter(e=>{const a=e.getAttribute('aria-label')||(e.children.length?'':e.textContent);return t.startsWith('^')?a.startsWith(t.slice(1)):a==t}).map(e=>e.getBoundingClientRect()).filter(r=>r.width&&r.height);const r=l[n];return r?{x:r.x,y:r.y,width:r.width,height:r.height}:null}''',[sel,nth])
            if r: return r
            await s.q.wait_for_timeout(100)
        raise Exception('見つからない: '+sel)
    async def c(s,sel,nth=0,times=1):
        r=await s.box(sel,nth); x,y=r['x']+r['width']/2,r['y']+r['height']/2; s.d+=math.dist(s.at,(x,y)); s.at=(x,y); await s.q.mouse.move(x,y,steps=3)
        for _ in range(times): await s.q.mouse.click(x,y); s.n+=1; await s.q.wait_for_timeout(120)
        await s.q.wait_for_timeout(420)
    async def again(s): await s.q.mouse.click(*s.at); s.n+=1; await s.q.wait_for_timeout(440)
    async def t(s,x): await s.q.keyboard.type(x); await s.q.wait_for_timeout(200)
    async def k(s,x): await s.q.keyboard.press(x); s.n+=1; await s.q.wait_for_timeout(300)
    async def has(s,t): return await s.q.evaluate("t=>[...document.querySelector('flt-semantics-host').querySelectorAll('*')].some(e=>((e.getAttribute('aria-label')||'')+(e.children.length?'':e.textContent)).includes(t))",t)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(args=['--use-gl=swiftshader','--enable-unsafe-swiftshader']); er=[]; tot=[[0,0],[0,0]]; bad=0
        async def pg(fl,a):
            c=await b.new_context(viewport={'width':1280,'height':760},locale='ja-JP'); q=await c.new_page(); q.on('pageerror',lambda e:er.append(f'{fl} {a} {e}'))
            if fl: await q.goto(f'{URL}#{a}'); await q.locator('flt-semantics').first.wait_for(state='attached',timeout=60000); await q.wait_for_timeout(900)
            else: await q.goto((P/'index.html').as_uri()); await q.evaluate("a=>{document.querySelector('#demo').style.cssText='height:0;overflow:hidden;border:0';window.FAST=.05;const [x,d,i]=a.split(':');S.app=x;visit(A().screens[0].id);if(d)enter(d,i)}",a); await q.wait_for_timeout(500)
            return M(q,fl)
        async def job(name,app,f,ok,g,has):
            nonlocal bad
            m=await pg(0,app); await f(m); await m.q.wait_for_timeout(400); r0=bool(await m.q.evaluate(ok)); a=(m.n,round(m.d)); await m.q.context.close()
            m=await pg(1,app); await g(m); await m.q.wait_for_timeout(400); r1=True
            for t in has: r1=r1 and (await m.has(t) if not t.startswith('!') else not await m.has(t[1:]))
            if not r1: await m.q.screenshot(path=f'/tmp/vsf{bad}.png')
            z=(m.n,round(m.d)); await m.q.context.close(); bad+=(not r0)+(not r1)
            for i,v in enumerate((a,z)): tot[i][0]+=v[0]; tot[i][1]+=v[1]
            print(name,'見本',a,'Flutter',z,'' if r0 and r1 else f'だめ {r0} {r1}',flush=True)
        async def f(m): await m.c('[data-tap="melon"]',times=2); await m.c('[data-tap="water"]'); await m.c('#side [data-act="*|0"]')
        async def g(m): await m.c('^メロンパン',times=2); await m.c('^水、'); await m.c('会計する')
        await job('会計: 品物を 3 つ足して、会計する','pan',f,"now().sales.length==24",g,['合計 0 円'])
        async def f(m): await m.c('[data-tap="melon"]',times=2); await m.c('[data-tap="water"]'); await m.q.keyboard.press('Control+Enter'); m.n+=1; await m.q.wait_for_timeout(300)
        async def g(m): await m.c('^メロンパン',times=2); await m.c('^水、'); await m.k('Control+Enter')
        await job('会計: Ctrl + Enter で決める','pan',f,"now().sales.length==24",g,['合計 0 円'])
        async def f(m): await m.c('#side [data-step="an|数|-1"]')
        async def g(m): await m.c('あんパンの数を減らす')
        await job('会計: 数を 1 つ減らす','pan',f,"tot(now())==720",g,['合計 720 円'])
        async def f(m): await m.c('[data-into="read|m4"]'); await m.c('[data-pen]'); await m.t('教えます')
        async def g(m): await m.c('^石井、'); await m.c('石井さんへ返事を書く'); await m.t('教えます'); 
        await job('メール: 開いて、返事を書き始める','mail',f,"document.activeElement.value=='教えます'",g,['ギターの弦、どれを買った？'])
        async def f(m): await m.c('[data-into="read|m1"]'); await m.c('#lst [aria-current]'); await m.again()
        async def g(m): await m.c('^まだ見ていない、丸川図書室'); await m.c('^丸川図書室'); await m.again()
        await job('メール: 続けて 3 通を読む','mail',f,"S.path[0].id=='m3'",g,['取り寄せの本について'])
        async def f(m):
            for i in ('m1','m3','m5'): await m.c(f'[data-mark="{i}"]')
            await m.c('#side [data-act="+|0"]')
        async def g(m):
            for i in ('丸川図書室','丸川駅前書店','水道課'): await m.c(i+'を選ぶ')
            await m.c('しまう')
        await job('メール: 3 通をまとめてしまう','mail',f,"now().m.filter(m=>m.box=='done').length==3",g,['3 通をしまった状態にした'])
        async def f(m): await m.c('#f-name'); await m.t('山田'); await m.c('#in [data-opt="day|行く日|1"]'); await m.c('#side [data-act="*|0"]'); await m.q.wait_for_function("now().sent==1",timeout=9000)
        async def g(m): await m.c('名前'); await m.t('山田'); await m.c('1/16（土）'); await m.c('この内容で出す'); await m.q.wait_for_timeout(6500)
        await job('申し込み: 名前と日を入れて出す','form',f,"now().sent==1",g,['出しました'])
        async def f(m): await m.c('#side [data-opt="~|色|0"]'); await m.c('#side [data-opt="~|素材|0"]'); await m.c('#in [data-pick="f11"]'); await m.c('#card [data-step="f11|長さ|1"]',times=4)
        async def g(m): await m.c('^藍'); await m.c('^綿'); await m.c('^無地・藍'); await m.c('長さを増やす',times=4)
        await job('買い物: 藍の綿に絞って、2 m 入れる','shop',f,"now().n.f11==2",g,['無地・藍を 2 m にした'])
        print('合計 見本',tot[0],'Flutter',tot[1],'だめ',bad,er[:5]); await b.close()
asyncio.run(main())
