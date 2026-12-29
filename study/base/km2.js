// KM2 の土台。アプリは、中身と画面だけを渡す。
//   first()  はじめの中身
//   screens  画面の並び。1 つだけなら、中身を直に書いてよい
//   deep     奥の画面（開いて、戻る）
// 画面が渡すもの（s は中身、id は奥の画面で開いたもの）
//   draw(s,box,id)  主役を描く              things(s,id)  触れるものと、その値・できること
//   whole(s,id)     いまの状態と次に押す所  side(s,id)    その内訳（なくてもよい）
//   empty(s,id)     何もないときの言葉      pane          「いま」の面: open / line / full
// できること（acts）に書けること
//   set  変える（戻せる）       turn  見る所を変えるだけ（記録しない）   open  奥の画面を開く
//   check  確かめてから         wait  少し待ってから（その間はやめられる）
//   send  通信する。待つ・失敗・もう一度は、土台が受け持つ
//   sub   いちばんに押してほしいものではない（消す など）。濃いボタンにしない
//   wall  これより前には戻せない理由。back に、代わりにできることを書く
//   aim   相手を選ぶ（つなぐ・移す）。{q 言葉, ok(id) 選べるか, set(id), said(id)}
//   post  先に画面へ入れて、裏で送る（言葉を送る）。つながっていなければ、つながった時に送る。done(s,うまくいったか) で印を付ける
//   view  ほかの画面へ行く        seen（奥の画面） 開いた時に付ける印（読んだ など）
//   then  足したものの id。足したあと、続けて直せるように選ぶ
// 画面が渡せるもの（なくてもよい）
//   many   まとめて選べる。同じ値・同じ操作を持つものを、土台がまとめて直す（unit は数え方: 通・冊）
//   sift   絞る。[{k 名前, opts:[{t, n 件数, on, set}]}]。見る所を変えるだけなので、記録しない
//   write  書く所。{ph, yes, set(言葉)…}。書きかけは、画面を離れても残る     stick  新しいものが下に付く
//   （値に rare を付けると、たまにしか変えない値として、スマホでは上の行に畳む）
//   wide   主役を広く使う（地図・図）。スマホで、余った高さをぜんぶ主役に使い、主役だけにする印も出す
//   blank  空いた所（data-blank）を押したときに、そこでできること
//   drag   引いて動かす（data-drag）。{set, said}。離すまでは、動かした後の姿を見せるだけ
//   tail   続きを読む。{name, load}          n  帯の札に付ける数
// アプリが渡せるもの: gate  入口（ログインなど）。on(s) の間は、行き先・探す・戻すを出さず、この画面だけを出す
//                     live  画面を離れても続いているもの（曲・通話・時間）。帯のそばに 1 行で出す
// 主役に付ける印: data-pick 触ると手元が出る / data-into="奥の画面|id" 1 回で開く / data-mark まとめて選ぶ / data-act="id|番号" すぐ行う
// 奥の画面には has(s,id) も渡す。開いているものが消えたら、土台が手前の画面へ戻す
// 外から届いた変化は arrive(アプリ, 変え方) で渡す。人の「戻す」では消えない
const $=(q,r=document)=>r.querySelector(q),$$=(q,r=document)=>[...r.querySelectorAll(q)],R=document.documentElement;
const D=n=>Math.round(n).toLocaleString('en-US'),yen=n=>D(n)+' 円',esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const APPS={},H={},S={app:null,view:null,path:[],sel:null,nth:0,open:null,pv:null,pos:null,show:false,q:'',hi:0,pane:{},ask:null,jobs:[],many:null,aim:null,at:null,draft:{},out:[],tl:{},err:null,st:{},net:'ok',unsent:0,sent:0},set={theme:'light',size:'n'};
const A=()=>APPS[S.app],hist=()=>H[S.app],now=()=>fresh(hist(),hist().cur).s,shown=()=>S.pv?S.pv.s:now(),low=()=>innerWidth<=900,J=JSON.stringify;
// いまの画面。一覧は、はじめの画面のものを並べる
// 記録の 1 つ 1 つは、その時の中身を持つ。ページ送りや、外から届いた変化は pt にためておき、その時の中身を使う時に足す。だから「戻す」で消えない
function fresh(h,i){const e=h.list[i];if(e.p<h.pt.length){let s=e.s;for(;e.p<h.pt.length;e.p++){const c=structuredClone(s);try{h.pt[e.p](c);s=c}catch(x){}}e.s=s}return e}
const on=()=>S.view!='list'&&S.view!='set',deepAt=()=>on()&&!gate()?S.path[S.path.length-1]:null,gate=()=>{const g=A()&&A().gate;return g&&g.on(now())?g:null},scr=()=>{const a=A(),p=deepAt(),g=gate();if(g)return g;return p?a.deep[p.s]:a.screens.find(x=>x.id==S.view)||a.screens[0]},arg=()=>(deepAt()||{}).id;
const whole=s=>scr().whole(s,arg()),things=s=>scr().things?scr().things(s,arg()):[],thing=(s,id)=>id==null?null:id=='*'?whole(s):id=='+'?bunch(s):id=='~'?{id:'~',name:'',vals:sift(s),acts:[]}:id=='@'?{id:'@',vals:[],acts:[],...scr().blank(s,S.at,arg())}:things(s).find(t=>t.id==id);
const sift=s=>on()&&scr().sift?scr().sift(s,arg()).map(x=>({...x,v:'',turn:1,multi:1})):[],sifted=s=>sift(s).reduce((n,x)=>n+x.opts.filter(o=>o.on).length,0),unit=()=>scr().unit||'件';
// まとめて選んだもの。どれにも同じ値・同じ操作があれば、1 つのもののように直せる
function bunch(s){const ids=S.many||[],L=ids.map(id=>things(s).find(t=>t.id==id)).filter(Boolean),n=L.length,each=(x,f)=>{for(const id of ids){const t=things(x).find(t=>t.id==id),g=t&&f(t);if(g)g.set(x)}};if(!n)return {id:'+',name:'',vals:[],acts:[]};
 return {id:'+',name:`${n} ${unit()}`,vals:L[0].vals.filter(v=>v.opts&&!v.ro&&!v.ask&&!v.turn&&L.every(t=>{const w=t.vals.find(w=>w.k==v.k);return w&&w.opts&&w.opts.length==v.opts.length&&w.opts.every((o,i)=>o.t==v.opts[i].t)})).map(v=>({...v,v:L.every(t=>t.vals.find(w=>w.k==v.k).v==v.v)?v.v:'',opts:v.opts.map((o,i)=>({t:o.t,s:o.s,set:x=>each(x,t=>t.vals.find(w=>w.k==v.k).opts[i])}))})),
  acts:(L[0].acts||[]).filter(a=>a.set&&!a.turn&&!a.check&&!a.wait&&!a.send&&!a.post&&!a.wall&&L.every(t=>(t.acts||[]).some(b=>b.name==a.name))).map(a=>({name:a.name,sub:a.sub,said:`${n} ${unit()}を${a.did||'「'+a.name+'」にした'}`,set:x=>each(x,t=>(t.acts||[]).find(b=>b.name==a.name))}))}}
const pkey=()=>S.app+'/'+scr().id,pane=()=>on()?S.pane[pkey()]||scr().pane||'open':'none',pid=w=>[w.app,w.view,...w.path.map(x=>x.s+':'+x.id)].join('/'),spotNow=()=>({app:S.app,view:S.view,path:[...S.path]}),here=j=>pid(j.w)==pid(S),jobAt=id=>S.jobs.find(j=>j.id==id&&here(j)),busy=()=>S.jobs.some(j=>j.st=='run'&&j.w.app==S.app),wait0=()=>S.st[pid(S)]||S.st[S.app],gone=s=>!!(deepAt()&&scr().has&&!scr().has(s,arg()));
const V=(s,key)=>{const [id,k]=key.split('|');return thing(s,id).vals.find(v=>v.k==k)};
const clock=()=>{const d=new Date;return d.getHours()+':'+String(d.getMinutes()).padStart(2,'0')},say=t=>{$('#say').textContent=t};
// 変える。同じ値を続けて動かしたときは 1 回にまとめる（1 回の「戻す」で、動かす前に戻る）
function change(fn,said,key){const h=hist(),s=structuredClone(now()),e=h.list[h.cur];fn(s);S.pv=null;S.ask=null;if(J(s)==J(now()))return render();S.jobs.filter(j=>j.st=='count'&&here(j)).forEach(drop);if(S.net=='off')S.unsent++;
 h.list.length=h.cur+1;if(key&&e.key==key&&h.cur&&!e.wall&&Date.now()-e.at<4000){if(J(fresh(h,h.cur-1).s)==J(s)){h.list.pop();h.cur--}else Object.assign(e,{s,said,at:Date.now()})}else{h.list.push({s,said,t:clock(),key,at:Date.now(),p:h.pt.length,w:spotNow()});h.cur++}say(said);render()}
function preview(key,fn){if(S.pv&&S.pv.key==key)return;if(!fn){if(S.pv){S.pv=null;render()}return}const s=structuredClone(now());fn(s);S.pv={key,s};render()}
// 見る所を変えるだけのもの（ページ・文字の大きさ）は、記録に残さない
function turn(fn){hist().pt.push(fn);S.pv=null;render()}
// 外から届いた変化（ほかの端末で変えた・時間がたった）。書いている途中のものは、そのまま残す
function arrive(app,fn,said){H[app].pt.push(fn);if(app!=S.app)return;if(S.pv){const c=structuredClone(S.pv.s);try{fn(c);S.pv.s=c}catch(x){}}if(said)say(said);render()}
// 戻せない所（wall）より前へは戻らない。戻すを押しても黙って止まらず、理由と、代わりにできることを出す
const lo=()=>{const h=hist();for(let i=h.cur;i>0;i--)if(h.list[i].wall)return i;return 0};
// 別の画面で変えたことを戻す時は、その画面へ移ってから戻す。見えない所で中身が変わらないように
function go(i){const h=hist(),c=h.cur;if(busy())return say('送り終わるまで、戻せません');S.pv=null;S.ask=null;S.jobs.filter(j=>j.st=='count'&&j.w.app==S.app).forEach(drop);h.cur=Math.max(lo(),Math.min(h.list.length-1,i));h.list[h.cur].at=0;const e=h.list[h.cur<c?h.cur+1:h.cur],a0=A().screens[0].id;
 if(e.w&&h.cur!=c){const v=A().screens.some(x=>x.id==e.w.view)?e.w.view:a0;if((S.view!=v||pid({...e.w,view:v})!=pid(S))&&!(S.view=='list'&&v==a0&&!e.w.path.length)){S.view=v;S.path=[...e.w.path];S.sel=null}}say(h.cur?h.list[h.cur].said+'ところ':'はじめに戻した');render()}
