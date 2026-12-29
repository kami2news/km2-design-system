# 同じ用事を、KM1 で組んだもの（km1/）と KM2 で実際に押して、回数・マウスの移動・送った長さを数える。使い方: python3 vs.py
import asyncio,math,json,sys
from pathlib import Path
from playwright.async_api import async_playwright
P=Path(__file__).parent; W,H=1280,760
# --near を付けると、押す物の真ん中までではなく、端から 10 px 内側に入るまでの、いちばん短い移動を数える
NEAR='--near' in sys.argv
def near(a,r): f=lambda v,x,w: x+w/2 if w<24 else max(x+10,min(v,x+w-10)); return f(a[0],r['x'],r['width']),f(a[1],r['y'],r['height'])
class M:
    def __init__(s,q): s.q=q; s.n=0; s.d=0; s.sc=0; s.at=(W/2,H/2)
    async def go(s,sel,nth=0):
        e=s.q.locator(sel).nth(nth); await e.wait_for(state='attached',timeout=4000)
        f="()=>{let t=scrollY;for(const e of document.querySelectorAll('#slot,#body,.s2,.km1-drawer__body,.km1-tg__scroll,.km1-tgrid__scroll'))t+=e.scrollTop;return t}"; a=await s.q.evaluate(f); await e.scroll_into_view_if_needed(); await s.q.wait_for_timeout(260); s.sc+=abs(await s.q.evaluate(f)-a)
        r=await e.bounding_box()
        if NEAR: return near(s.at,r)
        return r['x']+r['width']/2,r['y']+r['height']/2
    async def c(s,sel,nth=0,times=1):
        x,y=await s.go(sel,nth); s.d+=math.dist(s.at,(x,y)); s.at=(x,y)
        for _ in range(times): await s.q.mouse.click(x,y); s.n+=1; await s.q.wait_for_timeout(60)
        await s.q.wait_for_timeout(280)
    async def xy(s,x,y): s.d+=math.dist(s.at,(x,y)); s.at=(x,y); await s.q.mouse.click(x,y); s.n+=1; await s.q.wait_for_timeout(200)
    async def sel(s,css,v):  # 開いて選ぶ欄: 開くのと選ぶので 2 回。選ぶ行までの移動は数えない（KM1 に有利な数え方）
        x,y=await s.go(css); s.d+=math.dist(s.at,(x,y)); s.at=(x,y); s.n+=2; await s.q.select_option(css,v); await s.q.wait_for_timeout(120)
    async def again(s): await s.q.mouse.click(*s.at); s.n+=1; await s.q.wait_for_timeout(340)  # 同じ所をもう一度押す
    async def t(s,x): await s.q.keyboard.type(x); await s.q.wait_for_timeout(80)
    async def k(s,x): await s.q.keyboard.press(x); await s.q.wait_for_timeout(200)
    async def drag(s,sel,dx,dy):
        x,y=await s.go(sel); s.d+=math.dist(s.at,(x,y))+math.hypot(dx,dy); await s.q.mouse.move(x,y); await s.q.mouse.down(); await s.q.mouse.move(x+dx,y+dy,steps=6); await s.q.mouse.up(); s.n+=1; s.at=(x+dx,y+dy); await s.q.wait_for_timeout(150)
