// はめやすさの確かめ。見本に無いアプリを 8 つ、型に中身を渡すだけで作る（CSS は 1 行も書かない）
//@ やること: 並べる（足す・期限・済ませる）
APPS.todo={title:'やること',first:()=>({t:[['部屋の本を返す','きょう'],['冬タイヤの予約','きょう'],['写真を選ぶ','今週'],['年賀状を出す','今週'],['自転車の空気','いつか']].map(([t,w],i)=>({id:'t'+i,t,w}))}),screens:[Kata.list({id:'main',name:'やること',icon:'exam',many:1,
 of:s=>s.t.filter(x=>!x.ok),group:x=>x.w,show:x=>({t:x.t}),vals:x=>[txt('言葉',x.t,{max:30},(s,t)=>{by(s.t,x.id).t=t}),one('いつ',x.w,['きょう','今週','いつか'],(s,t)=>{by(s.t,x.id).w=t})],acts:x=>[{name:'済ませる',did:'済ませた状態',said:`「${x.t}」を済ませた`,set:s=>{by(s.t,x.id).ok=1}}],
 empty:s=>s.t.some(x=>!x.ok)?null:{title:'ぜんぶ済みました',text:'「足す」を押すと、次のことを書けます。'},
 top:(s,l)=>({name:`きょうは ${l.filter(x=>x.w=='きょう').length} つ`,sub:`ぜんぶで ${l.length} つ`,acts:[{name:'足す',said:'やることを足した',set:s=>{s.t.push({id:'a'+(s.nx=(s.nx||0)+1),t:'新しいこと',w:'きょう'})},then:s=>s.t[s.t.length-1].id}]})})]};
//@ 連絡先: 並べる ＋ 読む
const PE=[['原','ハラ','090-0000-0001','合宿の係'],['北川','キタガワ','090-0000-0002','会報'],['石井','イシイ','090-0000-0003','ギター'],['森','モリ','090-0000-0004','畑'],['水野','ミズノ','090-0000-0005','']].map(([n,k,tel,m],i)=>({id:'p'+i,n,k,tel,m}));
APPS.people={title:'連絡先',list:false,first:()=>({p:PE}),screens:[Kata.list({id:'main',name:'連絡先',icon:'people',unit:'人',of:s=>s.p,show:p=>({t:p.n,b:p.m,e:p.tel}),on:'open one'})],
 deep:{one:Kata.read({name:'連絡先',pane:'open',show:(s,i)=>({h:by(s.p,i).n,text:['電話 '+by(s.p,i).tel,by(s.p,i).m||'メモはありません']}),top:(s,i)=>({name:by(s.p,i).n,sub:by(s.p,i).k,vals:[txt('メモ',by(s.p,i).m,{max:20},(x,t)=>{by(x.p,i).m=t})],acts:[{name:'連絡先を消す',sub:1,said:'連絡先を消した',set:x=>{x.p=x.p.filter(p=>p.id!=i)}}]}),has:(s,i)=>by(s.p,i)})}};
//@ 天気: 並べる（見るだけ）
APPS.sky={title:'天気',list:false,first:()=>({at:'丸川'}),screens:[Kata.list({id:'main',name:'1 週間',icon:'calendar',unit:'日',of:()=>[['火','晴れ',9,0,0],['水','くもり',7,1,20],['木','雪',2,-3,80],['金','雪',1,-4,90],['土','晴れ',5,-2,10],['日','晴れ',8,0,0]].map(([d,w,h,l,r])=>({id:d,d,w,h,l,r})),show:x=>({t:x.d+'曜',b:x.w,m:x.r>=50?'傘がいる':'',e:`${x.h} / ${x.l} 度`}),info:x=>[['天気',x.w],['降る割合',x.r+'%']],
 side:()=>[{h:'降る割合'},...[['火',0],['水',20],['木',80],['金',90],['土',10],['日',0]].map(([d,r])=>({t:d+'曜',e:r+'%',bar:r}))],top:s=>({name:'いま 6 度、晴れ',sub:'あさってから雪になります',vals:[one('場所',s.at,['丸川','山の上'],(x,t)=>{x.at=t},{turn:1})]})})]};