function undo(){const h=hist();if(busy())return say('送り終わるまで、戻せません');if(h.cur&&h.cur==lo()){pick(null);S.open='*wall';render();const b=$('.dd button');if(b)b.focus()}else go(h.cur-1)}
const put=(key,o)=>{hist().used=1;const [id,k]=key.split('|'),t=thing(now(),id);if(t.vals.find(v=>v.k==k).turn)return turn(o.set);change(o.set,o.said||`${id=='*'?'':t.name+'の'}${k}を ${o.t}にした`,key)};
// いまの DOM を、新しい中身に合わせて直す（作り直さないので、指とキーの位置が残る）
function morph(a,b){if(a.nodeType!=b.nodeType||a.nodeName!=b.nodeName){a.replaceWith(b);return}
 if(a.nodeType!=1){if(a.nodeType==3&&a.data!=b.data)a.data=b.data;return}
 for(const x of [...a.attributes])if(!b.hasAttribute(x.name)&&x.name!='style')a.removeAttribute(x.name);if(a.hasAttribute('style')&&!b.hasAttribute('style'))a.removeAttribute('style');for(const x of [...b.attributes])if(a.getAttribute(x.name)!=x.value)a.setAttribute(x.name,x.value);if(a.nodeName=='INPUT'&&(document.activeElement!=a||!S.typing))a.value=b.getAttribute('value')||'';if(a.nodeName=='TEXTAREA'){if(document.activeElement!=a||!S.typing){if(a.value!=b.textContent)a.value=b.textContent;a.defaultValue=b.textContent}return}kids(a,b)}
function kids(a,b){const key=n=>n.nodeType==1?n.getAttribute('data-k'):null,old=[...a.childNodes],by=new Map(old.filter(key).map(n=>[key(n),n])),free=old.filter(n=>!key(n));let at=a.firstChild;
 for(const n of [...b.childNodes]){const k=key(n);let m=k?by.get(k):null;if(k)by.delete(k);else{const i=free.findIndex(o=>o.nodeName==n.nodeName);if(i>=0)m=free.splice(i,1)[0]}
  if(m){if(m!=at)a.insertBefore(m,at);else at=at.nextSibling;morph(m,n)}else a.insertBefore(n,at)}
 for(const n of [...by.values(),...free])if(n.parentNode==a)n.remove()}
const fill=(el,h)=>{const t=document.createElement('template');t.innerHTML=h;wrong(t.content);kids(el,t.content);return el};
// ---- 操作の部品 ----
const chips=(key,v)=>`<span class="sg" role="group" data-n="${v.opts.length}" aria-label="${key.split('|')[1]}">${v.opts.map((o,i)=>`<button class="c ${S.pv&&S.pv.key==key+i?'see':''}" data-opt="${key}|${i}" aria-pressed="${v.multi?!!o.on:o.t==V(now(),key).v}" ${v.multi&&!o.on&&o.n===0?'disabled':''} ${o.s?`aria-label="${esc(o.t)}"`:''}>${esc(o.s||o.t)}${o.n!=null?`<small>${o.n}</small>`:''}</button>`).join('')}</span>`;
// 候補が 8 つまでなら全部並べる（一覧だけは − と ＋ に縮める）。多いものは − と ＋、割合は棒
function ctl(id,v,small){const key=id+'|'+v.k,i=(v.opts||[]).findIndex(o=>o.t==v.v);if(v.ro)return `<span class="vv ro">${esc(v.v)}</span>`;
 if(v.ask)return `<input class="ty" data-ask="${key}" value="${esc(v.raw||'')}" aria-label="${v.k}" inputmode="${v.num?'numeric':'text'}" autocomplete="off">`;
 if(v.bar)return `<span class="br"><span class="seg" role="group" aria-label="${v.k}">${v.opts.map((o,n)=>n?`<button data-opt="${key}|${n}" class="${n<=i?'in':''}" aria-label="${o.t}" aria-pressed="${n==i}"></button>`:'').join('')}</span><b>${esc(v.v)}</b></span>`;
 if(v.seq&&(small||v.opts.length>8))return `<span class="sp"><button class="sb" data-step="${key}|-1" aria-label="${v.k}を減らす" ${i<=0?'disabled':''}>−</button><button class="vv" data-more="${key}" aria-expanded="${S.open==key}"><span class="t">${esc(v.v||'いろいろ')}</span></button><button class="sb" data-step="${key}|1" aria-label="${v.k}を増やす" ${i<0||i>=v.opts.length-1?'disabled':''}>＋</button></span>`;
 return chips(key,v)}
const act=(id,a,i,c='')=>`<button class="a ${c}" data-act="${id}|${i}">${a.name}</button>`,goBtn=no=>{const l=whole(shown()).acts||[];return l.length?`<div class="gs">${l.map((a,i)=>act('*',a,i,i||a.sub||no===true||no===1?'':'go')).join('')}</div>`:''};
// 戻せないことの確かめ・待ち・通信・失敗。押した場所にそのまま出す（別の窓は開かない）
const prog=p=>p?`<u class="pg"><i style="width:${Math.round(p.done*100)}%"></i></u><p>${p.of} つのうち ${p.step} つ目。${esc(p.text)}<br>あと ${Math.max(1,Math.round(p.left))} 秒くらい</p>`:'<u class="pg go1"><i></i></u>';
function blk(id){const k=S.ask,j=jobAt(id);
 if(k&&k.id==id&&here(k)){const c=k.a.check;return `<div class="blk" role="group" aria-label="確かめ"><b>${esc(c.q)}</b><dl>${c.facts.map(([a,b])=>`<dt>${a}</dt><dd>${esc(b)}</dd>`).join('')}</dl><p>${esc(c.note)}</p><div class="gs"><button class="a go ${c.red?'red':''}" data-yes>${esc(c.yes)}</button><button class="a" data-no>${esc(c.no||'このままにする')}</button></div></div>`}
 if(!j)return '';const n=S.jobs.indexOf(j),a=j.a;
 if(j.st=='count')return `<div class="blk" role="group" aria-label="まもなく"><b>${j.left} 秒後に${esc(a.soon||a.name)}</b><u class="pg"><i style="width:${100-j.left/a.wait*100}%"></i></u><p>この間なら、やめて直せます。</p><div class="gs"><button class="a go" data-stop="${n}">${esc(a.no||'やめて直す')}</button><button class="a" data-now="${n}">すぐ${esc(a.now||a.name)}</button></div></div>`;
 if(j.st=='run')return j.show?`<div class="blk" role="group" aria-label="進みぐあい"><b>${esc(a.doing||a.name)}</b>${prog(j.p)}</div>`:`<div class="gs"><button class="a go" disabled>${esc(a.name)}</button></div>`;
 return `<div class="blk bad" role="alert"><b>${ic('warning')}${esc(a.failed||'まだ終わっていません')}</b><p>${esc(j.why)}。${esc(a.keep||'中身は、このまま残っています')}。</p><div class="gs"><button class="a go" data-again="${n}">もう一度${esc(a.now||a.name)}</button><button class="a" data-stop="${n}">あとにする</button></div></div>`}
// ほかの画面で待っている・送っている・送れなかったものは、帯のすぐ下に 1 行で出し、そこへ行けるようにする
function away(){const l=S.jobs.filter(j=>!here(j)&&(j.st!='run'||j.show)),j=l.find(j=>j.st=='fail')||l[0];if(!j)return '';const n=S.jobs.indexOf(j),a=j.a,x=APPS[j.w.app],p=j.w.path[j.w.path.length-1],nm=p?x.deep[p.s].name:(x.screens.find(y=>y.id==j.w.view)||x.screens[0]).name;
 return `<div class="net">${ic(j.st=='fail'?'warning':j.st=='run'?'sync':'clock')}<b>${esc(nm)}</b><span>${j.st=='fail'?esc(a.failed||'まだ終わっていません'):j.st=='run'?esc(a.doing||a.name):`${j.left} 秒後に${esc(a.soon||a.name)}`}${l.length>1?`、ほかに ${l.length-1} 件`:''}</span>${j.st=='count'?`<button data-stop="${n}">やめる</button>`:''}<button data-see="${n}">見る</button></div>`}
function card(){if(S.open=='*sift'&&low())return `<h2><span>${whole(now()).vals.some(v=>v.turn)?'絞る・並べる':'絞る'}</span><i></i>${sifted(now())?'<button class="a" data-unsift>絞りをやめる</button>':''}<button data-off aria-label="閉じる">${ic('dismiss')}</button></h2><p class="ros">${esc(whole(shown()).name)}</p>${whole(shown()).vals.filter(v=>v.turn).map(v=>`<div class="f" data-k="${v.k}"><span>${v.k}</span><div>${chips('*|'+v.k,v)}</div></div>`).join('')}${sift(shown()).map(v=>`<div class="f" data-k="${v.k}"><span>${v.k}</span><div>${chips('~|'+v.k,v)}</div></div>`).join('')}`;
 const t=on()&&S.sel&&!wait0()?thing(shown(),S.sel):null;if(!t)return '';
 const k=blk(t.id),R0=k?[]:t.vals.filter(v=>v.ro),ro=R0.map(v=>`<span class="ro">${v.k} ${esc(v.v)}</span>`).join('');
 return `<h2><span>${esc(t.name)}</span>${R0.length<2?ro:''}<i></i>${k?'':(t.acts||[]).map((a,i)=>act(t.id,a,i)).join('')}${S.pv&&S.pv.key!='in'?'<span class="try">試し見</span>':`${scr().many&&!k&&t.id!='@'?`<button class="mo" data-manyon="${t.id}">ほかも選ぶ</button>`:''}<button data-off aria-label="閉じる">${ic('dismiss')}</button>`}</h2>${R0.length>1?`<p class="ros">${ro}</p>`:''}${k||t.vals.filter(v=>!v.ro&&(!low()||!S.open||S.open==t.id+'|'+v.k)).map(v=>{const key=t.id+'|'+v.k;return `<div class="f" data-k="${v.k}"><span>${v.k}${v.u?`<small> ${v.u}</small>`:''}</span><div>${ctl(t.id,v)}</div>${(v.ask&&v.opts)||S.open==key?`<div class="more">${chips(key,v)}</div>`:''}</div>`}).join('')}`}