btn=lambda t:f'button:has-text("{t}")'
li=lambda t:f'.km1-li:has-text("{t}") .km1-li__primary'
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(); er=[]
        async def pg(k,a):
            c=await b.new_context(viewport={'width':W,'height':H},locale='ja-JP'); q=await c.new_page(); q.on('pageerror',lambda e:er.append(f'{k} {a} {e}'))
            if k==1: await q.goto((P/'km1/km1.html').as_uri()+'#'+a)
            else: await q.goto((P/'index.html').as_uri()); await q.evaluate("a=>{document.querySelector('#demo').style.cssText='height:0;overflow:hidden;border:0';window.FAST=.05;const [x,d,i]=a.split(':');S.app=x;visit(A().screens[0].id);if(d)enter(d,i)}",a)
            await q.wait_for_timeout(500); return M(q)
        out=[]
        async def job(name,app1,f1,ok1,app2,f2,ok2):
            r=[]
            for k,a,f,ok in ((1,app1,f1,ok1),(2,app2,f2,ok2)):
                m=await pg(k,a); await f(m); await m.q.wait_for_timeout(500); good=await m.q.evaluate(ok); r.append((m.n,round(m.d),round(m.sc),bool(good))); 
                if not good: await m.q.screenshot(path=f'/tmp/ng{k}.png')
                await m.q.context.close()
            out.append((name,r)); print(name,'KM1',r[0],'KM2',r[1],flush=True)
        T="document.body.innerText"
        async def f(m): await m.c('.tiles .km1-card:has-text("メロンパン")',times=2); await m.c('.tiles .km1-card:has-text("水")'); await m.c(btn('会計する'))
        async def g(m): await m.c('[data-tap="melon"]',times=2); await m.c('[data-tap="water"]'); await m.c('#side [data-act="*|0"]')
        await job('会計: 品物を 3 つ足して、会計する','pan',f,f"{T}.includes('24 番、')",'pan',g,"now().sales.length==24")
        async def f(m): await m.c('.side .km1-li:has-text("あんパン") button')
        async def g(m): await m.c('#side [data-step="an|数|-1"]')
        await job('会計: 数を 1 つ減らす','pan',f,"document.querySelector('.band__n').textContent.includes('720')",'pan',g,"tot(now())==720")
        async def f(m): await m.c(li('ギターの弦')); await m.c('textarea')
        async def g(m): await m.c('[data-into="read|m4"]'); await m.c('[data-pen]')
        await job('メール: 1 通を開いて、返事を書き始める','mail',f,"document.activeElement.matches('textarea')",'mail',g,"document.activeElement.matches('[data-pen]')")
        async def f(m): await m.c(li('予約した本')); await m.c(li('写真、')); await m.c(li('取り寄せ'))
        async def g(m):
            await m.c('[data-into="read|m1"]')
            if not NEAR: await m.c('#lst [aria-current]')  # 真ん中まで動かす数え方では、2 通目も一覧の真ん中へ動かす
            else: await m.again()
            await m.again()
        await job('メール: 続けて 3 通を読む','mail',f,f"{T}.includes('古い時計')",'mail',g,"S.path[0].id=='m3'")
        async def f(m):
            for t in ('予約した本','写真、','取り寄せ','ギターの弦','検針日','畑の日'): await m.c(li(t))
        async def g(m):
            await m.c('[data-into="read|m1"]')
            if not NEAR: await m.c('#lst [aria-current]')
            else: await m.again()
            for _ in range(4): await m.again()
        await job('（参考）続けて 6 通を読む','mail',f,f"{T}.includes('雨の予報')",'mail',g,"S.path[0].id=='m6'")
        async def f(m): await m.c('.tiles .km1-card:has-text("メロンパン")',times=2); await m.c('.tiles .km1-card:has-text("水")'); await m.c(btn('会計する'))
        async def g(m): await m.c('[data-tap="melon"]',times=2); await m.c('[data-tap="water"]'); await m.k('Control+Enter'); m.n+=1
        await job('（参考）会計を Ctrl + Enter で決める','pan',f,f"{T}.includes('24 番、')",'pan',g,"now().sales.length==24")
        async def f(m):
            await m.c(btn('まとめて選ぶ'))
            for t in ('予約した本','取り寄せ','検針日'): await m.c(f'.km1-li:has-text("{t}")')
            await m.c('.km1-bulk button:has-text("しまう")')
        async def g(m):
            for i in ('m1','m3','m5'): await m.c(f'[data-mark="{i}"]')
            await m.c('#side [data-act="+|0"]')
        await job('メール: 3 通をまとめてしまう','mail',f,f"{T}.includes('3 通をしまいました')",'mail',g,"now().m.filter(m=>m.box=='done').length==3")
        async def f(m): await m.c('.km1-page__actions button:has-text("しまう")'); await m.q.wait_for_timeout(11000); await m.c('[data-nav="done"]'); await m.c(li('合宿の部屋割り')); await m.c(btn('とどいたに戻す'))
        async def g(m): i=await m.q.evaluate("whole(now()).acts.findIndex(a=>a.name=='しまう')"); await m.c(f'#hd [data-act="*|{i}"]'); await m.q.wait_for_timeout(1000); await m.c('[data-undo]')
        await job('メール: しまって 10 秒あとに、元へ戻す','mail',f,f"{T}.includes('とどいたに戻しました')",'mail:read:m0',g,"now().m.find(m=>m.id=='m0').box=='in'")
        async def f(m): await m.c('.km1-form input[type=text]'); await m.t('山田'); await m.c('label:has-text("1/16")'); await m.c(btn('申し込みを出す'))
        async def g(m): await m.c('#f-name'); await m.t('山田'); await m.c('#in [data-opt="day|行く日|1"]'); await m.c('#side [data-act="*|0"]'); await m.q.wait_for_function("now().sent==1",timeout=9000)
        await job('申し込み: 名前と日を入れて出す','form',f,f"{T}.includes('申し込みを出しました')",'form',g,"now().sent==1")
        async def f(m): await m.c(btn('予定を追加')); await m.c('.km1-drawer[open] input[type=text]'); await m.t('打ち合わせ'); await sel2(m)
        async def sel2(m):
            for i,v in ((0,'2'),(1,'7')):
                e=m.q.locator('.km1-drawer[open] select').nth(i); r=await e.bounding_box(); x,y=r['x']+r['width']/2,r['y']+r['height']/2; m.d+=math.dist(m.at,(x,y)); m.at=(x,y); m.n+=2; await e.select_option(v)
            await m.c('.km1-drawer[open] button:has-text("保存")')
        async def g(m): r=await m.q.locator('.kz').bounding_box(); await m.xy(r['x']+r['width']*2.5/7,r['y']+r['height']*7.5/12); await m.c('#card [data-act="@|0"]'); await m.t('打ち合わせ'); await m.k('Enter')
        await job('予定: 水曜の 15 時に、予定を足す','week',f,f"{T}.includes('予定を追加しました')&&{T}.includes('15:00〜16:00')",'week',g,"now().e.some(e=>e.t=='打ち合わせ'&&e.c==2&&e.r==7)")
        async def f(m):
            await m.c('.km1-tg__ev:has-text("歯医者")'); await m.c('.km1-dialog[open] button:has-text("編集")'); e=m.q.locator('.km1-drawer[open] select').nth(1); r=await e.bounding_box(); x,y=r['x']+r['width']/2,r['y']+r['height']/2; m.d+=math.dist(m.at,(x,y)); m.at=(x,y); m.n+=2; await e.select_option('2'); await m.c('.km1-drawer[open] button:has-text("保存")')
        async def g(m): r=await m.q.locator('.kz').bounding_box(); await m.drag('#in [data-drag="e5"]',0,r['height']/12)
        await job('予定: 歯医者を 1 時間遅らせる','week',f,f"{T}.includes('10:00〜11:00')",'week',g,"now().e.find(e=>e.id=='e5').r==2")
        async def f(m):
            await m.c('.km1-fbar button:has-text("色")')
            for t in ('藍','綿'): await m.c(f'.km1-drawer[open] .km1-fpanel__opt:has-text("{t}") label')
            await m.c('.km1-drawer[open] button:has-text("表示")'); await m.c('.km1-igrid__item:has-text("無地・藍") button'); await m.c('.km1-drawer[open] .km1-spin__btn >> nth=1',times=2); await m.c('.km1-drawer[open] button:has-text("かごに入れる")')
        async def g(m): await m.c('#side [data-opt="~|色|0"]'); await m.c('#side [data-opt="~|素材|0"]'); await m.c('#in [data-pick="f11"]'); await m.c('#card [data-step="f11|長さ|1"]',times=4)
        await job('買い物: 藍の綿に絞って、2 m 入れる','shop',f,f"{T}.includes('無地・藍を 2 m 入れました')",'shop',g,"now().n.f11==2")
        async def f(m): await m.c('.say input'); await m.t('大丈夫です'); await m.c('.say button'); await m.c('.km1-toast__action')
        async def g(m): await m.c('[data-pen]'); await m.t('大丈夫です'); await m.c('[data-sendpen]'); await m.q.wait_for_timeout(300); await m.c('.ms [data-undo]')
        await job('話す: 送った言葉を、すぐ取り消す','talk-hara',f,f"!{T}.includes('大丈夫です')",'talk:room:hara',g,"!now().r.find(r=>r.id=='hara').m.some(m=>m.t=='大丈夫です')")
        # 開いたときに、送らずに見える数と、主役の広さ
        see={}
        for w,h in ((1280,760),(390,844)):
            for a,s1,s2 in (('pan','.tiles .km1-card','#in .ti'),('mail','.km1-li','#in .kr'),('shop','.km1-igrid__item','#in .kt'),('talk-hara','.km1-msg','#in .ms')):
                for k,s in ((1,s1),(2,s2)):
                    c=await b.new_context(viewport={'width':w,'height':h},is_mobile=w<900,has_touch=w<900); q=await c.new_page(); a2=a.replace('talk-hara','talk:room:hara')
                    if k==1: await q.goto((P/'km1/km1.html').as_uri()+'#'+a)
                    else: await q.goto((P/'index.html').as_uri()); await q.evaluate("a=>{document.querySelector('#demo').style.cssText='height:0;overflow:hidden;border:0';const [x,d,i]=a.split(':');S.app=x;visit(A().screens[0].id);if(d)enter(d,i)}",a2)
                    await q.wait_for_timeout(500); see[f'{w} {a} KM{k}']=await q.evaluate("""s=>[...document.querySelectorAll(s)].filter(e=>{const r=e.getBoundingClientRect(),x=r.left+r.width/2;if(!r.height||r.top<0||r.bottom>innerHeight)return 0;const t=document.elementFromPoint(x,r.bottom-4),u=document.elementFromPoint(x,r.top+4);return t&&e.contains(t)&&u&&e.contains(u)}).length""",s); await c.close()
        print(json.dumps(see,ensure_ascii=False)); print('エラー',er)
        await b.close(); Path('/tmp/vs.json').write_text(json.dumps([out,see],ensure_ascii=False))
asyncio.run(main())
