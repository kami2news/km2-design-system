# はめやすさの確かめ: 見本に無い 8 つ（fit.js）と、型だけの画面を、全部の幅で見る。土台だけでも動くことと、書く量も数える
import asyncio,re,sys
import test as T
from test import chk,LOOK,HELP,U,exe,async_playwright
from pathlib import Path
P=Path(__file__).parent; R=lambda f:(P/f).read_text(encoding='utf-8')
NEW=['todo','people','sky','news','poll','class','shelf','help']; OLD=['home','week','duty','seat','gate','k_list','k_read','k_form','k_grid','k_board','k_talk']
W=[(320,640,True),(390,760,True),(600,900,True),(820,1100,True),(1024,768,False),(1280,760,False),(1920,1000,False)]
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'])
        for w,h,t in [] if '--ops' in sys.argv else W:
            for big in 'nb':
                c=await b.new_context(viewport={'width':w,'height':h},has_touch=t,is_mobile=t,locale='ja-JP',reduced_motion='reduce'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e)+(e.stack or '')[:200])); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.evaluate(HELP); await q.add_script_tag(content=R('fit.js')); await q.evaluate("document.fonts.ready"); ev=q.evaluate
                await ev(f"()=>{{set.size='{big}';window.FAST=.05;render()}}")
                for a in NEW+OLD:
                    async def see(n): await q.wait_for_timeout(10); r=await ev(LOOK,t); chk(f'{w} {big} {a} {n}',not r,r[:3])
                    await ev("a=>show1(a)",a); await see('はじめ')
                    if a!='gate':
                        for s in await ev("[...A().screens.map(x=>x.id),...(A().list===false?[]:['list']),'set']"): await ev("s=>visit(s)",s); await see(s)
                        await ev("visit(A().screens[0].id)"); await ev("openFind()"); await q.keyboard.type('の'); await see('探した'); await ev("S.q='';pick(null)")
                    for i in await ev("[...new Set([...document.querySelectorAll('#in [data-pick]')].map(e=>e.dataset.pick))].slice(0,7)"):
                        await ev("i=>{document.querySelector(`#in [data-pick=\"${i}\"]`).scrollIntoView({block:'center',inline:'center'});pick(i)}",i); await see('触る '+i)
                    await ev("pick(null)")
                    for d in await ev("[...document.querySelectorAll('#in [data-into]')].slice(0,2).map(e=>e.dataset.into)"):
                        await ev("d=>enter(...d.split('|'))",d); await see('開く '+d); await ev("S.pane[pkey()]='full';render()"); await see('主役だけ '+d); await ev("S.pane={};leave()")
                    for m in ('line','full'): await ev("m=>{S.pane[pkey()]=m;render()}",m); await see('面 '+m)
                    await ev("S.pane={};render()")
                chk(f'{w} {big} エラー',not q.er,q.er[:2]); await c.close()
        # 約束ごと: 新しい 8 つでも、試し見・戻す・まとめて直すが、書かなくても付いている
        c=await b.new_context(viewport={'width':1280,'height':760}); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e))); await q.goto(U); await q.evaluate(HELP); await q.add_script_tag(content=R('fit.js')); ev=q.evaluate; await ev("window.FAST=.05")
        await ev("show1('todo')"); await q.click('#side [data-act="*|0"]'); chk('やること: 足すと、そのまま名前を書ける',await ev("document.activeElement.matches('#card [data-ask]')")); await q.keyboard.type('窓をふく'); await q.keyboard.press('Enter'); chk('やること: 名前が入る',await ev("now().t.some(x=>x.t=='窓をふく')")); await ev("pick(null)")
        c0=await ev("hist().cur"); await ev("['t0','t1','t2'].forEach(i=>mark1(i))"); await q.click('#side [data-act="+|0"]'); chk('やること: 3 つまとめて済ませて、記録は 1 つ',await ev("now().t.filter(x=>x.ok).length")==3 and await ev("hist().cur")==c0+1); await q.click('[data-undo]'); chk('やること: 1 回で戻る',await ev("now().t.filter(x=>x.ok).length")==0)
        await ev("show1('people')"); await q.click('[data-into="one|p2"]'); await q.click('#hd [data-act="*|0"]'); chk('連絡先: 消すと、一覧へ戻る',await ev("S.path.length")==0 and await ev("now().p.length")==4); await q.click('[data-undo]'); chk('連絡先: 戻すと、その人へ戻る',await ev("now().p.length")==5 and await ev("S.path.length")==1)
        await ev("show1('class')"); r=await ev("(()=>{const b=$('.kz').getBoundingClientRect();return [b.left+b.width*.5,b.top+b.height*.9]})()"); await q.mouse.click(*r); await q.click('#card [data-act="@|0"]'); chk('時間割: 空いた所に足せる',await ev("now().c.some(x=>x.c==2&&x.r==4)")); await ev("pick(null)"); r=await ev("(()=>{const b=$('#in [data-drag=c0]').getBoundingClientRect(),z=$('.kz').getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2,z.width/5,z.height/5]})()"); await q.mouse.move(r[0],r[1]); await q.mouse.down(); await q.mouse.move(r[0]+r[2],r[1]+r[3],steps=5); await q.mouse.up(); chk('時間割: 引いて動かせる',await ev("(x=>[x.c,x.r].join())(now().c.find(x=>x.id=='c0'))")=='1,1')
        await ev("show1('help')"); await q.fill('[data-pen]','鍵が開きません'); await q.click('[data-sendpen]'); chk('問い合わせ: 送れる','鍵が開きません' in await q.inner_text('.tk')); await ev("show1('news')"); await q.click('[data-opt="~|種類|1"]'); chk('知らせ: 絞れる',await ev("things(now()).length")==1); chk('エラーなし',not q.er,q.er)
        # 広い画面では、一覧を隣に残す。続けて次を押せて、狭ければ残さない
        await ev("show1('mail')"); await q.click('#in [data-into="read|m1"]'); chk('隣に、もとの一覧が残る',await q.is_visible('#lst') and await ev("$('#lst [aria-current]').dataset.into")=='read|m1' and 'ご予約' in await q.inner_text('#in')); await q.click('#lst [data-into="read|m3"]'); chk('戻らずに、次を開ける',await ev("S.path.length")==1 and '古い時計' in await q.inner_text('#in')); await q.keyboard.press('ArrowDown'); chk('矢印でも、次へ進める',await ev("S.path[0].id")=='m4' and await ev("document.activeElement.dataset.into")=='read|m4'); chk('隣の一覧では、まとめて選ぶ四角を出さない',await q.locator('#lst .ck').count()==0); await q.click('[data-leave]'); chk('閉じると、広い一覧に戻る',await ev("S.path.length")==0 and not await q.is_visible('#lst') and await ev("document.activeElement.dataset.into")=='read|m4')
        await ev("show1('shop')"); await ev("enter('cloth','f0')"); chk('絵の並びでは、隣に残さない',not await q.is_visible('#lst')); await q.set_viewport_size({'width':1024,'height':760}); await ev("show1('mail')"); await ev("enter('read','m1')"); chk('狭い画面では、隣に残さない',not await q.is_visible('#lst')); await q.set_viewport_size({'width':1280,'height':760}); await ev("render()"); chk('広げると、隣に出る',await q.is_visible('#lst'))
        # 開いても、まわりは動かない。左の面・一覧の左端・押した行は、同じ場所に残る
        for a,ids in (('mail',['m0','m1','m2','m3','m4','m5','m6']),('talk',['lib','hara','kakari'])):
            for i in ids:
                await ev("a=>{visit(A().screens[0].id);show1(a)}",a); r=await ev("i=>{const e=[...document.querySelectorAll('#in [data-into]')].find(e=>e.dataset.into.endsWith('|'+i)).getBoundingClientRect(),h=document.querySelector('.s1 h1').getBoundingClientRect();return [e.x+e.width/2.6,e.y+e.height/2,h.x,h.y]}",i); x=min(r[0],660); await q.mouse.move(x,r[1]); await q.mouse.click(x,r[1]); await q.wait_for_timeout(30)
                chk(f'{a} {i}: 押した行は、押した所の下に残る',await ev("([x,y,i])=>{const e=document.elementFromPoint(x,y).closest('.kr');return !!e&&e.dataset.k==i}",[x,r[1],i])); chk(f'{a} {i}: 左の面は動かない',await ev("([x,y])=>{const h=document.querySelector('.s1 h1').getBoundingClientRect();return Math.abs(h.x-x)<1&&Math.abs(h.y-y)<1&&S.path.length==1}",r[2:]))
        await ev("show1('mail')"); await q.click('#in [data-into="read|m0"]'); chk('題名は、本文のすぐ上に出る',await ev("(()=>{const h=$('#hd h1').getBoundingClientRect(),b=$('#in .ka p').getBoundingClientRect();return Math.abs(h.x-b.x)<2&&h.bottom<b.top})()") and '返事まち' in await q.inner_text('.s1'))
        await q.hover('#hd [data-opt="*|あとで|0"]'); await q.wait_for_timeout(200); await q.mouse.move(*(await ev("(()=>{const r=$('#hd [data-opt=\"*|あとで|0\"]').getBoundingClientRect();return [r.x+9,r.y+9]})()"))); await q.wait_for_timeout(200)
        chk('画面から出ていく操作も、重ねて試せる',await ev("!!S.pv") and await q.is_visible('#hd [data-opt="*|あとで|0"]') and '2 通' in await q.inner_text('.s1 h1') and '部屋割り' in await q.inner_text('#in')); await q.mouse.move(1000,500); await q.wait_for_timeout(120)
        await q.click('#side [data-opt="~|だれから|1"]'); chk('開いたまま、左の面で絞れる',await ev("S.path.length")==1 and await q.locator('#lst .kr').count()==2 and '部屋割り' in await q.inner_text('#hd')); await q.click('#side [data-opt="~|だれから|1"]')
        await q.click('#side [data-act="*|0"]'); chk('「返事を書く」を押すと、そのまま書ける',await ev("S.path.length==1&&S.path[0].id=='m4'&&document.activeElement.matches('[data-pen]')")); await q.click('#hd [data-leave]'); y0=await ev("$('#in [data-into=\"read|m5\"]').getBoundingClientRect().top"); await q.click('#in [data-into="read|m5"]'); await q.click('#hd [data-leave]'); chk('閉じると、前と同じ所に戻る',abs(await ev("$('#in [data-into=\"read|m5\"]').getBoundingClientRect().top")-y0)<1)
        await q.click('#in [data-into="read|m1"]'); await q.click('#hd [data-act="*|0"]'); chk('しまうと、数が減って一覧に戻る',await ev("S.path.length")==0 and await ev("now().m.find(m=>m.id=='m1').box")=='done'); await q.click('[data-undo]'); chk('戻すと、開いた形に戻る',await q.is_visible('#hd') and await ev("S.path[0].id")=='m1'); await ev("leave()")
        # 開いている行をもう一度押すと次へ。一覧の側が流れて、手は動かさなくてよい
        for a,ids in (('mail',['m0','m1','m2','m3','m4','m5','m6']),('talk',['lib','hara','kakari'])):
            await ev("a=>{visit(A().screens[0].id);show1(a)}",a); r=await ev("i=>{const e=[...document.querySelectorAll('#in [data-into]')].find(e=>e.dataset.into.endsWith('|'+i)).getBoundingClientRect();return [Math.min(e.x+200,600),e.y+e.height/2]}",ids[0]); await q.mouse.move(*r)
            for i in ids: await q.mouse.click(*r); await q.wait_for_timeout(30); chk(f'{a}: 同じ所を押して {i} へ進む',await ev("([x,y,i])=>S.path[0].id==i&&document.elementFromPoint(x,y).closest('.kr').dataset.k==i",[*r,i]),await ev("S.path[0].id"))
        await ev("show1('mail')"); await q.dblclick('#in [data-into="read|m1"]',position={'x':90,'y':20}); chk('2 回続けて押しても、行き過ぎない',await ev("S.path[0].id")=='m1'); chk('次へ、と書いてある','次へ' in await q.inner_text('#lst [aria-current]'));
        # 次に押す所は、どのアプリでも Ctrl + Enter で押せる。戻せないことの確かめだけは、キーで決めない
        await ev("show1('pan')"); n0=await ev("now().sales.length"); await q.keyboard.press('Control+Enter'); chk('会計: キーで会計できる',await ev("now().sales.length")==n0+1)
        await ev("show1('form')"); await q.keyboard.press('Control+Enter'); chk('申し込み: キーで次の欄へ移る',await ev("document.activeElement.id")=='f-name'); await q.keyboard.type('山田'); await q.keyboard.press('Control+Enter'); chk('申し込み: 書いてから、続けて次の欄へ',await ev("now().name")=='山田' and await ev("!!document.activeElement.closest('[data-k=day]')"))
        await ev("show1('shop');visit('cart')"); await q.keyboard.press('Control+Enter'); chk('注文: 確かめが出る',await q.is_visible('.blk [data-yes]')); await q.keyboard.press('Control+Enter'); chk('注文: 戻せないことは、キーでは決めない',await ev("now().no")==0 and await ev("S.jobs.length")==0); await ev("S.ask=null;render()")
        # 送った言葉のすぐ横にも、取り消すが出る。ほかのことをすると消えて、帯の「戻す」は残る
        await ev("show1('talk:room:hara')"); await q.fill('[data-pen]','あとで行きます'); await q.click('[data-sendpen]'); await q.wait_for_timeout(300); chk('取り消すが、言葉の横に出る',await q.locator('.ms [data-undo]').count()==1); await q.click('.ms [data-undo]'); chk('1 回で取り消せる','あとで行きます' not in await q.inner_text('.tk') and await q.locator('.ms [data-undo]').count()==0)
        # ます目: 足すボタンがいつも見える。引かなくても、曜日と時刻を直せる
        await ev("show1('week')"); n0=await ev("now().e.length"); await q.click('#side [data-act="*|0"]'); chk('予定を足すと、空いた所に入って名前を書ける',await ev("now().e.length")==n0+1 and await ev("document.activeElement.matches('#card [data-ask]')") and await ev("(l=>{const n=l[l.length-1];return !l.some(x=>x!=n&&x.c==n.c&&x.r<n.r+n.l&&n.r<x.r+x.l)})(now().e)")); await ev("pick('e5')"); await q.click('#card [data-opt="e5|曜日|2"]'); await q.click('#card [data-step="e5|時刻|1"]'); chk('引かなくても動かせる',await ev("(e=>[e.c,e.r].join())(now().e.find(e=>e.id=='e5'))")=='2,2'); await ev("pick(null)"); chk('枠に時刻が出る','14:00〜17:00' in await q.inner_text('#in [data-k="e2"]'))
        # アプリの名前が出て、行き先は主役の左端からはじまる
        for a,n in (('pan','パン屋の会計'),('mail','メール'),('week','予定'),('form','冬の合宿')):
            await ev("a=>show1(a)",a); chk(f'{a}: アプリの名前が出る',n==await q.inner_text('.nm0')); chk(f'{a}: 行き先と主役の左端がそろう',abs(await ev("$('nav button .ic').getBoundingClientRect().x-($('#slot').getBoundingClientRect().x+28)"))<=2)
        await ev("show1('mail')"); chk('まだ読んでいないことが、読み上げでも分かる','まだ見ていない' in await ev("$('#in .kr.un .km').textContent"))
        # 同じ名前の行が 2 つあっても、画面を替えたときに消し残らない
        await ev("show1('k_list')"); await ev("show1('mail')"); chk('消し残りがない',await q.locator('#side .rw').count()==0)
        # 土台だけ（部品と型を入れない）でも、行き先・いまの状態・次に押す所・戻す・待つ・確かめが動く
        h=(P/'shell.html').read_text(encoding='utf-8'); h=re.sub(r'<header id="demo".*?</header>','',h,flags=re.S)
        app="""APPS.one={title:'電気',first:()=>({on:0,lv:'中'}),load:net('つないでいます'),screens:[{id:'main',name:'部屋',icon:'home',draw:s=>`<div style="padding:40px">${s.on?'ついています':'消えています'}</div>`,things:()=>[],whole:s=>({name:s.on?'ついています':'消えています',sub:'居間の明かり',vals:[one('明るさ',s.lv,['弱','中','強'],(x,t)=>{x.lv=t})],acts:[{name:s.on?'消す':'つける',said:s.on?'消した':'つけた',set:x=>{x.on=!x.on}},{name:'ぜんぶ消す',check:{q:'家じゅうの明かりを消しますか',facts:[['部屋','6 つ']],yes:'消す'},said:'ぜんぶ消した',set:x=>{x.on=0}}]})}]};start('one');"""
        h=h.replace('/*CSS*/',R('km2.css')).replace('/*JS*/',R('icons.js')+R('km2.js')+next(l for l in R('data.js').split('\n') if l.startswith('const net='))+"\nconst one=(k,v,l,set)=>({k,v,opts:l.map(t=>({t,set:x=>set(x,t)}))});"+app); (P/'_base.html').write_text(h,encoding='utf-8')
        for w,hh,t in ((1280,760,False),(390,760,True)):
            c=await b.new_context(viewport={'width':w,'height':hh},has_touch=t,is_mobile=t); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e)+(e.stack or '')[:200])); await q.goto((P/'_base.html').as_uri()); await q.wait_for_timeout(200); ev=q.evaluate
            await q.click('[data-act="*|0"]'); n=f'土台だけ {w}: '; chk(n+'次に押す所が動く','ついています' in await q.inner_text('.s1')); await q.click('[data-opt="*|明るさ|2"]'); chk(n+'値を変えられる',await ev("now().lv")=='強'); await q.click('[data-undo]'); chk(n+'戻せる',await ev("now().lv")=='中'); await q.click('[data-act="*|1"]'); chk(n+'確かめが出る','消しますか' in await q.inner_text('#side')); await q.click('[data-yes]'); chk(n+'決まる',await ev("!now().on")); await ev("visit('set')"); chk(n+'設定が開く',len(await q.inner_text('#in'))>40); await ev("visit('main');window.FAST=.05;setNet('off');load(A().load)"); await q.wait_for_function("wait0()&&wait0().kind=='fail'",timeout=5000); chk(n+'開けないときの画面が出る','もう一度' in await q.inner_text('#in')); chk(n+'エラーなし',not q.er,q.er[:2])
        await b.close(); (P/'_base.html').unlink(missing_ok=True)
    # 書く量（見本の中身のデータは data.js、ここは画面の書き方だけ）
    size=lambda f:{x.split('\n',1)[0].split(' ')[0].strip('＝=:'):len(x.split('\n',1)[1].strip()) for x in re.split(r'^//@ ',R(f),flags=re.M)[1:]}
    print('書く量（字）', {**size('samples.js')}); print('見本に無い 8 つ', size('fit.js')); css=sum('css' in l or 'style=' in l for l in R('fit.js').split('\n')[1:]); chk('8 つとも、見た目の指定を 1 つも書いていない',css==0,css)
    print('通った',T.ok,'／だめ',T.ng)
if __name__=='__main__': asyncio.run(main())