// 「いま」の面: 上に いまの状態、中に その内訳、下に 次に押す所。どのアプリでも同じ順
function side(){if(!on())return ['','','',''];const w0=wait0(),p=deepAt(),line=pane()!='open',par=p&&(S.path.length>1?A().deep[S.path[S.path.length-2].s].name:(A().screens.find(x=>x.id==S.view)||{}).name);
 const tools=`${p?`<button data-leave>${ic('arrow-left')}${esc(par)}</button>`:''}<button class="fd0" data-pane="${line?'open':'line'}" title="${line?'内訳を出す':'たたむ'}" aria-label="「いま」の面を${line?'ひらく':'たたむ'}">${ic(line?'chevron-right':'chevron-left')}</button>${p?`<b class="tt">${esc(whole(now()).name)}</b>`:''}${p&&low()&&!w0&&!gone(shown())&&!S.many&&!S.aim?whole(now()).vals.filter(v=>v.rare).map(v=>`<button class="rr" data-more="*|${v.k}" aria-expanded="${S.open=='*|'+v.k}">${v.k}${ic('chevron-down')}</button>`).join(''):''}${line||scr().wide?`<button class="ex" data-pane="full" title="主役だけにする" aria-label="主役だけにする">${ic('expand')}</button>`:''}`;
 if(w0&&(w0.show||w0.kind=='fail'))return [tools,`<h1>${esc(A().name||scr().name)}</h1>`,'',''];
 if(!w0&&!sifted(shown())&&(gone(shown())||scr().empty&&scr().empty(shown(),arg())))return [tools,`<h1>${esc(p?whole(now()).name:scr().name)}</h1>`,'',''];
 if(S.aim)return [tools,`<h1>${esc(S.aim.a.q)}</h1><p>${low()?'':'重ねると、決めた後の姿が見えます'}</p>`,'',`<div class="gs"><button class="a" data-noaim>選ぶのをやめる</button></div>`];
 if(S.many){const b=bunch(now());return [tools,`<h1>${b.name}を選んでいます</h1><p>押すと足せます。もう一度押すと外れます</p>`,low()?'':`<div class="pk">${S.many.map(id=>thing(now(),id)).filter(Boolean).map(t=>`<div data-k="${t.id}"><span>${esc(t.name)}</span><button data-mark="${t.id}" aria-label="${esc(t.name)}を外す">${ic('dismiss')}</button></div>`).join('')}</div>`,`${b.vals.map(v=>`<div class="f1"><i>${v.k}</i>${ctl('+',v)}${S.open=='+|'+v.k?`<div class="more">${chips('+|'+v.k,v)}</div>`:''}</div>`).join('')}<div class="gs">${b.acts.map((a,i)=>act('+',a,i,i||a.sub?'':'go')).join('')}<button class="a" data-manyoff>選び終える</button></div>`]}
 const s=shown(),w=whole(s),pv=S.pv&&S.pv.key!='in',o=pv?whole(now()):w,h=w.html||esc(w.name),sf=sift(s),sn=sifted(now()),cw=low()&&scr().write&&scr().write(now(),arg()),W0=cw?[]:w.vals.filter(v=>!(low()&&(sf.length&&v.turn||p&&v.rare))),tv=low()&&sf.length&&w.vals.some(v=>v.turn),vo=(cw||low())&&w.vals.find(v=>(cw||v.rare)&&S.open=='*|'+v.k),cv=cw?w.vals.filter(v=>!v.rare):[],no=!!(sn&&!things(s).length);
 return [tools,`<h1>${h}</h1>${pv?`<p><span class="try">試し見</span>${o.name!=w.name?'いまは '+esc(o.name):''}</p>`:`<p>${esc(w.sub||'')}</p>${scr().hint&&!hist().used?`<p class="hint">${esc(scr().hint)}</p>`:''}`}`,(low()?'':sf.length?`<div class="sf">${sf.map(v=>`<div data-k="${v.k}"><i>${v.k}</i>${chips('~|'+v.k,v)}</div>`).join('')}${sifted(now())?'<button class="a" data-unsift>絞りをやめる</button>':''}</div>`:'')+(scr().side?scr().side(s,arg(),{low:low()}):''),blk('*')||`${vo?`<div class="f1"><i>${vo.k}</i>${chips('*|'+vo.k,V(now(),'*|'+vo.k))}</div>`:''}${cv.length?`<div class="gs cw">${cv.map(v=>`<button class="a" data-more="*|${v.k}" aria-expanded="${S.open=='*|'+v.k}">${v.k}${v.v?': '+v.v:''}${ic('chevron-down')}</button>`).join('')}${(w.acts||[]).map((a,i)=>act('*',a,i,i||a.sub?'':'go')).join('')}</div>`:W0.map(v=>`<div class="f1"><i>${v.k}</i>${ctl('*',V(now(),'*|'+v.k))}</div>`).join('')}${w.note||''}${cv.length?'':sf.length&&(low()||line)?`<div class="gs"><button class="a" ${low()?`data-more="*sift" aria-expanded="${S.open=='*sift'}"`:'data-pane="open"'}>${ic('filter')}${tv?'絞る・並べる':'絞る'}${sn?`<small>${sn}</small>`:''}</button>${(w.acts||[]).map((a,i)=>act('*',a,i,i||a.sub||no?'':'go')).join('')}</div>`:goBtn(no)}`]}
// 行き先。PC は 6 つまで、スマホは 3 つまで帯に並べ、残りは「ほか」に入れる
const dest=()=>gate()?[[S.view,gate().name,gate().icon,0]]:[...A().screens.map(x=>[x.id,x.name,x.icon,x.n?x.n(now()):0]),...(A().list===false?[]:[['list','一覧','list',0]]),['set','設定','settings',0]],cnt0=(n,u='件')=>n?`<em>${n}<span class="vh"> ${u}</span></em>`:'',shut=()=>low()?3:6;
// 探す: 画面が渡した「触れるもの」から、名前と値で引く。ひらがな・カタカナ、全角・半角は区別しない
const fold=s=>String(s).normalize('NFKC').toLowerCase().replace(/[ァ-ヶ]/g,c=>String.fromCharCode(c.charCodeAt(0)-96)).replace(/[\s,]/g,'');
function hits(q){const f=fold(q),o=[],s=now();if(!f)return o;for(const [id,n] of dest())if(fold(n).includes(f))o.push({v:id,n,w:'画面',r:3});for(const x of A().screens)for(const t of x.things?x.things(s):[]){const v=t.vals.map(v=>v.v).filter(v=>v&&v!='まだ').join('、'),i=fold(t.name).indexOf(f);if(i>=0||fold(v).includes(f))o.push({v:x.id,id:t.id,n:t.name,d:v,w:x.name,r:i<0?2:i?1:0})}for(const x of A().screens)(x.whole(s).acts||[]).forEach((a,i)=>{if(fold(a.name).includes(f))o.push({v:x.id,act:i,n:a.name,w:'すること',r:1.5})});return o.sort((a,b)=>a.r-b.r)}
function find(){const l=hits(S.q),m=8;return `<div class="dd find" data-for="*find"><label>${ic('search')}<input data-q value="${esc(S.q)}" placeholder="名前や値で探す" aria-label="探す" autocomplete="off"></label>${l.slice(0,m).map((h,i)=>`<button data-hit="${i}" class="${i==S.hi?'hi':''}"><b>${esc(h.n)}</b><span>${esc(h.d||'')}</span><small>${esc(h.w)}</small></button>`).join('')}${l.length>m?`<p>ほかに ${D(l.length-m)} 件。言葉を足すと絞れます</p>`:''}${S.q&&!l.length?`<p><b>「${esc(S.q)}」は見つかりません</b><br>短くするか、ほかの言い方で探してください</p>`:''}${S.q?'':`<p>${A().screens.map(x=>x.name).join('・')}の中から探します</p>`}</div>`}
function edge(){const h=hist(),e=h.list[h.cur],o=S.open||'',d=dest(),n=shut(),ph=low(),tabs=ph?d.filter(x=>x[0]!='set').slice(0,3):d.slice(0,n),rest=d.filter(x=>!tabs.includes(x)),exp=k=>`data-more="${k}" aria-expanded="${o==k}"`,L=lo();
 const log=()=>`<div class="dd" data-for="*log">${h.list.map((x,i)=>i<L?'':`<button data-go="${i}" aria-pressed="${i==h.cur}" class="${S.pv&&S.pv.key=='g'+i?'see':''}"><small>${x.t}</small>${i?esc(x.said):'はじめ'}</button>`).reverse().join('')}${L?`<p>これより前には戻せません。${esc(h.list[L].wall)}</p>`:''}</div>`;
 return `<div class="bar"><nav aria-label="行き先">${tabs.map(([k,n,i,c])=>`<button data-view="${k}" ${S.view==k?'aria-current="page"':''}>${ic(i)}<span>${n}</span>${cnt0(c)}</button>`).join('')}${rest.length?`<button ${exp('*more')} ${rest.some(x=>x[0]==S.view)?'aria-current="page"':''}>${ic('more')}<span>ほか</span>${cnt0(rest.reduce((n,x)=>n+x[3],0))}</button>`:''}</nav>
 <div class="hs" ${gate()?'hidden':''}><button class="fi" ${exp('*find')} aria-label="探す">${ic('search')}<span>探す</span></button>${h.cur&&!ph?`<button class="last" ${exp('*log')} aria-label="変えた記録">${ic('history')}<span class="lg">${esc(e.said)}</span><span class="sh">記録</span></button>`:''}<button ${exp('*wall')} data-undo ${h.cur&&!busy()?'':'disabled'}>${ic('undo')}戻す</button>${ph?'':`<button data-go="${h.cur+1}" ${h.cur<h.list.length-1?'':'disabled'}>${ic('redo')}やり直す</button>`}</div></div>
 ${S.net=='off'?`<div class="net">${ic('offline')}つながっていません。${S.unsent?`${S.unsent} 件は、つながったら送ります`:'変えたことは残ります'}</div>`:S.sent?`<div class="net">${ic('check')}つながりました。${S.sent} 件を送りました</div>`:''}${away()}<div id="live">${live()}</div>
 ${o=='*log'?log():o=='*find'?find():o=='*wall'?`<div class="dd msg" data-for="*wall"><p><b>これより前には戻せません</b><br>${esc(e.wall)}</p>${e.back?`<button class="a" data-counter>${esc(e.back.name)}</button><p>${esc(e.back.note||'')}</p>`:''}</div>`:o=='*more'?`<div class="dd" data-for="*more">${rest.map(([k,n,i,c])=>`<button data-view="${k}" aria-pressed="${S.view==k}">${ic(i)}${n}${cnt0(c)}</button>`).join('')}${ph?`<hr><button data-more="*log" ${h.cur?'':'disabled'}>${ic('history')}変えた記録</button><button data-go="${h.cur+1}" ${h.cur<h.list.length-1?'':'disabled'}>${ic('redo')}やり直す</button>`:''}</div>`:''}`}
