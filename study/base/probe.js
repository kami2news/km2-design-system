// 土台を変えずに足す、見本とは形の違うアプリ。中身と画面だけを渡している
add('memo',{title:'メモ',icon:'book',first:()=>({nx:4,box:[{id:'b1',n:'授業'},{id:'b2',n:'買い物'}],m:[{id:'m1',b:'b1',t:'海の底の測り方\n音は 1 秒に 1,500 m。'},{id:'m2',b:'b1',t:'来週の持ち物\n白衣と、ものさし。'},{id:'m3',b:'b2',t:'パン\n牛乳',far:1}]}),
 screens:[{id:'box',name:'箱',icon:'book',draw:s=>`<div style="padding:16px 28px">${s.box.map(b=>`<button class="sr" data-k="${b.id}" data-pick="${b.id}" style="grid-template-columns:1fr auto"><span style="text-align:left;color:inherit">${b.n}</span><span>${s.m.filter(m=>m.b==b.id).length} 枚</span></button>`).join('')}</div>`,
  things:s=>s.box.map(b=>({id:b.id,name:b.n,vals:[{k:'名前',v:b.n,ask:1,raw:b.n,read:t=>t.trim()?{t:t.trim(),set:x=>{x.box.find(y=>y.id==b.id).n=t.trim()}}:{err:'名前を書いてください'}}],acts:[{name:'開く',open:'in',id:b.id}]})),whole:s=>({name:`${s.m.length} 枚`,sub:`${s.box.length} つの箱`,vals:[],acts:[]})}],
 deep:{in:{name:'箱の中',has:(s,i)=>s.box.some(b=>b.id==i),empty:(s,i)=>s.m.some(m=>m.b==i)?null:{title:'メモがまだありません',text:'',act:{name:'新しく書く',said:'メモを足した',set:x=>{x.m.push({id:'m'+x.nx++,b:i,t:'新しいメモ'})}}},
   draw:(s,b,i)=>`<div style="padding:16px 28px">${s.m.filter(m=>m.b==i).map(m=>`<button class="sr" data-k="${m.id}" data-pick="${m.id}" style="grid-template-columns:1fr"><span style="text-align:left;color:inherit">${esc(m.t.split('\n')[0])}</span></button>`).join('')}</div>`,
   things:(s,i)=>s.m.filter(m=>m.b==i).map(m=>({id:m.id,name:m.t.split('\n')[0],vals:[],acts:[{name:'開く',open:'one',id:m.id},{name:'消す',said:'メモを消した',set:x=>{x.m=x.m.filter(y=>y.id!=m.id)}}]})),
   whole:(s,i)=>({name:(s.box.find(b=>b.id==i)||{}).n,sub:`${s.m.filter(m=>m.b==i).length} 枚`,vals:[],acts:[{name:'新しく書く',said:'メモを足した',set:x=>{x.m.push({id:'m'+x.nx++,b:i,t:'新しいメモ'})}}]})},
  one:{name:'メモ',pane:'line',has:(s,i)=>s.m.some(m=>m.id==i),ready:(s,i)=>!s.m.find(m=>m.id==i).far,load:(rep,i)=>net('メモを読んでいます')(rep).then(()=>x=>{delete x.m.find(m=>m.id==i).far}),
   draw:(s,b,i)=>`<textarea data-in="body|中身" aria-label="中身" style="font:inherit;color:inherit;background:var(--card);border:1px solid var(--ln);border-radius:4px;margin:24px auto;width:min(720px,calc(100% - 32px));height:300px;padding:16px;resize:none;line-height:1.8">${esc(s.m.find(m=>m.id==i).t)}</textarea>`,
   things:(s,i)=>[{id:'body',name:'メモ',vals:[{k:'中身',v:'',read:t=>t.length>400?{err:'400 字までです'}:{t,said:'メモを書き直した',set:x=>{x.m.find(m=>m.id==i).t=t}}}]}],
   whole:(s,i)=>{const m=s.m.find(m=>m.id==i);return {name:m.t.split('\n')[0]||'題なし',sub:`${m.t.length} 字`,vals:[],acts:[{name:'消す',sub:1,said:'メモを消した',set:x=>{x.m=x.m.filter(y=>y.id!=i)}}]}}}}});
