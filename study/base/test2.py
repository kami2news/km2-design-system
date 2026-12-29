# 世の中によくある形の 5 つ（world.js）で、崩れと、足したしくみの動きを確かめる。使い方: python3 test2.py
import asyncio,sys
import test as T
from test import chk,LOOK,HELP,U,exe,async_playwright
W=[(320,640,True),(390,760,True),(600,900,True),(820,1100,True),(1024,768,False),(1280,760,False),(1920,1000,False)]
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path=exe,args=['--no-sandbox'])
        async def pg(w,h,t=False,net='ok'):
            c=await b.new_context(viewport={'width':w,'height':h},has_touch=t,is_mobile=t,locale='ja-JP',reduced_motion='reduce'); q=await c.new_page(); q.er=[]; q.on('pageerror',lambda e:q.er.append(str(e)+(e.stack or '')[:300])); await q.goto(U); await q.wait_for_function("document.documentElement.dataset.ok"); await q.evaluate(HELP); await q.evaluate("document.fonts.ready;window.FAST=.08"); return q
        # 1. 幅 7 通り × 文字 2 通り × 画面と状態
        for w,h,t in W:
            for big in 'nb':
                q=await pg(w,h,t); await q.evaluate(f"()=>{{set.size='{big}';render()}}"); ev=q.evaluate; name=['']
                async def see(n):
                    await q.wait_for_timeout(12); r=await ev(LOOK,t); chk(f'{w} {big} {name[0]} {n}',not r,r[:3])
                async def do(n,js): await ev('()=>{'+js+'}'); await see(n)
                for a in ('mail','talk','music','shop','fig'):
                    name[0]=a; await q.evaluate("a=>show1(a)",a); await see('はじめ')
                    for s in await ev("A().screens.map(x=>x.id)"): await ev("s=>visit(s)",s); await see(s)
                    for v in (['list','set'] if a=='fig' else ['set']): await ev("v=>visit(v)",v); await see(v)
                    await ev("visit(A().screens[0].id)")
                    for m in ('line','full'): await ev("m=>{S.pane[pkey()]=m;render()}",m); await see('面 '+m)
                    await ev("S.pane={};render()"); await ev("openFind()"); await q.keyboard.type('の'); await see('探した'); await ev("S.q='';pick(null)")
                    if t and await ev("!!scr().sift"): await do('絞る',"S.open='*sift';render()"); await ev("pick(null)")
                    if await ev("!!scr().sift"):
                        await do('当てはまらない',"for(const x of sift(now()))turn(x.opts[x.opts.length-1].set)"); await ev("()=>{if(low())S.open='*sift';render();document.querySelector('[data-unsift]').click()}"); await ev("pick(null)"); chk(f'{w} {a} 絞りをやめる',await ev("sifted(now())")==0)
                    if await ev("!!scr().many"):
                        await do('まとめて選ぶ',"const l=things(now()).slice(0,3).map(t=>t.id);l.forEach(i=>mark1(i))"); await do('ぜんぶ選ぶ',"S.many=things(now()).map(t=>t.id);render()"); await ev("S.many=null;render()")
                    for d,i in {'mail':[('read','m0'),('read','m1')],'talk':[('room','hara'),('room','lib')],'music':[('disc','water'),('disc','arch')],'shop':[('cloth','f0'),('cloth','f5')],'fig':[]}[a]:
                        await ev("([d,i])=>enter(d,i)",[d,i]); await see(f'{d} {i}')
                        for m in ('open','line','full'): await ev("m=>{S.pane[pkey()]=m;render()}",m); await see(f'{d} {i} {m}')
                        await ev("S.pane={};leave()")
                    if a=='mail':
                        await ev("enter('read','m0')"); await do('長い返事',"S.draft[pid(S)]='一行目\\n二行目\\n三行目\\n四行目\\n五行目\\n六行目\\n七行目';render()"); await do('送る前',"sendPen()"); await do('送っている',"const x=S.jobs[0].a;drop(S.jobs[0]);Object.assign(job('pen',x,'run'),{show:1,p:{step:2,of:3,text:'返事を送っています',done:.4,left:7}});render()"); await do('送れない',"const x=S.jobs[0].a;Object.assign(job('pen',x,'fail'),{why:'インターネットにつながっていません'});render()"); await do('離れた所から',"leave()"); await ev("S.jobs=[];render()")
                        await do('続きを読んでいる',"S.tl[pid(S)]={st:'run',p:{step:1,of:2,text:'つないでいます',done:.3,left:8}};render();document.querySelector('.tail').scrollIntoView()"); await do('続きを読めない',"S.tl[pid(S)]={st:'fail',why:'インターネットにつながっていません'};render()"); await ev("S.tl={};render()")
                    if a=='talk':
                        await ev("enter('room','kakari')"); await do('言葉を触る',"const e=[...document.querySelectorAll('#in [data-pick]')].pop();pick(e.dataset.pick)"); await ev("pick(null);leave()")
                    if a=='music':
                        await ev("visit('next')")
                        for i in ('water2','bird1'): await ev("i=>pick(i)",i); await see('曲を触る '+i)
                        await ev("pick(null)")
                    if a=='shop':
                        for i in ('f0','f7','f22'): await ev("i=>{document.querySelector(`#in [data-pick=\"${i}\"]`).scrollIntoView({block:'center'});pick(i)}",i); await see('布を触る '+i)
                        await ev("pick(null);visit('cart')"); await do('注文の確かめ',"run('*',whole(now()).acts[0])"); await ev("S.ask=null;render()")
                    if a=='fig':
                        for i in await ev("things(now()).map(t=>t.id)"): await ev("i=>{document.querySelector(`#in [data-pick=\"${i}\"]`).scrollIntoView({block:'center',inline:'center'});pick(i)}",i); await see('図を触る '+i)
                        await ev("pick(null)"); await do('空いた所',"const b=document.querySelector('.fg').getBoundingClientRect(),s=document.querySelector('.fgw').getBoundingClientRect(),q=$('#slot').getBoundingClientRect(),x=s.left+s.width*.5,y=s.top+30;S.at={x:300,y:60,k:1,l:x-q.left,t:y-q.top+$('#slot').scrollTop};pick('@')"); await ev("pick(null)")
                        await do('相手を選ぶ',"run('chika',thing(now(),'chika').acts[0])"); await ev("S.aim=null;change(A().none,'空');"); await see('空')
                chk(f'{w} {big} エラー',not q.er,q.er[:2]); await q.context.close()
        # 2. 操作
        for w,h,t in ((1280,760,False),(390,760,True)):
            q=await pg(w,h,t); ev=q.evaluate; n=f'{w} '; tap=(lambda s:q.tap(s)) if t else (lambda s:q.click(s)); cur="hist().cur"
            await ev("show1('mail')"); un=await ev("INBOX.n(now())"); await tap('[data-into="read|m0"]'); chk(n+'1 回で開き、読んだことになる',await ev("S.path.length")==1 and await ev("INBOX.n(now())")==un-1)
            await q.fill('[data-pen]','1 階は石井さんで'); await tap('[data-leave]'); chk(n+'戻ると、開いた行に戻る',t or await ev("document.activeElement.dataset.into")=='read|m0'); await tap('[data-into="read|m0"]'); chk(n+'書きかけは残る',await q.input_value('[data-pen]')=='1 階は石井さんで'); await tap('[data-sendpen]'); chk(n+'送る前に、待つ',await ev("S.jobs[0].st")=='count'); await tap('#pen [data-stop]'); chk(n+'やめると、書いたものが戻る',await q.input_value('[data-pen]')=='1 階は石井さんで' and not await ev("!!mby(now(),'m0').re")); await tap('[data-sendpen]'); await q.wait_for_function("mby(now(),'m0').re",timeout=5000); await tap('[data-undo]'); chk(n+'返事は、戻せない理由が出る','届いています' in await q.inner_text('.dd')); await ev("pick(null)")
            sh=await ev("whole(now()).acts.findIndex(a=>a.name=='しまう')"); await tap(f'#side [data-act="*|{sh}"]'); chk(n+'しまうと、一覧へ戻る',await ev("S.path.length")==0 and await ev("mby(now(),'m0').box")=='done'); await tap('[data-undo]'); chk(n+'戻すと、その画面へ戻る',await ev("mby(now(),'m0').box")=='in' and await ev("S.path.length")==1); await tap('[data-leave]')
            c0=await ev(cur)
            for i in ('m1','m3','m5'): await tap(f'[data-mark="{i}"]')
            chk(n+'3 通を選んでいる','3 通を選んで' in await q.inner_text('.s1')); await tap('#side [data-act="+|0"]'); chk(n+'まとめて 1 回でしまう',await ev("now().m.filter(m=>m.box=='done').length")==3 and await ev(cur)==c0+1,await ev(cur)); await tap('[data-undo]'); chk(n+'1 回で全部戻る',await ev("now().m.filter(m=>m.box=='done').length")==0)
            for i in ('m2','m4'): await tap(f'[data-mark="{i}"]')
            await tap('[data-opt="+|あとで|1"]'); chk(n+'まとめて、あとでにする',await ev("now().m.filter(m=>m.box=='late'&&m.late=='あす').length")==2); await tap('[data-undo]')
            if t: await tap('[data-more="*sift"]')
            await tap('[data-opt="~|だれから|1"]'); chk(n+'絞れる',await ev("things(now()).every(t=>mby(now(),t.id).k=='お店')") and await ev(cur)==c0,await ev(cur)); await tap('[data-unsift]'); chk(n+'絞りをやめる',await ev("sifted(now())")==0); await ev("pick(null)")
            m0=await ev("now().m.length"); await tap('[data-mark="m1"]'); await ev("A().come()"); chk(n+'選んでいる間に届いても、選んだものは残る',await ev("S.many&&S.many[0]")=='m1' and await ev("now().m.length")==m0+1); await ev("S.many=null;render()"); await q.click('[data-tail]'); await q.wait_for_function("now().old"); chk(n+'続きを読める',await ev("now().m.length")==m0+8); chk(n+'続きを読んでも、記録は増えない',await ev(cur)==c0)
            # やりとり
            await ev("()=>{S.app='talk';visit('rooms')}"); await tap('[data-into="room|lib"]'); await q.fill('[data-pen]','海の底の地図はありますか'); await tap('[data-sendpen]'); chk(n+'送った言葉は、すぐ出る','海の底の地図はありますか' in await q.inner_text('.tk')); await q.wait_for_function("rm(now(),'lib').m.length==3&&!rm(now(),'lib').gen",timeout=6000); chk(n+'答えが少しずつ届く',await ev("tlast(rm(now(),'lib')).t.split('\\n').length")==4)
            e=await ev("(()=>{const r=low()?$('#body'):$('#slot');return r.scrollHeight-r.scrollTop-r.clientHeight})()"); chk(n+'新しい言葉まで下がっている',e<4,e); await tap('[data-undo]'); chk(n+'届いた言葉は、代わりの取り消しが出る','取り消す' in await q.inner_text('.dd')); await tap('[data-counter]'); chk(n+'取り消せる',await ev("!rm(now(),'lib').m.some(m=>!m.by)"))
            await q.fill('[data-pen]','ほかの本は'); await ev("window.FAST=.3"); await tap('[data-sendpen]'); await q.wait_for_function("rm(now(),'lib').gen&&tlast(rm(now(),'lib')).t",timeout=5000); await tap('#side [data-act="*|0"]'); await q.wait_for_timeout(700); chk(n+'答えを途中で止められる',await ev("!rm(now(),'lib').gen&&tlast(rm(now(),'lib')).t.endsWith('（ここで止めました）')")); await ev("window.FAST=.08")
            await tap('[data-leave]'); await tap('[data-into="room|kakari"]'); await ev("setNet('off')"); await q.fill('[data-pen]','名札も足します'); await tap('[data-sendpen]'); chk(n+'切れていても書ける','つながったら送ります' in await q.inner_text('.tk')); await ev("setNet('ok')"); await q.wait_for_function("!rm(now(),'kakari').m.some(m=>m.go)",timeout=4000); chk(n+'つながると送られる',True)
            await tap('[data-leave]'); await tap('[data-into="room|hara"]'); await ev("()=>{const r=low()?$('#body'):$('#slot');r.scrollTop=0}"); await q.wait_for_timeout(60); long=await ev("(()=>{const r=low()?$('#body'):$('#slot');return r.scrollHeight-r.clientHeight})()"); await ev("A().come()"); await q.wait_for_timeout(60)
            if long>60: chk(n+'上を読んでいる間に届いても、動かない',await ev("(low()?$('#body'):$('#slot')).scrollTop")<5 and await q.is_visible('#newer')); await tap('#newer'); chk(n+'押すと、新しい言葉へ行く',await ev("(()=>{const r=low()?$('#body'):$('#slot');return r.scrollHeight-r.scrollTop-r.clientHeight})()")<4)
            # 音楽
            await ev("()=>{S.app='music';visit('discs')}"); await tap('[data-live="0"]'); chk(n+'流れる',await ev("now().on")==1); a0=await ev("at(now())"); await tap('[data-view="next"]'); await q.wait_for_timeout(2400); chk(n+'画面を変えても続き、線が進む',await ev("at(now())")>a0+2 and int(await ev("$('[data-seek]').value"))>int(a0)); await ev("turn(x=>{x.at=227;x.t0=Date.now()})"); await q.wait_for_function("now().i==1",timeout=4000); chk(n+'終わると、次の曲へ',True); chk(n+'流す・止めるは、記録に残らない',await ev(cur)==0)
            await tap('#in [data-pick="bird1"]'); await tap('#card [data-opt="bird1|順番|0"]'); chk(n+'順番を変えられる',await ev("now().q[now().i+1]")=='bird1'); await ev("pick(null)"); await tap('[data-livego]'); chk(n+'続いているものの画面へ行ける',await ev("S.path[0]&&S.path[0].id")=='water')
            await tap('#in [data-act="water5|0"]'); chk(n+'1 回で流せる',await ev("cur(now())")=='water5')
            # 布の店
            await ev("()=>{S.app='shop';visit('cloths')}"); await tap('#in [data-pick="f1"]'); await tap('#card [data-step="f1|長さ|1"]'); chk(n+'布をかごに入れる',await ev("now().n.f1")==.5); await tap('#card [data-act="f1|0"]'); await tap('[data-act="*|0"]'); chk(n+'大きく見ながら足せる',await ev("now().n.f1")==1); await tap('[data-view="cart"]'); await tap('[data-act="*|0"]'); chk(n+'払う前に、金額を見せる','払うお金' in await q.inner_text('#side') and await ev("now().no")==0); await ev("setNet('off')"); await tap('[data-yes]'); await q.wait_for_function("S.jobs[0]&&S.jobs[0].st=='fail'",timeout=4000); chk(n+'送れなければ、かごが残り、払っていないと分かる','お金は払われていません' in await q.inner_text('#side') and await ev("inC(now()).length")==2); await ev("setNet('ok')"); await tap('[data-again]'); await q.wait_for_function("now().no",timeout=4000); chk(n+'もう一度で注文できる','注文を受け付けました' in await q.inner_text('#in'))
            # 図
            await ev("()=>{S.app='fig';visit('main')}"); r=await ev("(()=>{const b=$('.fg').getBoundingClientRect(),k=b.width/1200,s=$('#slot').getBoundingClientRect();return [b.left+80*k,b.top+90*k,k]})()"); await (q.touchscreen.tap(r[0],r[1]) if t else q.mouse.click(r[0],r[1])); chk(n+'空いた所を押すと、置くものが出る','ここに置く' in await q.inner_text('#card')); await tap('#card [data-act="@|1"]'); nid=await ev("S.sel"); chk(n+'置いて、そのまま名前を書ける',nid=='b1' and await q.locator('#card [data-ask]').count()==1); await q.fill('#card [data-ask]','湖'); await q.keyboard.press('Enter'); chk(n+'名前が付く',await ev("bx(now(),'b1').t")=='湖'); bx0=await ev("[bx(now(),'b1').x,bx(now(),'b1').y]"); chk(n+'押した所に置かれる',abs(bx0[0]-80)<12 and abs(bx0[1]-90)<12,bx0)
            await ev("pick('b1')"); await tap('#card [data-act="b1|0"]'); chk(n+'つなぐ相手を聞く','つなぐ相手' in await q.inner_text('.s1')); await ev("document.querySelector('#in [data-pick=\"kumo\"]').scrollIntoView({block:'center',inline:'center'})"); await (q.tap('#in [data-pick="kumo"]') if t else q.click('#in [data-pick="kumo"]')); chk(n+'つながる',await ev("now().l.some(l=>l.a=='b1'&&l.b=='kumo')")); await ev("pick(null)")
            if not t:
                c1=await ev(cur); r=await ev("(()=>{const b=$('#in [data-drag=mori]').getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2,$('.fg').getBoundingClientRect().width/1200]})()"); await q.mouse.move(r[0],r[1]); await q.mouse.down(); await q.mouse.move(r[0]+30,r[1]+10,steps=3); await q.mouse.move(r[0]+60,r[1]+40,steps=4); await q.wait_for_timeout(60); x0=await ev("[bx(now(),'mori').x,bx(shown(),'mori').x]"); chk('離すまでは試し見',x0[0]==690 and x0[1]>740,x0); await q.mouse.up(); chk('離すと決まり、記録は 1 つ',await ev("bx(now(),'mori').x")==x0[1] and await ev(cur)==c1+1); chk('手元は開かない',await ev("S.sel")==None); await q.keyboard.press('Control+z'); chk('戻る',await ev("bx(now(),'mori').x")==690)
                await q.mouse.move(r[0],r[1]); await q.mouse.down(); await q.mouse.move(r[0]+80,r[1],steps=4); await q.keyboard.press('Escape'); await q.mouse.up(); chk('Esc で、引くのをやめられる',await ev("bx(now(),'mori').x")==690 and await ev("S.pv")==None)
                await q.click('#in [data-pick="umi"]',modifiers=['Control']); await q.click('#in [data-pick="chika"]',modifiers=['Control']); chk('Ctrl で、まとめて選ぶ',await ev("S.many.length")==2); r=await ev("(()=>{const b=$('#in [data-drag=umi]').getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2]})()"); await q.mouse.move(*r); await q.mouse.down(); await q.mouse.move(r[0]+40,r[1]-40,steps=5); await q.mouse.up(); await q.wait_for_timeout(40); chk('まとめて動かせる',await ev("bx(now(),'umi').x")>240 and await ev("bx(now(),'chika').x")>640 and await ev("S.many&&S.many.length")==2,await ev("[bx(now(),'umi').x,bx(now(),'chika').x,S.many]")); await q.click('[data-opt="+|色|2"]'); chk('まとめて色を変える',await ev("bx(now(),'umi').c==2&&bx(now(),'chika').c==2")); await q.keyboard.press('Escape'); chk('Esc で選び終える',await ev("S.many")==None)
                await q.focus('#in [data-pick="kawa"]'); await q.keyboard.press('Shift+ArrowLeft'); await q.keyboard.press('Shift+ArrowLeft'); chk('キーボードでも動かせ、続けた分は 1 回で戻る',await ev("bx(now(),'kawa').x")==960); await q.keyboard.press('Control+z'); chk('戻る 2',await ev("bx(now(),'kawa').x")==980)
                await q.focus('#in [data-pick="kawa"]'); await q.keyboard.press('Enter'); await q.click('#card [data-act="kawa|0"]'); await q.focus('#in [data-pick="kumo"]'); await q.keyboard.press('Enter'); chk('キーボードでもつなげる',await ev("now().l.some(l=>l.a=='kawa'&&l.b=='kumo')"))
                await ev("()=>{S.app='music';turn(x=>{x.q=['water1','water2','water3','bird0','bird1'];x.i=0});visit('next')}"); a=await ev("[...now().q]"); L=await ev("$$('#in .kr').map(e=>{const r=e.getBoundingClientRect();return [r.x+300,r.y+r.height/2]})"); await q.mouse.move(*L[0]); await q.mouse.down(); await q.mouse.move(L[2][0],L[2][1],steps=6); await q.mouse.up(); c=await ev("[...now().q]"); chk('引いて、並べ替えられる',c==['water1','water3','bird0','water2','bird1'],[a,c])
                await ev("()=>{S.app='book';visit('main')}"); await q.click('#in [data-pick="6"]'); await q.click('#card [data-manyon]'); await q.click('#in [data-pick="8"]'); chk('本棚でも、まとめて選べる',await ev("S.many&&S.many.length")==2)
            else:
                await ev("document.querySelector('#in [data-drag=\"mori\"]').scrollIntoView({block:'center',inline:'center'})"); r=await ev("(()=>{const b=$('#in [data-drag=mori]').getBoundingClientRect();return [b.x+b.width/2,b.y+b.height/2]})()"); cd=await q.context.new_cdp_session(q); pt=lambda x,y:[{'x':x,'y':y,'id':1}]
                await cd.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':pt(*r)})
                for k in range(1,6): await cd.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':pt(r[0]+k*8,r[1]+k*4)})
                await cd.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]}); await q.wait_for_timeout(50); chk('指で引いて動かせる',await ev("bx(now(),'mori').x")>690,await ev("bx(now(),'mori').x"))
                await ev("()=>{S.app='mail';visit('in')}"); r=await ev("(()=>{const b=$('[data-into=\"read|m2\"]').getBoundingClientRect();return [b.x+60,b.y+30]})()"); await cd.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':pt(*r)}); await q.wait_for_timeout(620); await cd.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]}); await q.wait_for_timeout(80); chk('長く押すと、選び始める',await ev("S.many&&S.many[0]")=='m2' and await ev("S.path.length")==0,await ev("[S.many,S.path.length]"))
            chk(n+'エラーなし',not q.er,q.er[:3]); await q.context.close()
        await b.close(); print('通った',T.ok,'／だめ',T.ng)
if __name__=='__main__': asyncio.run(main())