// 画面を離れても続いているもの。名前を押すと、その画面へ行く。止める・進めるは、見る所を変えるだけなので記録しない
const mmss=n=>Math.floor(n/60)+':'+String(Math.floor(n%60)).padStart(2,'0');
function live(){const l=A().live&&A().live(shown());if(!l)return '';
 return `<div class="lv"><button class="nm" data-livego>${ic(l.icon||'play')}<b>${esc(l.name)}</b><span>${esc(l.sub||'')}</span></button>${l.len?`<label class="sk"><span>${mmss(l.at)}</span><input type="range" data-seek min="0" max="${Math.round(l.len)}" value="${Math.round(l.at)}" style="--p:${l.at/l.len*100}%" aria-label="今の所" aria-valuetext="${mmss(l.at)}"><span>${mmss(l.len)}</span></label>`:l.note?`<span class="sk">${esc(l.note)}</span>`:''}<span class="la">${l.acts.map((a,i)=>`<button data-live="${i}" title="${a.name}">${ic(a.icon)}<span>${a.name}</span></button>`).join('')}</span></div>`}
setInterval(()=>{const a=A();if(!a||!a.live||document.activeElement&&document.activeElement.matches('[data-seek]:active'))return;const l=a.live(now());if(!l||!l.run)return;if(l.len&&l.at>=l.len&&l.end)return turn(l.end);const e=$('#live');if(e)fill(e,live())},1000);
// 書く所。主役のすぐ下に置く。送った後の待ち・失敗も、ここに出す
function pen(){const w=on()&&scr().write&&!S.many&&!S.aim?scr().write(now(),arg()):null;if(!w)return '';const b=blk('pen');if(b)return b;const d=S.draft[pid(S)]||'';
 return `<div class="pn"><textarea data-pen rows="1" placeholder="${esc(w.ph)}" aria-label="${esc(w.ph)}">${esc(d)}</textarea><button class="a go" data-sendpen ${d.trim()?'':'disabled'}>${esc(w.yes)}</button></div>`}
function sendPen(){const k=pid(S),w=scr().write(now(),arg()),t=(S.draft[k]||'').trim();if(!t)return;delete S.draft[k];const e=$('[data-pen]');if(e){e.value='';e.style.height=''}S.toEnd=1;run('pen',{name:w.yes,...w,set:w.set(t),post:w.post&&(rep=>w.post(rep,t)),stop:()=>{S.draft[k]=t}})}
// 開いている途中・開けない・何もない。主役の場所に、理由と、次にできることを出す
function state0(){const w=wait0(),e=!w&&gone(shown())?{title:'この時は、まだありません'}:!w&&scr().empty&&scr().empty(shown(),arg())||!w&&sifted(shown())&&!things(shown()).length&&{title:'当てはまるものがありません',text:'絞る言葉を減らすと、出てきます。',un:1};
 if(w)return w.kind=='wait'?w.show?`<div class="st0"><h2>開いています</h2>${prog(w.p)}</div>`:null:`<div class="st0" role="alert"><h2>${ic('warning')}開けませんでした</h2><p>${esc(w.why)}。${w.first?'':'前に開いたときの中身なら、見られます。'}</p><div class="gs"><button class="a go" data-reload>もう一度開く</button>${w.first?'':'<button class="a" data-cache>前の中身を見る</button>'}</div></div>`;
 return e?`<div class="st0"><h2>${esc(e.title)}</h2><p>${esc(e.text||'')}</p>${e.act?`<div class="gs"><button class="a go" data-fill>${esc(e.act.name)}</button></div>`:e.un?'<div class="gs"><button class="a go" data-unsift>絞りをやめる</button></div>':''}</div>`:null}
function auto(){const a=A(),s=shown(),L=S.view=='list'?things(s):[],m=S.lim||100;
 if(S.view=='list')return `<div class="auto"><h2>${a.title}の一覧</h2>${L.slice(0,m).map(t=>`<div class="lr" data-k="${t.id}"><b>${esc(t.name)}</b>${blk(t.id)||`${t.vals.map(v=>`<span data-k="${v.k}">${v.k==t.name||v.ask?'':`<i>${v.k}</i>`}${ctl(t.id,v,1)}</span>`).join('')}${(t.acts||[]).map((x,i)=>act(t.id,x,i)).join('')}`}${S.open&&S.open.startsWith(t.id+'|')?`<span class="more">${chips(S.open,V(s,S.open))}</span>`:''}</div>`).join('')}${L.length>m?`<button class="a" data-lim="${m+100}" style="margin-top:16px">続きを出す（あと ${D(L.length-m)} 件）</button>`:''}</div>`;
 const o=(g,l)=>`<span class="sg">${l.map(([v,n])=>`<button class="c" data-set="${g}/${v}" aria-pressed="${set[g]==v}">${n}</button>`).join('')}</span>`;
 return `<div class="auto"><h2>設定</h2><div class="lr"><b>明るさ</b>${o('theme',[['light','明るい'],['dark','暗い']])}</div><div class="lr"><b>文字の大きさ</b>${o('size',[['n','ふつう'],['b','大きい']])}</div><div class="lr"><b>変えた記録</b>${blk('set')||`<span>${hist().list.length-1} 件</span>${hist().list.length>1?'<button class="a" data-forget>記録を消す</button>':''}`}</div></div>`}
// ---- 動かす ----
const drop=j=>{clearInterval(j.T);S.jobs=S.jobs.filter(x=>x!=j)},job=(id,a,st)=>{const o=jobAt(id);if(o)drop(o);const j={id,a,st,w:spotNow()};S.jobs.push(j);return j};
// ok: 1 は確かめた後、2 は待ち終わった後
function run(id,a,ok){
 if(a.aim){Object.assign(S,{sel:null,open:null,pv:null,many:null,aim:{from:id,a:a.aim}});render();say(a.aim.q);const f=$(`#in [data-pick="${id}"]`);if(f)f.focus({preventScroll:true});return}
 if(a.view)return visit(a.view);if(id=='@')S.sel=null;if(id=='+')S.many=null;if(a.open)return enter(a.open,a.id);if(a.at){const f=$(a.at);if(f){f.scrollIntoView({block:'center'});f.focus()}return}if(a.turn&&!a.send)return turn(a.set);
 if(a.check&&!ok){S.pv=null;S.open=null;S.ask={id,a,w:spotNow()};render();const b=$('.blk [data-no]');if(b)b.focus({preventScroll:true});return}
 S.ask=null;if(a.wait&&ok!=2){S.pv=null;S.open=null;const j=job(id,a,'count');j.left=a.wait;j.T=setInterval(()=>{if(--j.left<=0)fire(j);else render()},1000*(window.FAST||1));render();const b=$('.blk [data-stop]');if(b)b.focus({preventScroll:true});return}
 if(a.post)return post(a);if(a.send)return send(id,a);fin(a)}
// 先に画面へ入れて、裏で送る。戻した分は送らない。つながっていなければ、つながった時に送る
async function post(a,e,app=S.app){if(!e){const h=hist(),c=h.cur;change(a.set,a.said);if(h.cur==c)return;e=h.list[h.cur]}const h=H[app],live=()=>h.list.indexOf(e)>=0&&h.list.indexOf(e)<=h.cur;if(S.net=='off'){S.out.push([a,e,app]);return}
 try{await a.post();if(!live())return;if(a.wall){e.wall=a.wall;e.back=a.back}arrive(app,x=>a.done&&a.done(x,1))}catch(x){if(!live())return;if(S.net=='off')S.out.push([a,e,app]);else arrive(app,y=>a.done&&a.done(y,0))}if(a.after&&live()&&S.net!='off')a.after()}