const PH=i=>`background:hsl(${i*47%360} 28% ${38+i*13%30}%)`;
add('photo',{title:'写真',icon:'map',first:()=>({p:Array.from({length:window.N||60},(_,i)=>({id:'p'+i,like:0}))}),
 screens:[{id:'grid',name:'写真',icon:'map',draw:s=>`<div style="display:grid;grid-template-columns:repeat(auto-fill,minmax(130px,1fr));gap:4px;padding:16px;align-self:start">${s.p.map(x=>`<button data-k="${x.id}" data-pick="${x.id}" aria-label="写真 ${+x.id.slice(1)+1}" style="height:96px;${PH(+x.id.slice(1))};color:#fff;padding:6px;font-weight:600">${x.like?'★':''}</button>`).join('')}</div>`,
  things:s=>s.p.map(x=>({id:x.id,name:'写真 '+(+x.id.slice(1)+1),vals:[{k:'気に入り',v:x.like?'入れる':'入れない',opts:['入れない','入れる'].map((o,i)=>({t:o,set:y=>{y.p.find(z=>z.id==x.id).like=i}}))}],acts:[{name:'大きく見る',open:'big',id:x.id},{name:'消す',said:'写真を消した',set:y=>{y.p=y.p.filter(z=>z.id!=x.id)}}]})),whole:s=>({name:`${D(s.p.length)} 枚`,sub:`気に入り ${s.p.filter(x=>x.like).length} 枚`,vals:[],acts:[]})}],
 deep:{big:{name:'大きく見る',pane:'full',has:(s,i)=>s.p.some(x=>x.id==i),draw:(s,b,i)=>`<div style="${PH(+i.slice(1))};width:100%;height:${b.h}px"></div>`,whole:(s,i)=>{const n=s.p.findIndex(x=>x.id==i);return {name:'写真 '+(+i.slice(1)+1),sub:`${n+1} / ${s.p.length}`,vals:[],acts:[{name:s.p[n].like?'気に入りから外す':'気に入りに入れる',said:'気に入りを変えた',set:x=>{x.p[n].like^=1}},{name:'消す',said:'写真を消した',set:x=>{x.p.splice(n,1)}}]}}}}});
add('bus',{title:'バス',main:'バス',icon:'walk',first:()=>({n:[3,9,15],to:'駅'}),draw:s=>`<div style="padding:24px 28px">${s.n.map((m,i)=>`<div data-k="b${i}" style="padding:14px 0;border-bottom:1px solid var(--line)">${s.to}行き　あと ${m} 分</div>`).join('')}</div>`,things:s=>[],whole:s=>({name:`あと ${s.n[0]} 分`,sub:s.to+'行き',vals:[{k:'行き先',v:s.to,opts:['駅','大学','港'].map(t=>({t,set:x=>{x.to=t}}))}],acts:[]})});
// 予定表: 空いた所を押して足す、引いて動かす
const CW=700,CH=1200;
add('cal',{title:'予定',main:'週',icon:'clock',many:1,wide:1,unit:'件',first:()=>({nx:0,e:[{id:'e1',d:1,t:9,l:2,n:'授業'},{id:'e2',d:3,t:13,l:3,n:'仕事'},{id:'e3',d:5,t:10,l:1,n:'歯医者'}]}),
 draw:(s,b)=>`<div data-blank="${CW}" style="position:relative;height:720px;margin:16px;background:repeating-linear-gradient(var(--card) 0 59px,var(--line) 59px 60px)">${s.e.map(e=>`<button data-k="${e.id}" data-pick="${e.id}" data-drag="${e.id}" style="position:absolute;left:${e.d/7*100}%;width:13.6%;top:${(e.t-8)*60}px;height:${e.l*60-2}px;background:var(--tint);border:1px solid var(--acc);padding:4px;overflow:hidden">${e.n}</button>`).join('')}</div>`,
 things:s=>s.e.map(e=>({id:e.id,name:e.n,vals:[{k:'長さ',v:e.l+' 時間',opts:[1,2,3].map(l=>({t:l+' 時間',set:x=>{x.e.find(y=>y.id==e.id).l=l}}))}],acts:[{name:'消す',sub:1,said:'消した',set:x=>{x.e=x.e.filter(y=>y.id!=e.id)}}]})),
 blank:(s,p)=>{const d=Math.floor(p.x/100),t=8+Math.floor(p.y/p.k/60);return {name:`${'日月火水木金土'[d]}曜 ${t}:00`,acts:[{name:'予定を足す',said:'予定を足した',set:x=>{x.e.push({id:'n'+x.nx++,d,t,l:1,n:'新しい予定'})},then:s=>s.e[s.e.length-1].id}]}},
 drag:(s,i,d)=>({said:'動かした',set:x=>{const e=x.e.find(y=>y.id==i),k=d.k||1;e.d=Math.max(0,Math.min(6,e.d+Math.round(d.dx/100)));e.t=Math.max(8,Math.min(19,e.t+Math.round(d.dy/k/60)))}}),
 whole:s=>({name:`予定 ${s.e.length} 件`,sub:'',vals:[],acts:[]})});