//@ 知らせ: 並べる（絵） ＋ 読む
const NW=[['橋の工事が終わりました','12 月 28 日','町','石橋の工事が終わり、きょうから車も通れます。'],['冬の星を見る会','12 月 27 日','催し','1 月 16 日の夜、丸池のそばで開きます。'],['図書室の休み','12 月 26 日','町','12 月 29 日から 1 月 4 日まで休みます。']].map(([t,d,k,b],i)=>({id:'w'+i,t,d,k,b}));
APPS.news={title:'知らせ',list:false,first:()=>({}),screens:[Kata.list({id:'main',name:'知らせ',icon:'book',look:'tile',ratio:'3/2',pw:220,of:()=>NW,show:w=>({t:w.t,b:`${w.k}、${w.d}`,pic:GP}),on:'open one',sift:[{k:'種類',at:'k',opts:['町','催し'],is:(w,t)=>w.k==t}],top:(s,l)=>({name:`${l.length} つの知らせ`})})],deep:{one:Kata.read({name:'読む',has:(s,i)=>by(NW,i),show:(s,i)=>({by:by(NW,i).k,at:by(NW,i).d,text:[by(NW,i).b]}),top:(s,i)=>({name:by(NW,i).t})})}};
//@ 設定のような画面: 書き込む（出すのではなく、決めたらすぐ効く）
APPS.poll={title:'アンケート',first:()=>({}),screens:[Kata.form({id:'main',name:'アンケート',icon:'exam',title:'冬の合宿はどうでしたか',note:'3 分で終わります',noteSent:'ありがとうございました',sent:s=>s.sent,fields:[{id:'a',n:'よかったこと',opts:['部屋','食事','話']},{id:'b',n:'また来たいか',opts:['来たい','迷う','来ない']},{id:'c',n:'ひとこと',ph:'なくてもよい',need:0}],send:()=>({name:'送る',said:'送った',wall:'もう届いています。',set:x=>{x.sent=1}})})]};
//@ 時間割: ます目
APPS.class={title:'時間割',first:()=>({c:[[0,0,'英語'],[0,1,'化学'],[1,2,'地学'],[2,0,'数学'],[2,1,'数学'],[3,3,'実験'],[4,1,'体育']].map(([c,r,t],i)=>({id:'c'+i,c,r,t,l:t=='実験'?2:1,tone:i%4}))}),screens:[Kata.grid({id:'main',name:'時間割',icon:'timetable',at:'c',cols:()=>['月','火','水','木','金'],rows:()=>[1,2,3,4,5].map(n=>n+' 限'),tight:1,move:1,add:{name:'授業を足す',said:'授業を足した',make:()=>({t:'授業'})},vals:x=>[txt('名前',x.t,{max:10},(s,t)=>{by(s.c,x.id).t=t})],acts:x=>[del(x.id,'c','授業を消した')],unit:'コマ'})]};
//@ 棚の置き場所: 広い面（つながない）
APPS.shelf={title:'倉庫',first:()=>({b:[['a',240,200,'工具'],['b',240,420,'ねじ'],['c',620,200,'木の板'],['d',620,420,'ペンキ'],['e',960,310,'机']].map(([id,x,y,t],i)=>({id,x,y,t,c:i%3,f:'四角'}))}),screens:[Kata.board({id:'main',name:'倉庫',icon:'product',at:'b',forms:['四角'],tones:1,bw:220,bh:130,unit:'つの棚'})]};
//@ 問い合わせ: 話す
APPS.help={title:'問い合わせ',list:false,first:()=>({m:[{i:'q0',by:'窓口',t:'どうしましたか',h:'9:00'}]}),screens:[Kata.talk({id:'main',name:'問い合わせ',icon:'chat',of:s=>s.m,ph:()=>'困っていることを書く',top:()=>({name:'窓口',sub:'10 分ほどで返事が来ます'})})]};
for(const k of ['todo','people','sky','news','poll','class','shelf','help'])add(k,APPS[k]);