const fire=j=>{drop(j);within(j.w,()=>run(j.id,j.a,2))};
// 別の画面にいる間に終わっても、始めた画面のこととして変える。いま見ている所と、書きかけは動かさない
let mute=false;
function within(w,f){if(pid(w)==pid(S))return f();const c={...spotNow(),sel:S.sel,open:S.open,pv:S.pv,ask:S.ask};mute=true;try{Object.assign(S,w,{sel:null,pv:null,ask:null});f()}finally{mute=false;const pv=w.app==c.app&&!S.typing?null:c.pv;Object.assign(S,c,{pv})}render()}
function fin(a){if(a.go)a.go();else if(a.turn)turn(a.set);else change(a.set,a.said,a.key);if(a.wall){const e=hist().list[hist().cur];e.wall=a.wall;e.back=a.back}const n=a.then&&a.then(now());if(n)pick(n);else render()}
// 通信する。0.4 秒までは何も出さず、それより長ければ進みぐあい、だめなら理由と「もう一度」
async function send(id,a){const j=job(id,a,'run');render();const T=setTimeout(()=>{j.show=1;if(S.jobs.includes(j))render()},400);
 try{await a.send(p=>{j.p=p;if(S.jobs.includes(j))render()});clearTimeout(T);drop(j);within(j.w,()=>fin(a))}catch(e){clearTimeout(T);j.st='fail';j.why=e.message;say((a.failed||'終わっていません')+'。'+e.message);render()}}
async function load(fn,id=S.app,first){const m=S.st[id]={kind:'wait'};pick(null);setTimeout(()=>{m.show=1;if(S.st[id]==m)render()},400);try{await fn(p=>{m.p=p;if(S.st[id]==m)render()});if(S.st[id]==m)delete S.st[id]}catch(e){if(S.st[id]==m)S.st[id]={kind:'fail',why:e.message,first,again:()=>load(fn,id,first)}}render()}
// 画面ごとに読むものがあれば（load と ready）、開いた時に読む
function need(){const x=scr();if(on()&&x.load&&x.ready&&!x.ready(now(),arg())&&!S.st[pid(S)]){const w=spotNow(),i=arg();load(async rep=>{const set=await x.load(rep,i);if(set)H[w.app].pt.push(set)},pid(w),1)}}
function setNet(n){if(S.net=='off'&&n!='off'&&S.unsent){S.sent=S.unsent;S.unsent=0;setTimeout(()=>{S.sent=0;render()},5000)}S.net=n;render();if(n!='off')for(const x of S.out.splice(0))post(...x)}
// 続きを読む。だめなら、その場所に理由と「もう一度」
async function tail(){const k=pid(S),w=spotNow(),t=scr().tail(now(),arg());S.tl[k]={st:'run'};render();try{const f=await t.load(p=>{if(S.tl[k]){S.tl[k].p=p;render()}});delete S.tl[k];arrive(w.app,f)}catch(e){S.tl[k]={st:'fail',why:e.message}}render()}
function tailBox(){const t=scr().tail&&scr().tail(now(),arg()),k=S.tl[pid(S)];return !t?'':`<div class="tail" data-k="*tail">${k&&k.st=='run'?`<div>${prog(k.p)}</div>`:`${k?`<p>${ic('warning')}${esc(k.why)}</p>`:''}<button class="a" data-tail>${k?'もう一度読む':esc(t.name)}</button>`}</div>`}
// 奥へ進む・戻る。戻ったら、見ていた所と、開いたものに戻る
const spot=()=>[$('#slot').scrollTop,$('#body').scrollTop],toSpot=p=>{$('#slot').scrollTop=p[0];$('#body').scrollTop=p[1]};
function enter(s,id,from){const d=deepAt();S.ask=S.many=S.aim=null;if(d&&d.s==s)S.path[S.path.length-1]={...d,id};else S.path.push({s,id,v:S.view,from:from||S.sel,at:spot()});if(!on())S.view=A().screens[0].id;S.sel=null;S.sticky=null;if(scr().seen)hist().pt.push(scr().seen(id));pick(null);need();if(!scr().stick)toSpot([0,0]);say(whole(now()).name);const b=$('[data-leave]');if(b)b.focus({preventScroll:true})}
function leave(){S.ask=S.many=S.aim=null;const p=S.path.pop();S.view=p.v;pick(null);toSpot(p.at);const e=p.from&&$(`#in [data-pick="${p.from}"],#in [data-into$="|${p.from}"]`);if(e)e.focus({preventScroll:true})}
function visit(v){S.lim=0;S.view=v;S.path=[];S.ask=S.many=S.aim=null;S.sticky=null;pick(null);need();if(!scr().stick||!on())toSpot([0,0])}
function hit(h){if(!h)return;S.q='';S.open=null;if(S.view!=h.v||S.path.length)visit(h.v);if(h.act!=null)return run('*',whole(now()).acts[h.act]);if(!h.id)return render();const tt=thing(now(),h.id),op=tt&&tt.into;if(op)return enter(op,h.id);S.pane[pkey()]=S.pane[pkey()]=='full'?'line':S.pane[pkey()];S.sel=null;render();const l=$$(`#body [data-pick="${h.id}"],#body [data-tap="${h.id}"],#body [data-k="${h.id}"]`),n=Math.max(0,l.findIndex(e=>e.closest('#in')));if(!l[n]){visit('list');S.lim=things(now()).findIndex(t=>t.id==h.id)+20;render();const e=$(`.lr[data-k="${h.id}"]`);if(e)e.scrollIntoView({block:'center'});return}l[n].scrollIntoView({block:'center'});if(l[n].matches('[data-pick],[data-tap]'))pick(h.id,n);else{const b=l[n].matches('button')?l[n]:$('button',l[n]);if(b)b.focus()}}
const openFind=()=>{if(gate())return;pick(null);S.open='*find';S.hi=0;render();$('[data-q]').focus()};
const KEYS=['data-act','data-opt','data-step','data-more','data-ask','data-pick','data-tap','data-view','data-in','data-go','data-q','data-hit','data-undo','data-leave','data-pane','data-yes','data-no','data-into','data-mark','data-pen','data-live','data-seek','data-sendpen'],mark=f=>f&&KEYS.map(k=>f.getAttribute&&f.getAttribute(k)!=null&&`[${k}="${CSS.escape(f.getAttribute(k))}"]`).find(Boolean);
const anchor=()=>{if(S.sel=='@')return $('#here');const l=$$(`#body [data-pick="${S.sel}"],#body [data-tap="${S.sel}"]`);return l[Math.min(S.nth,l.length-1)]},body=e=>($('[data-body]',e)||e).getBoundingClientRect();
const root=e=>e.closest('#side')?'#side':'#in';
function paint(n){const M=S.many||[];$$('[data-mark]',n).forEach(e=>e.setAttribute('aria-pressed',M.includes(e.getAttribute('data-mark'))));if(S.many)$$('[data-pick],[data-into]',n).forEach(e=>{const i=e.getAttribute('data-pick')||e.getAttribute('data-into').split('|')[1];if(M.includes(i))e.setAttribute('data-on','');e.setAttribute('aria-pressed',M.includes(i))});if(S.aim)$$('[data-pick]',n).forEach(e=>{const i=e.getAttribute('data-pick');if(i==S.aim.from)e.setAttribute('data-on','');else if(S.aim.a.ok(i))e.setAttribute('data-aim','')});
 $$('[data-pick]',n).forEach(e=>{if(e.getAttribute('data-pick')==S.sel)e.setAttribute('data-on','');if(e.nodeName!='BUTTON'){e.setAttribute('tabindex','0');e.setAttribute('role','button')}});if(S.sel)$$(`[data-tap="${S.sel}"]`,n).forEach(e=>e.setAttribute('data-on',''));
 wrong(n)}
// 書いたものが読めないとき: 欄のすぐ下に理由を出し、書いたものは残す
function wrong(n){if(S.err)$$(`[data-ask="${S.err.key}"],[data-in="${S.err.key}"]`,n).forEach(e=>{e.classList.add('bad');if(e.nodeName=='TEXTAREA')e.textContent=S.err.v;else e.setAttribute('value',S.err.v);e.setAttribute('aria-invalid','true');e.setAttribute('aria-describedby','er');e.insertAdjacentHTML('afterend',`<p class="er" id="er">${esc(S.err.msg)}</p>`)})}
const put2=(el,h)=>{const t=document.createElement('template');t.innerHTML=h;paint(t.content);kids(el,t.content)};
function render(again){if(mute)return;if(S.many){S.many=on()?S.many.filter(id=>things(now()).some(t=>t.id==id)):[];if(!S.many.length)S.many=null}while(S.path.length&&on()&&gone(now())){const p=S.path.pop();S.view=p.v;S.sel=null}const c=R.classList,sc=on(),pn=pane();c.toggle('dark',set.theme=='dark');c.toggle('big',set.size=='b');c.toggle('show',S.show);c.toggle('pv',!!S.pv);c.toggle('mine',sc&&(!!S.sel||S.open=='*sift'));c.toggle('many',!!S.many);c.toggle('aim',!!S.aim);c.toggle('full',pn=='full');$('#body').className=(sc?pn=='open'?'':'line':'solo')+($('#body').scrollTop>40&&low()?' sc':'');R.style.setProperty('--here',sc?'var(--side)':'var(--bg)');
 const f=document.activeElement,fk=mark(f),fp=f&&f.closest&&(['#card','#edge','#side','#pen'].find(q=>f.closest(q))||'#in')+' ',sl=$('#slot'),I=$('#in'),C=$('#card');fill($('#unfull'),pn=='full'?`${wait0()||gone(shown())?'':goBtn()}<button class="a" data-pane="line">${ic('collapse')}もとの表示</button>`:'');
 const B=$('#body'),ro=low()?B:sl,sk=sc&&scr().stick,h0=ro.scrollHeight,end=sk&&(S.toEnd||S.sticky!=pid(S)||h0-ro.scrollTop-ro.clientHeight<48);S.toEnd=0;const here0=$('#here');here0.hidden=S.sel!='@';if(S.sel=='@'){here0.style.left=S.at.l+'px';here0.style.top=S.at.t+'px'}
 fill($('#pen'),sc?pen():'');grow();R.style.setProperty('--pen',$('#pen').offsetHeight+'px');
 side().forEach((h,i)=>put2($('.s'+i),h));const H0=i=>$('.s'+i).offsetHeight;if(low()&&H0(3))S.h3=H0(3);
 const box={w:sl.clientWidth,h:!low()?sl.clientHeight:pn=='full'?$('#body').clientHeight:Math.max(Math.round(innerHeight*.44),sc&&scr().wide?B.clientHeight-(deepAt()?H0(0):0)-H0(1)-(S.h3||0)-$('#pen').offsetHeight-(scr().side?104:0):0),low:low()};
 const st=sc?state0():null;I.inert=S.jobs.some(j=>j.st=='run'&&j.show&&here(j));const tb=sc&&!st?tailBox():'';I.style.gridTemplateRows=tb?'1fr auto':'';put2(I,st||(sc?scr().draw(shown(),box,arg())+tb:auto()));fill($('#edge'),edge());fill(C,card());
 $$('#demo [data-app]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.app==S.app));$('[data-show]').setAttribute('aria-pressed',S.show);$$('[data-net]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.net==S.net));$('[data-none]').hidden=!A().none;$('[data-come]').hidden=!A().come;R.style.setProperty('--eh',$('#edge').offsetHeight+'px');
 if(pn=='full'){I.style.paddingBottom='';if(!low()&&I.scrollHeight>sl.clientHeight+1)I.style.paddingBottom='88px'}else I.style.paddingBottom='';
 if(again!==true&&(sl.clientWidth!=box.w||!low()&&sl.clientHeight!=box.h))return render(true);
 const dd=$('.dd');if(dd&&!low()){const b=$(`.bar [data-more="${dd.dataset.for}"]`).getBoundingClientRect();dd.style.left=Math.max(12,Math.min(b.left,innerWidth-dd.offsetWidth-24))+'px'}
 place(C);if(scr().wire&&sc&&!st)scr().wire(I,box);
 if(sk&&!st){if(end){ro.scrollTop=ro.scrollHeight;S.newer=0}else if(ro.scrollHeight>h0+4&&!S.pv)S.newer=1;S.sticky=pid(S)}else S.newer=0;$('#newer').hidden=!S.newer;
 if(fk&&document.activeElement!=f){const g=$(fp+fk)||$(fk);if(g&&!g.disabled)g.focus({preventScroll:true})}}
