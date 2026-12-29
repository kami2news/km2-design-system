# 土台を変えずに、見本に無い形のアプリ（probe.js）を足して、動きと速さを確かめる
import asyncio,glob,os
from pathlib import Path
os.chdir(Path(__file__).parent)
from playwright.async_api import async_playwright
exe=(glob.glob('/opt/pw-browsers/chromium-*/chrome-linux*/chrome')+glob.glob('/root/.cache/ms-playwright/chromium-*/chrome-linux*/chrome')+[None])[0]
P=open('probe.js',encoding='utf-8').read(); ok=ng=0
def chk(n,c,d=''):
    global ok,ng
    if c: ok+=1
    else: ng+=1; print('×',n,d)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'])
        async def pg(w,h,t=False,n=60):
            c=await b.new_context(viewport={'width':w,'height':h},has_touch=t,is_mobile=t); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(Path('index.html').resolve().as_uri()); await q.wait_for_function("document.documentElement.dataset.ok"); await q.evaluate(f"window.N={n}"); await q.add_script_tag(content=P); return q
        for w,h,t in ((1280,760,False),(390,760,True)):
            T=f'{w} '; q=await pg(w,h,t); ev=q.evaluate; await ev("window.FAST=.1;ap('memo')"); 
            await q.click('#in [data-pick="b1"]'); await q.click('#card [data-act="b1|0"]'); await q.click('#in [data-pick="m2"]'); await q.click('#card [data-act="m2|0"]'); chk(T+'3 段まで進める',await ev("S.path.length")==2 and '箱の中' in await q.inner_text('[data-leave]'))
            await q.click('textarea'); await q.keyboard.press('Control+End'); await q.keyboard.press('Enter'); await q.keyboard.type('定規も'); chk(T+'長い文は、Enter で行が変わる',(await q.input_value('textarea')).endswith('\n定規も')); await q.keyboard.press('/'); chk(T+'書く間は「/」で探す画面にならない',await ev("S.open")==None); await q.keyboard.press('Control+Enter'); chk(T+'決まる',await ev("now().m[1].t")=='来週の持ち物\n白衣と、ものさし。\n定規も/',await ev("now().m[1].t")); chk(T+'消すは、濃いボタンにしない',await ev("$$('#side .go').length")==0); 
            await ev("document.activeElement.blur()"); await q.click('#side [data-act="*|0"]'); chk(T+'消すと、手前の箱へ戻る',await ev("S.path.length")==1 and await ev("now().m.length")==2 and not await ev("!!$('.st0')"),await ev("S.path.length")); await q.click('[data-undo]'); chk(T+'戻すと、消したメモの画面へ戻る',await ev("now().m.length")==3 and await ev("S.path.length")==2,await ev("S.path.length")); await q.click('[data-leave]'); await q.click('[data-leave]'); chk(T+'1 段ずつ戻る',await ev("S.path.length")==0)
            await q.click('#in [data-pick="b2"]'); await q.click('#card [data-act="b2|0"]'); await q.click('#side [data-act="*|0"]'); chk(T+'足せる',await ev("things(now()).length")==2); await ev("S.net='off'"); await q.click('#in [data-pick="m3"]'); await q.click('#card [data-act="m3|0"]'); await q.wait_for_function("wait0()&&wait0().kind=='fail'"); chk(T+'初めて開くものに、前の中身は勧めない',await q.locator('[data-cache]').count()==0); chk(T+'開けない時も、手前へ戻れる',await q.locator('[data-leave]').is_visible()); await ev("S.net='ok'"); await q.click('[data-reload]'); await q.wait_for_function("!wait0()"); chk(T+'もう一度で読める',await q.input_value('textarea')=='パン\n牛乳')
            await ev("undo()"); chk(T+'戻しても、読みこんだものは消えない',not await ev("now().m.find(m=>m.id=='m3').far"))
            await ev("ap('photo')"); await q.click('#in [data-pick="p3"]'); await q.click('#card [data-act="p3|0"]'); chk(T+'初めから主役だけで開ける',await ev("$('#edge').offsetHeight")==0); chk(T+'主役だけなら、いっぱいに描く',await ev("$('#in').firstElementChild.offsetHeight")==await ev("$('#body').clientHeight"),await ev("[$('#in').firstElementChild.offsetHeight,$('#body').clientHeight]")); await q.click('#unfull [data-act="*|1"]'); chk(T+'見ている写真を消すと、並びへ戻る',await ev("S.path.length")==0 and await ev("now().p.length")==59 and await ev("$('#edge').offsetHeight")>0)
            await ev("ap('bus')"); await ev("put('*|行き先',V(now(),'*|行き先').opts[1])"); await ev("arrive('bus',s=>{s.n[0]--},'1 分たった')"); chk(T+'外から届いた変化が出る','あと 2 分' in await q.inner_text('.s1')); await ev("undo()"); chk(T+'戻しても、外から届いた分は消えない',await ev("now().to")=='駅' and await ev("now().n[0]")==2); chk(T+'エラーなし',not q.er,q.er)
        for n in (30,200,1000,3000):
            q=await pg(1280,760,False,n); await q.evaluate("ap('photo')")
            r=await q.evaluate("""()=>{const t=f=>{const L=[];for(let i=0;i<7;i++){const a=performance.now();f(i);document.body.offsetHeight;L.push(performance.now()-a)}return Math.round(L.sort((a,b)=>a-b)[3])};const o={};o['触る']=t(i=>pick('p'+i));o['先に見る']=t(i=>preview('x'+i,V(now(),S.sel+'|気に入り').opts[1].set));S.pv=null;pick(null);o['決める']=t(i=>put('p'+i+'|気に入り',V(now(),'p'+i+'|気に入り').opts[1]));o['探す']=t(i=>{S.open='*find';S.q='写真 '+i;render()});S.open=null;S.q='';o['一覧を開く']=t(i=>{S.view=i%2?'grid':'list';render()});return o}"""); print(n,'件',r,q.er[:1])
        g=sum(open(f,encoding='utf-8').read().count(x) for f in ('km2.js','km2.css') for x in ('パン','会計','地図','本棚','費用','申し込み','売上','メモ','写真')); chk('土台にアプリの言葉がない',g==0,g)
        await b.close(); print('通った',ok,'／だめ',ng)
asyncio.run(main())