// 投稿: 上に増える、続きを読む、印を付ける
add('feed',{title:'投稿',main:'みんなの写真',list:false,icon:'grid',first:()=>({nx:0,p:Array.from({length:12},(_,i)=>({id:'a'+i,l:0}))}),
 draw:s=>`<div style="max-width:560px;margin:0 auto;padding:16px;width:100%">${s.p.map(x=>`<section data-k="${x.id}" style="padding-bottom:20px"><div style="height:300px;background:hsl(${x.id.length*50+parseInt(x.id.slice(1))*47} 25% 45%)"></div><button class="a" data-act="${x.id}|0">${x.l?'いいねをやめる':'いいね'}</button></section>`).join('')}</div>`,
 things:s=>s.p.map(x=>({id:x.id,name:'写真 '+x.id,vals:[],acts:[{name:'いいね',said:'いいねを付けた',set:y=>{const z=y.p.find(z=>z.id==x.id);z.l^=1}}]})),
 whole:s=>({name:`${s.p.length} 枚`,sub:'',vals:[],acts:[]}),tail:s=>s.p.length>40?null:{name:'続きを見る',load:rep=>net('読んでいます')(rep).then(()=>x=>{const n=x.p.length;for(let i=0;i<12;i++)x.p.push({id:'b'+(n+i),l:0})})}});
// 通話: 時間が決まっていない、続いているもの
add('call',{title:'通話',main:'相手',list:false,icon:'chat',first:()=>({on:0,t0:0,mic:1}),draw:s=>`<div style="padding:24px"><p>${s.on?'話しています':'原さん'}</p></div>`,things:s=>[],
 live:s=>s.on?{name:'原さんと通話中',sub:mmss((Date.now()-s.t0)/1000),run:1,note:s.mic?'':'声を切っています',go:{v:'main'},acts:[{name:s.mic?'声を切る':'声を出す',icon:'volume',set:x=>{x.mic^=1}},{name:'切る',icon:'dismiss',set:x=>{x.on=0}}]}:null,
 whole:s=>({name:s.on?'通話中':'原さん',sub:'',vals:[],acts:s.on?[]:[{name:'電話をかける',turn:1,send:net('呼び出しています'),doing:'呼び出しています',set:x=>{x.on=1;x.t0=Date.now()}}]})});
// ログイン: 入るまでは、行き先を出さない
add('gate',{title:'預金',main:'残高',icon:'list',first:()=>({id:'',pw:'',ok:0}),draw:s=>`<p style="padding:24px">入りました</p>`,things:s=>[],whole:s=>({name:'残高 12,000 円',sub:'',vals:[],acts:[]}),
 gate:{id:'gate',name:'入る',icon:'exam',on:s=>!s.ok,draw:s=>`<div class="fm">${[['id','番号','text'],['pw','合言葉','password']].map(([k,n,t])=>`<div class="fd"><label for="g${k}">${n}</label><input id="g${k}" type="${t}" data-in="f|${n}" value="${esc(s[k])}"></div>`).join('')}</div>`,
  things:s=>[{id:'f',name:'入る',vals:[['id','番号'],['pw','合言葉']].map(([k,n])=>({k:n,v:s[k],turn:1,read:t=>({t,set:x=>{x[k]=t}})}))}],
  whole:s=>({name:'入ってください',sub:'',vals:[],acts:s.id&&s.pw?[{name:'入る',turn:1,doing:'確かめています',failed:'入れませんでした',keep:'番号は、そのまま残っています',send:()=>net('確かめています')(()=>{}).then(()=>{if(now().pw!='umi')throw Error('番号か合言葉が違います')}),set:x=>{x.ok=1;x.pw=''}}]:[{name:'番号を書く',at:'#gid'}]})}});
const ap=k=>{S.app=k;visit(A().screens[0].id)};