// 手元の置き場所: 触ったもののすぐ横で、ほかの触れるものをいちばん隠さない側。いちど出たら、選び直すまで動かさない
let hold=false;
const grow=()=>{const e=$('[data-pen]');if(e){e.style.height='auto';e.style.height=Math.min(e.scrollHeight+2,168)+'px'}};
function place(C,re){const B=$('#body'),m=S.sel&&C.offsetHeight?anchor():null;
 if(!m){C.removeAttribute('style');B.style.paddingBottom=S.open=='*sift'&&low()?C.offsetHeight+'px':'';return}
 if(low()){C.removeAttribute('style');B.style.paddingBottom=C.offsetHeight+'px';if(!S.pos||C.offsetHeight>S.pos[2]){S.pos=[0,0,C.offsetHeight];const r=body(m),q=B.getBoundingClientRect(),b=q.bottom-C.offsetHeight;if(r.bottom+12>b)B.scrollTop+=Math.min(r.bottom+12-b,r.top-q.top-8);else if(r.top<q.top+8+(deepAt()?$('.s0').offsetHeight:0))B.scrollTop-=q.top+8+(deepAt()?$('.s0').offsetHeight:0)-r.top}return}
 if(!S.pos){const op=S.open;S.wh=[0,0];for(const k of [op,null,...thing(shown(),S.sel).vals.filter(v=>v.seq).map(v=>S.sel+'|'+v.k)]){S.open=k;fill(C,card());S.wh=[Math.max(S.wh[0],C.offsetWidth),Math.max(S.wh[1],C.offsetHeight)]}S.open=op;
  if(!S.ask)for(const a of thing(shown(),S.sel).acts||[])if(a.check){S.ask={id:S.sel,a,w:spotNow()};fill(C,card());S.wh=[Math.max(S.wh[0],C.offsetWidth),Math.max(S.wh[1],C.offsetHeight)];S.ask=null}fill(C,card())}
 const q=B.getBoundingClientRect(),[w,h]=S.wh,g=8,cx=x=>Math.max(q.left+g,Math.min(x,q.right-w-g)),cy=y=>Math.max(q.top+g,Math.min(y,q.bottom-h-g));
 if(!S.pos){const r=m.getBoundingClientRect(),me=$$(`#body [data-pick="${S.sel}"]`).map(e=>e.getBoundingClientRect()),af=after($('#in'),m),O=$$('#body [data-pick],#body [data-keep],.s1 h1,.s3>*').filter(e=>e.dataset.pick!=S.sel).map(e=>e.getBoundingClientRect()).filter(o=>o.bottom>q.top&&o.top<q.bottom),ov=(b,x,y)=>Math.max(0,Math.min(b.right,x+w)-Math.max(b.left,x))*Math.max(0,Math.min(b.bottom,y+h)-Math.max(b.top,y));
  const L0=$('#slot').getBoundingClientRect(),inS=$('#slot').contains(m)&&w+16<L0.width,wide=r.width>w*1.4;let best=1e12;const ea=1400/Math.max(6,O.length),fr=(o,x,y)=>ov(o,x,y)/(o.width*o.height||1);
  const try1=(x,y)=>{x=cx(x);y=cy(y);const gap=Math.hypot(Math.max(0,x-r.right,r.left-x-w),Math.max(0,y-r.bottom,r.top-y-h)),c=(fr(r,x,y)?1e5:0)+me.reduce((n,o)=>n+fr(o,x,y)*4e3,0)+af.reduce((n,o)=>n+fr(o,x,y)*1500,0)+O.reduce((n,o)=>n+(fr(o,x,y)?ea*(fr(o,x,y)+.15):0),0)+gap*3+Math.abs(gap-12)+(wide?Math.max(0,Math.abs(x+w/2-(S.px||r.left+w/2+24))-w/2+40)*.5:0)+(inS&&x<L0.left?500:0);if(c<best){best=c;S.pos=[x,y,x+w<=r.left,y+h<=r.top]}};
  for(const x of [r.right+12,r.left-w-12,r.left,r.right-w,...(wide?[(S.px||r.left+w/2+24)-w/2]:[])])for(const y of [r.top,r.bottom-h,r.bottom+12,r.top-h-12])try1(x,y);for(let x=q.left+g;x<q.right-w;x+=36)for(let y=q.top+g;y<q.bottom-h;y+=30)try1(x,y);
  // どこに置いても隠れるなら、触ったものを上へ送って、下に場所を空ける
  const L=$('#slot');if(!re&&fr(r,S.pos[0],S.pos[1])&&L.contains(m)&&r.top>q.top+8){const t0=L.scrollTop;hold=true;L.scrollTop+=r.top-q.top-8;if(L.scrollTop!=t0){S.pos=null;return place(C,1)}}}
 // 候補を全部出して大きくなっても、触ったものの側へは伸びない
 C.style.left=cx(S.pos[0])+(S.pos[2]?w-C.offsetWidth:0)+'px';C.style.top=Math.max(q.top+g,Math.min(cy(S.pos[1])+(S.pos[3]?h-C.offsetHeight:0),q.bottom-C.offsetHeight-g))+'px'}
// 決めた後に動く先も、先に描いて調べておき、手元で隠さない
function after(I,m){const t=thing(now(),S.sel),o=[],box={w:$('#slot').clientWidth,h:$('#slot').clientHeight},d=x=>put2(I,scr().draw(x,box,arg()));
 for(const v of t.vals)if(v.opts&&!v.seq&&!v.ask)for(const c of v.opts){const x=structuredClone(now());c.set(x);d(x);const e=$(`#in [data-pick="${S.sel}"]`);if(e)o.push(e.getBoundingClientRect())}if(o.length)d(shown());return o}
function pick(id,nth=0){if(S.err&&S.err.card)S.err=null;if(S.ask&&S.ask.id!='*'&&S.ask.id!='set'&&S.ask.id!=id)S.ask=null;Object.assign(S,{sel:id,nth,open:null,pv:null,pos:null});render();const a=id&&!matchMedia('(pointer:coarse)').matches&&$('#card [data-ask]');if(a){a.focus();a.select()}}
const back=()=>{const m=S.sel&&anchor();S.open=null;S.pv=null;const k=S.sel;pick(null);if(m){const e=$(`${root(m)} [data-pick="${k}"]`);if(e)e.focus({preventScroll:true})}};
let scrub=null,quiet=false,wait,tapAt=0;
const opt=b=>{const [id,k,i]=b.dataset.opt.split('|');if(id=='*'&&S.open!='*sift')S.open=null;put(id+'|'+k,V(now(),id+'|'+k).opts[i])};
document.addEventListener('click',e=>{const q=k=>e.target.closest(`[data-${k}]`);let b;if(quiet){quiet=false;return}
 const inC=e.target.closest('#card');
 if(b=q('app')){S.app=b.dataset.app;$('.s2').scrollTop=0;return visit(A().screens[0].id)}
 if(b=q('net'))return setNet(b.dataset.net);if(q('load')){if(!on())visit(A().screens[0].id);return load(A().load||(()=>Promise.resolve()))}if(q('none')){visit(A().screens[0].id);return change(A().none,'中身を空にした')}
 if(q('show')){S.show=!S.show;return render()}
 if(q('come')){A().come();return}
 if(b=q('mark'))return mark1(b.dataset.mark,e.shiftKey);if(b=q('manyon')){S.many=[];return mark1(b.dataset.manyon)}if(q('manyoff')){S.many=null;return render()}if(q('noaim')){const f=S.aim.from;S.aim=null;return pick(f)}
 if(q('unsift')){S.pv=null;const l=[];sift(now()).forEach((x,i)=>x.opts.forEach((o,j)=>o.on&&l.push([i,j])));return turn(s=>{for(const [i,j] of l){const o=sift(s)[i].opts[j];if(o.on)o.set(s)}})}
 if(q('livego')){const l=A().live(now());if(l.go){if(S.view!=l.go.v||S.path.length)visit(l.go.v);if(l.go.open)enter(l.go.open,l.go.id)}return}if(b=q('live'))return turn(A().live(now()).acts[b.dataset.live].set);
 if(q('sendpen'))return sendPen();if(q('end')){S.toEnd=1;return render()}if(q('tail'))return tail();
 if(b=q('view'))return visit(b.dataset.view);
 if(b=q('pane')){S.pane[pkey()]=b.dataset.pane;S.pos=null;render();const f=$(b.dataset.pane=='full'?'#unfull [data-pane]':'[data-pane]');if(f)f.focus({preventScroll:true});return}
 if(q('leave'))return leave();if(q('undo'))return S.open=='*wall'?pick(null):undo();if(b=q('hit'))return hit(hits(S.q)[+b.dataset.hit]);
 if(q('no')){S.ask=null;return render()}if(q('yes')){const k=S.ask;return run(k.id,k.a,1)}if(b=q('stop')){const j=S.jobs[b.dataset.stop];if(j.a.stop&&here(j))j.a.stop();else if(j.a.stop)j.a.stop();drop(j);render();const f=j.id=='pen'&&$('[data-pen]');if(f)f.focus();return}if(b=q('now'))return fire(S.jobs[b.dataset.now]);if(b=q('again')){const j=S.jobs[b.dataset.again];return send(j.id,j.a)}
 if(b=q('see')){const j=S.jobs[b.dataset.see];Object.assign(S,j.w,{path:[...j.w.path]});pick(j.id=='*'?null:j.id);const f=$('.blk button');if(f)f.focus({preventScroll:true});return}
 if(q('counter')){const e=hist().list[hist().cur];S.open=null;return run('*',e.back)}if(q('reload'))return wait0().again();if(q('cache')){delete S.st[S.app];return render()}if(q('fill')){const e=scr().empty(now(),arg());return run('*',e.act)}
 if(q('forget'))return run('set',{name:'記録を消す',check:{q:'変えた記録を消しますか',facts:[['消えるもの',`記録 ${hist().list.length-1} 件`],['残るもの','いまの中身']],note:'消したあとは、「戻す」で前に戻れません。',yes:'記録を消す',no:'残しておく',red:1},go:()=>{const h=hist();h.list=[{s:now(),t:clock(),at:0,p:0}];h.pt=[];h.cur=0;say('記録を消した')}});
 if(b=q('step')){const [id,k,n]=b.dataset.step.split('|'),v=V(now(),id+'|'+k),i=v.opts.findIndex(o=>o.t==v.v)+ +n;if(v.opts[i])put(id+'|'+k,v.opts[i]);return}
 if(b=q('opt')){if(e.detail&&Date.now()-tapAt<500)return;return opt(b)}
 if(b=q('more')){const k=b.dataset.more;if(k=='*find'&&S.open!=k)return openFind();S.pv=null;S.open=S.open==k?null:k;if(k[0]=='*')S.sel=null;render();return}
 if(b=q('act')){const [id,i]=b.dataset.act.split('|'),a=thing(now(),id).acts[i];if(id=='*')Object.assign(S,{sel:null,open:null});return run(id,a)}
 if(b=q('lim')){S.lim=+b.dataset.lim;return render()}if(q('off'))return back();if(b=q('go')){S.open=null;return go(+b.dataset.go)}
 if(b=q('set')){const [g,v]=b.dataset.set.split('/');set[g]=v;return render()}
 if(b=q('tap')){const a=scr().tap(now(),b.dataset.tap);S.sel=null;S.open=null;return change(a.set,a.said,a.key)}
 if(S.aim){const p=q('pick');if(p)aimAt(p.dataset.pick);return}
 if(b=q('into')){const [d,i]=b.dataset.into.split('|');if(S.many||(e.ctrlKey||e.metaKey)&&scr().many)return mark1(i,e.shiftKey);return enter(d,i,i)}
 if((b=q('pick'))&&scr().many&&(S.many||e.ctrlKey||e.metaKey))return mark1(b.dataset.pick,e.shiftKey);
 if(b=q('pick')){S.px=e.detail?e.clientX:0;const n=$$(`#body [data-pick="${b.dataset.pick}"]`).indexOf(b);return S.sel==b.dataset.pick&&S.nth==n&&!inC?pick(null):pick(b.dataset.pick,n)}
 if(S.many)return;if(!inC&&!e.target.closest('.dd,input,.blk,#side,#pen,#live')&&(S.sel||S.open))return pick(null);
 if((b=q('blank'))&&!S.sel&&scr().blank&&!inC){S.at=at0(b,e);const t=scr().blank(now(),S.at,arg());if(t)pick('@')}});
// 主役の中の場所。data-blank に書いた横幅の目盛りに直して、アプリへ渡す
const at0=(b,e)=>{b=b||$('#in');const r=b.getBoundingClientRect(),q=$('#slot').getBoundingClientRect(),k=(+b.dataset.blank||r.width)/r.width;return {x:(e.clientX-r.left)*k,y:(e.clientY-r.top)*k,k,l:e.clientX-q.left+$('#slot').scrollLeft,t:e.clientY-q.top+$('#slot').scrollTop}};
// まとめて選ぶ。Shift なら、前に選んだものからここまで
function mark1(id,shift){const m=S.many||[];if(shift&&S.last&&S.last!=id){const l=[...new Set($$('#in [data-pick],#in [data-into]').map(e=>e.dataset.pick||e.dataset.into.split('|')[1]))],a=l.indexOf(S.last),b=l.indexOf(id);if(a>=0&&b>=0)for(const x of l.slice(Math.min(a,b),Math.max(a,b)+1))if(!m.includes(x))m.push(x);S.many=m}else S.many=m.includes(id)?m.filter(x=>x!=id):[...m,id];S.last=id;Object.assign(S,{sel:null,open:null,pv:null,pos:null});if(!S.many.length)S.many=null;render();say(S.many?`${S.many.length} ${unit()}を選んでいます`:'選び終えた')}
function aimAt(id){const {a,from}=S.aim;if(!a.ok(id))return;S.aim=null;change(a.set(id),a.said(id));pick(from)}
// 決める前に見せる: 候補に重ねる（指はなぞる・キーは移る）と、決めた後の姿が主役に出る
const want=e=>{const o=e&&e.closest('[data-opt]'),g=e&&e.closest('.dd [data-go]'),a=e&&e.closest('[data-act]'),m=S.aim&&e&&e.closest('#in [data-pick]');if(m)return S.aim.a.ok(m.dataset.pick)?['m'+m.dataset.pick,S.aim.a.set(m.dataset.pick)]:[null,null];if(o){const [id,k,i]=o.dataset.opt.split('|');return [id+'|'+k+i,V(now(),id+'|'+k).opts[i].set]}if(g)return ['g'+g.dataset.go,s=>{for(const k in s)delete s[k];const x=hist().list[g.dataset.go]&&fresh(hist(),+g.dataset.go);if(x)Object.assign(s,structuredClone(x.s))}];if(a){const [id,i]=a.dataset.act.split('|'),x=thing(now(),id).acts[i];if(x&&x.set&&!x.still&&!x.post&&!x.check&&!x.wait&&!x.send&&!x.wall&&!x.turn)return ['a'+a.dataset.act,x.set]}return [null,null]};
// 引いて動かす: 5 px 動いたら始まる。離すまでは試し見で、Esc でやめられる
let dg=null,hold1=0;
const dragFn=(id,d)=>{const ids=S.many&&S.many.includes(id)?S.many:[id],l=ids.map(i=>scr().drag(now(),i,{...d,all:ids}));return l.some(x=>!x)?null:{set:x=>l.forEach(f=>f.set(x)),said:ids.length>1?`${ids.length} ${unit()}を動かした`:l[0].said}};
document.addEventListener('pointerdown',e=>{const b=e.target.closest('#in [data-drag]');clearTimeout(hold1);const p=e.pointerType!='mouse'&&on()&&scr().many&&!S.many&&!S.aim&&e.target.closest('#in [data-pick],#in [data-into]');if(p){const i=p.dataset.pick||p.dataset.into.split('|')[1];hold1=setTimeout(()=>{if(dg&&dg.on)return;dg=null;quiet=true;mark1(i)},480)}
 if(b&&!e.button&&scr().drag&&!S.aim)dg={id:b.dataset.drag,x:e.clientX,y:e.clientY,b:b.closest('[data-blank]'),p:e.pointerId}},true);
document.addEventListener('pointermove',e=>{if(!dg||dg.p!=e.pointerId){if(hold1&&e.pointerType!='mouse'&&Math.hypot(e.movementX||0,e.movementY||0)>3)clearTimeout(hold1);return}const dx=e.clientX-dg.x,dy=e.clientY-dg.y;if(!dg.on&&Math.hypot(dx,dy)<5)return;e.stopPropagation();clearTimeout(hold1);clearTimeout(wait);if(!dg.on){dg.on=1;if(S.sel)pick(null);R.classList.add('drg');dg.o=low()?$('#body'):$('#slot');dg.s0=dg.o.scrollTop;dg.R=$$('#in [data-pick]').filter(x=>x.dataset.pick!=dg.id).map(x=>[x.dataset.pick,x.getBoundingClientRect()]).reverse()}
 dg.e={clientX:e.clientX,clientY:e.clientY};aimDrag();if(!dg.t)dg.t=requestAnimationFrame(dragStep)},true);
// どこに重なっているかは、引き始めた時の並びで決める（動いた後の並びで決めると、行ったり来たりする）
function aimDrag(){const e=dg.e,a=at0(dg.b,e),y=e.clientY+dg.o.scrollTop-dg.s0,o=dg.R.find(([,r])=>e.clientX>=r.left&&e.clientX<=r.right&&y>=r.top&&y<=r.bottom);dg.f=dragFn(dg.id,{dx:(e.clientX-dg.x)*a.k,dy:(e.clientY-dg.y)*a.k,x:a.x,y:a.y,over:o&&o[0]})}
// 端まで引いたら、続きを送る
function dragStep(){if(!dg||!dg.on)return;dg.t=0;const q=dg.o.getBoundingClientRect(),v=dg.b?0:dg.e.clientY<q.top+40?-9:dg.e.clientY>q.bottom-40?9:0,t0=dg.o.scrollTop;if(v){dg.o.scrollTop+=v;if(dg.o.scrollTop!=t0){aimDrag();dg.t=requestAnimationFrame(dragStep)}}if(!dg.f)return;const s=structuredClone(now());dg.f.set(s);S.pv={key:'drag',s,hold:true};render()}
const endDrag=ok=>{const d=dg;dg=null;clearTimeout(hold1);if(!d||!d.on)return;R.classList.remove('drg');cancelAnimationFrame(d.t);S.pv=null;quiet=true;setTimeout(()=>quiet=false,0);if(ok&&d.f)change(d.f.set,d.f.said);else render()};
document.addEventListener('pointerup',()=>endDrag(1),true);document.addEventListener('pointercancel',()=>endDrag(0),true);
document.addEventListener('touchmove',e=>{if(dg&&dg.on)e.preventDefault()},{passive:false});
document.addEventListener('contextmenu',e=>{if(matchMedia('(pointer:coarse)').matches&&e.target.closest('#in [data-pick],#in [data-into]'))e.preventDefault()});
document.addEventListener('pointermove',e=>{if(dg&&dg.on)return;if(e.pointerType=='mouse'){if(S.pv&&S.pv.hold||S.typing)return;const [k,f]=want(e.target);clearTimeout(wait);if(!k)return S.pv&&preview(null);if(S.pv&&S.pv.key==k)return;wait=setTimeout(()=>preview(k,f),k[0]=='a'?260:60)}
 else if(scrub){const [k,f]=want(document.elementFromPoint(e.clientX,e.clientY));preview(k,f)}});
document.addEventListener('pointerdown',e=>{clearTimeout(wait);if(e.pointerType=='mouse')return;const o=e.target.closest('[data-opt]');if(!o)return;if(o.hasPointerCapture(e.pointerId))o.releasePointerCapture(e.pointerId);const [k,f]=want(o);scrub={k};preview(k,f)});
// 指は、離した時に決める（あとから届く click は数えない）
document.addEventListener('pointerup',e=>{if(!scrub)return;scrub=null;tapAt=Date.now();const el=document.elementFromPoint(e.clientX,e.clientY),o=el&&el.closest('[data-opt]');if(o)opt(o);else preview(null)});document.addEventListener('pointercancel',()=>{if(scrub){scrub=null;preview(null)}});
document.addEventListener('focusin',e=>{const o=e.target.closest('[data-opt]');if(o&&o.matches(':focus-visible'))preview(...want(o));else if(S.pv&&!S.pv.hold&&e.target.matches(':focus-visible'))preview(null)});
// 矢印キー: 主役がどんな形でも、その向きでいちばん近い「触れるもの」へ移る
function step(e,dx,dy){const R0=root(e),r=body(e),c=[(r.left+r.right)/2,(r.top+r.bottom)/2],l=$$(`${R0} [data-pick],${R0} [data-tap],${R0} [data-into]`).filter(x=>x!=e).map(x=>{const q=body(x),X=(q.left+q.right)/2-c[0],Y=(q.top+q.bottom)/2-c[1],a=X*dx+Y*dy,b=Math.abs(X*dy)+Math.abs(Y*dx);return [a>4?a+b*2.5:1e9,x]}).sort((a,b)=>a[0]-b[0]);if(l[0]&&l[0][0]<1e9)l[0][1].focus()}
document.addEventListener('keydown',e=>{const t=e.target,d={ArrowRight:[1,0],ArrowDown:[0,1],ArrowLeft:[-1,0],ArrowUp:[0,-1]}[e.key],o=t.closest('[data-opt],.dd button'),p=t.closest('#body [data-pick],#body [data-tap],#body [data-into]');
 if(t.matches('[data-pen]')&&e.key=='Enter'&&!e.shiftKey&&!e.isComposing&&e.keyCode!=229&&!matchMedia('(pointer:coarse)').matches){e.preventDefault();return sendPen()}
 if(e.key=='Escape'&&dg&&dg.on)return endDrag(0);
 if(d&&e.shiftKey&&t.closest('[data-drag]')&&scr().drag){e.preventDefault();const g=dragFn(t.closest('[data-drag]').dataset.drag,{dx:d[0]*10,dy:d[1]*10});if(g)change(g.set,g.said,'mv'+t.dataset.pick);return}
 if(S.many&&e.key=='a'&&(e.ctrlKey||e.metaKey)&&!t.matches('input,textarea')){e.preventDefault();S.many=things(now()).map(x=>x.id);return render()}
 if((e.key=='Enter'||e.key==' ')&&t.matches('#body [data-pick]')&&(S.many||S.aim)){e.preventDefault();return S.aim?aimAt(t.dataset.pick):mark1(t.dataset.pick,e.shiftKey)}
 if(t.matches('[data-q]')&&(d&&!d[0]||e.key=='Enter')){e.preventDefault();const l=Math.min(8,hits(S.q).length);if(d){S.hi=l?(S.hi+d[1]+l)%l:0;render()}else hit(hits(S.q)[S.hi]);return}
 if((e.key=='/'&&!t.matches('input,textarea'))||(e.key=='k'&&(e.ctrlKey||e.metaKey))){e.preventDefault();return openFind()}
 if(e.key=='Escape'){if(S.ask){S.ask=null;return render()}if(S.typing){S.typing=false;S.pv=null}if(S.open&&S.open[0]=='*'){const k=S.open;S.open=null;S.pv=null;render();const b=$(`.bar [data-more="${k}"]`);if(b)b.focus()}else if(S.sel)back();else if(S.aim){const f=S.aim.from;S.aim=null;S.pv=null;pick(f)}else if(S.many){S.many=null;render()}else if(pane()=='full'){S.pane[pkey()]='line';render()}else if(S.path.length&&on())leave()}
 else if(on()&&!t.closest('button:not([data-act]):not([data-leave]):not([data-pane]),input,textarea,[data-pick]')&&(whole(now()).acts||[]).some(a=>a.key==e.key)){e.preventDefault();run('*',whole(now()).acts.find(a=>a.key==e.key))}
 else if(d&&o){e.preventDefault();const l=$$('button',o.closest('.sg,.seg,.dd'));l[(l.indexOf(o)+d[0]+d[1]+l.length)%l.length].focus()}
 else if(d&&p&&!t.matches('input,textarea')){e.preventDefault();step(p,...d)}
 else if((e.key=='Enter'||e.key==' ')&&t.matches('[data-pick]')){e.preventDefault();pick(t.dataset.pick,$$(`#body [data-pick="${t.dataset.pick}"]`).indexOf(t));const v=$('#card input,#card [aria-pressed=true],#card button:not([data-off]):not(:disabled)');if(v)v.focus()}
 else if(e.key=='Enter'&&t.matches('[data-ask],[data-in]')&&(t.nodeName!='TEXTAREA'||e.ctrlKey||e.metaKey)&&!e.isComposing){e.preventDefault();const c=t.closest('#card'),bad=finish(t)===false;if(bad){const f=$('.bad');if(f){f.focus();f.select()}}else if(c)back();else t.blur()}
 else if((e.key=='z'||e.key=='y')&&(e.ctrlKey||e.metaKey)&&!S.typing){e.preventDefault();if(e.shiftKey||e.key=='y')go(hist().cur+1);else if(hist().cur)undo()}});
// 書く: 書いている間も主役に出て、Enter か、ほかへ移ると決まる
const read=f=>f.matches('[data-ask]')?V(now(),f.dataset.ask).read(f.value):V(now(),f.dataset.in).read(f.value);
document.addEventListener('input',e=>{const f=e.target;if(f.matches('[data-pen]')){S.draft[pid(S)]=f.value;const b=$('[data-sendpen]');if(b)b.disabled=!f.value.trim();return grow()}if(f.matches('[data-seek]')){f.style.setProperty('--p',f.value/f.max*100+'%');clearTimeout(S.skt);S.skt=setTimeout(()=>turn(A().live(now()).seek(+f.value)),120);return}if(f.matches('[data-q]')){S.q=f.value;S.hi=0;return render()}S.typing=true;S.err=null;const r=read(f);if(!r||r.err){S.pv=null;return render()}const s=structuredClone(now());r.set(s);S.pv={key:'in',s,hold:true};render()});
function finish(f){if(!S.typing)return;const r=read(f);S.typing=false;S.pv=null;if(r&&r.err){S.err={key:f.dataset.ask||f.dataset.in,msg:r.err,v:f.value,card:!!f.closest('#card')};say(r.err);render();return false}if(r)put(f.dataset.ask||f.dataset.in,r);else render()}
document.addEventListener('focusout',e=>{if(e.target.matches('[data-ask],[data-in]'))finish(e.target)});
document.addEventListener('scroll',e=>{if(e.target.id=='body')e.target.classList.toggle('sc',e.target.scrollTop>40);if((e.target.id=='slot'||e.target.className=='s2')&&S.sel&&!low()){if(hold){hold=false;return}S.pos=null;place($('#card'))}const x=low()?$('#body'):$('#slot');if(S.newer&&e.target==x&&x.scrollHeight-x.scrollTop-x.clientHeight<48){S.newer=0;$('#newer').hidden=true}},true);
// アプリを足す。土台は、アプリの名前も中身の形も知らない
function add(k,a){APPS[k]=a;if(!a.screens)a.screens=[{...a,id:'main',name:a.main,load:null}];a.screens.forEach(x=>{x.name=x.name||x.main});for(const d in a.deep||{})a.deep[d].id=d;H[k]={list:[{s:a.first(),t:'8:00',at:0,p:0}],cur:0,pt:[]};(a.seed||[]).forEach(([f,said,t])=>{const s=structuredClone(H[k].list[H[k].cur].s);f(s);H[k].list.push({s,said,t,at:0,p:0});H[k].cur++})}
function start(id){for(const k in APPS)add(k,APPS[k]);S.app=id;S.view=APPS[id].screens[0].id;addEventListener('resize',()=>{S.pos=null;render()});render();R.dataset.ok=1}
