// KM2 の土台。どのアプリも使うものだけを持つ: 行き先・いまの状態・次に押す所・戻す・うまくいかないとき。
// ほかのしくみは部品（parts.js）、よくある画面の形は型（kata.js）にある。土台だけでも動く。
//   アプリ  first() はじめの中身    screens 画面の並び（1 つなら直に書いてよい）    deep 奥の画面
//   画面    draw(s,box,id) 主役を描く    whole(s,id) いまの状態と、次に押す所    side(s,id) 内訳    things(s,id) 触れるもの    empty(s,id) 何もないとき    has(s,id) まだあるか
//   すること  set 変える（戻せる）    turn 見る所を変えるだけ（記録しない）    open 奥を開く    view ほかの画面へ
//             check 確かめてから    wait 少し待ってから    send 通信する    wall 戻せない理由（back に代わりにできること）    sub いちばんに押してほしいものではない
//   主役に付ける印  data-into="奥の画面|id" 開く    data-act="id|番号" 行う    data-tap 押して足す
//   外から届いた変化は arrive(アプリ, 変え方) で渡す。人の「戻す」では消えない
const $=(q,r=document)=>r.querySelector(q),$$=(q,r=document)=>[...r.querySelectorAll(q)],R=document.documentElement;
const D=n=>Math.round(n).toLocaleString('en-US'),yen=n=>D(n)+' 円',esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
// 部品の差し込み口。ho は最初に答えた 1 つ、all は全部、cat は全部の文字をつなぐ
const P=[],part=o=>P.push(o),ho=(n,...a)=>{for(const p of P)if(p[n]){const x=p[n](...a);if(x)return x}},all=(n,...a)=>{for(const p of P)if(p[n])p[n](...a)},cat=(n,...a)=>P.map(p=>p[n]&&p[n](...a)||'').join('');
const APPS={},H={},S={app:null,view:null,path:[],sel:null,nth:0,open:null,pv:null,pos:null,show:false,pane:{},ask:null,jobs:[],err:null,st:{},net:'ok',unsent:0,sent:0},set={theme:'light',size:'n'};
const A=()=>APPS[S.app],hist=()=>H[S.app],now=()=>fresh(hist(),hist().cur).s,shown=()=>S.pv?S.pv.s:now(),low=()=>innerWidth<=900,J=JSON.stringify;
// いまの画面。一覧は、はじめの画面のものを並べる
// 記録の 1 つ 1 つは、その時の中身を持つ。ページ送りや、外から届いた変化は pt にためておき、その時の中身を使う時に足す。だから「戻す」で消えない
function fresh(h,i){const e=h.list[i];if(e.p<h.pt.length){let s=e.s;for(;e.p<h.pt.length;e.p++){const c=structuredClone(s);try{h.pt[e.p](c);s=c}catch(x){}}e.s=s}return e}
const on=()=>!!gate()||A().screens.some(x=>x.id==S.view),deepAt=()=>on()&&!gate()?S.path[S.path.length-1]:null,gate=()=>ho('gate')||null,scr=()=>{const a=A(),p=deepAt(),g=gate();if(g)return g;return p?a.deep[p.s]:a.screens.find(x=>x.id==S.view)||a.screens[0]},arg=()=>(deepAt()||{}).id;
const whole=s=>scr().whole(s,arg()),things=s=>scr().things?scr().things(s,arg()):[],thing=(s,id)=>id==null?null:id=='*'?whole(s):ho('thing',s,id)||things(s).find(t=>t.id==id),unit=()=>scr().unit||'件';
const two1=()=>{const d=deepAt(),p=d&&S.path.length==1&&A().screens.find(x=>x.id==d.v);return p&&p.split&&!low()&&innerWidth>=1160?p:null},pkey=()=>S.app+'/'+(two1()||scr()).id,pane=()=>on()?S.pane[pkey()]||(two1()||scr()).pane||'open':'none',pid=w=>[w.app,w.view,...w.path.map(x=>x.s+':'+x.id)].join('/'),spotNow=()=>({app:S.app,view:S.view,path:[...S.path]}),here=j=>pid(j.w)==pid(S),jobAt=id=>S.jobs.find(j=>j.id==id&&here(j)),busy=()=>S.jobs.some(j=>j.st=='run'&&j.w.app==S.app),wait0=()=>S.st[pid(S)]||S.st[S.app],gone=s=>!!(deepAt()&&scr().has&&!scr().has(s,arg()));
const leaving=()=>!!S.pv&&S.pv.key[0]!='g'&&gone(S.pv.s)&&!gone(now()),seen=()=>leaving()?now():shown();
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
function undo(){const h=hist();if(busy())return say('送り終わるまで、戻せません');if(h.cur&&h.cur==lo()){const b0=h.list[h.cur].back;if(b0&&b0.direct)return run('*',b0);pick(null);S.open='*wall';render();const b=$('.dd button');if(b)b.focus()}else go(h.cur-1)}
const put=(key,o)=>{hist().used=1;const [id,k]=key.split('|'),t=thing(now(),id);if(t.vals.find(v=>v.k==k).turn)return turn(o.set);change(o.set,o.said||`${id=='*'?'':t.name+'の'}${k}を ${o.t}にした`,key)};
// 「いま」の面で変わった数と、増えた行だけを短く色づける。画面を移ったときは出さない
let lit0=null;const calm=()=>matchMedia('(prefers-reduced-motion:reduce)').matches,LIT='.s1 strong,.tr b,.rw>span,.rw em,nav em',lit=n=>{const e=n&&n.closest&&n.closest(LIT);if(e&&lit0&&!lit0.includes(e))lit0.push(e)};
function glow(){const l=lit0||[];lit0=null;for(const e of l)if(e.isConnected)e.animate([{backgroundColor:'color-mix(in srgb,var(--mid) 45%,transparent)'},{backgroundColor:'transparent'}],{duration:900,easing:'ease-in'})}
// いまの DOM を、新しい中身に合わせて直す（作り直さないので、指とキーの位置が残る）
function morph(a,b){if(a.nodeType!=b.nodeType||a.nodeName!=b.nodeName){a.replaceWith(b);return}
 if(a.nodeType!=1){if(a.nodeType==3&&a.data!=b.data){a.data=b.data;lit(a.parentNode)}return}
 for(const x of [...a.attributes])if(!b.hasAttribute(x.name)&&x.name!='style')a.removeAttribute(x.name);if(a.hasAttribute('style')&&!b.hasAttribute('style'))a.removeAttribute('style');for(const x of [...b.attributes])if(a.getAttribute(x.name)!=x.value)a.setAttribute(x.name,x.value);if(a.nodeName=='INPUT'&&(document.activeElement!=a||!S.typing))a.value=b.getAttribute('value')||'';if(a.nodeName=='TEXTAREA'){if(document.activeElement!=a||!S.typing){if(a.value!=b.textContent)a.value=b.textContent;a.defaultValue=b.textContent}return}kids(a,b)}
function kids(a,b){const key=n=>n.nodeType==1?n.getAttribute('data-k'):null,old=[...a.childNodes],by=new Map,free=old.filter(n=>!key(n));let at=a.firstChild;
 for(const n of old)if(key(n))by.set(key(n),[...(by.get(key(n))||[]),n]);  // 同じ名前の行が 2 つあっても、消し残さない
 for(const n of [...b.childNodes]){const k=key(n);let m=k&&by.has(k)?by.get(k).shift():null;if(!k){const i=free.findIndex(o=>o.nodeName==n.nodeName);if(i>=0)m=free.splice(i,1)[0]}
  if(m){if(m!=at)a.insertBefore(m,at);else at=at.nextSibling;morph(m,n)}else{a.insertBefore(n,at);if(lit0&&k&&n.matches('.rw'))lit($('span',n))}}
 for(const n of [...[...by.values()].flat(),...free])if(n.parentNode==a)n.remove()}
const fill=(el,h)=>{const t=document.createElement('template');t.innerHTML=h;wrong(t.content);kids(el,t.content);return el};
// ---- 操作の部品 ----
const emw=t=>[...String(t)].reduce((n,c)=>n+(c.charCodeAt(0)<256?.56:1),0),cw1=o=>emw(o.s||o.t)+(o.n!=null?.8+String(o.n).length*.5:0)+1.1,room=v=>(low()?innerWidth-(v.main?32:120):v.main?560:innerWidth<=1180?260:280)/(set.size=='b'?low()?19:15:low()?16:15),cell=v=>Math.max(...v.opts.map(cw1))-(low()?.5:.2),fits=v=>v.opts.reduce((n,o)=>n+Math.max(low()?2.75:2.3,cw1(o))+(v.main?1:0),0)<=room(v),row1=v=>fits(v)||v.opts.length*cell(v)<=room(v);
const chips=(key,v)=>`<span class="sg ${fits(v)?'':'mat'}" style="--w:${cell(v).toFixed(1)}em" role="group" data-n="${v.opts.length}" aria-label="${key.split('|')[1]}">${v.opts.map((o,i)=>`<button class="c ${S.pv&&S.pv.key==key+i?'see':''}" data-opt="${key}|${i}" aria-pressed="${v.multi?!!o.on:o.t==V(now(),key).v}" ${v.multi&&!o.on&&o.n===0?'disabled':''} ${o.s?`aria-label="${esc(o.t)}"`:''}>${esc(o.s||o.t)}${o.n!=null?`<small>${o.n}</small>`:''}</button>`).join('')}</span>`;
// 候補が 8 つまでなら全部並べる（一覧だけは − と ＋ に縮める）。多いものと、スマホで 1 行に収まらない順の値は − と ＋、割合は棒
function ctl(id,v,small){const key=id+'|'+v.k,i=(v.opts||[]).findIndex(o=>o.t==v.v);if(v.ro)return `<span class="vv ro">${esc(v.v)}</span>`;
 if(v.ask)return `<input class="ty" data-ask="${key}" value="${esc(v.raw||'')}" aria-label="${v.k}" inputmode="${v.num?'numeric':'text'}" autocomplete="off">`;
 if(v.bar)return `<span class="br"><span class="seg" role="group" aria-label="${v.k}">${v.opts.map((o,n)=>n?`<button data-opt="${key}|${n}" class="${n<=i?'in':''}" aria-label="${o.t}" aria-pressed="${n==i}"></button>`:'').join('')}</span><b>${esc(v.v)}</b></span>`;
 if(v.seq&&(small||v.opts.length>8||low()&&!row1(v)))return `<span class="sp"><button class="sb" data-step="${key}|-1" aria-label="${v.k}を減らす" ${i<=0?'disabled':''}>−</button><button class="vv" data-more="${key}" aria-expanded="${S.open==key}"><span class="t">${esc(v.v||'いろいろ')}</span></button><button class="sb" data-step="${key}|1" aria-label="${v.k}を増やす" ${i<0||i>=v.opts.length-1?'disabled':''}>＋</button></span>`;
 return chips(key,v)}
const KEY=(n=>/Mac|iPhone|iPad/.test(n)?'⌘ + Enter':'Ctrl + Enter')(navigator.platform||''),act=(id,a,i,c='')=>`<button class="a ${base1&&id=='*'?'':c}" ${c=='go'&&!base1&&!low()?`title="${KEY} でも押せます"`:''} data-act="${id}|${i}">${a.name}</button>`,goBtn=()=>{const l=whole(shown()).acts||[],no=!!ho('none',shown());return l.length?`<div class="gs">${l.map((a,i)=>act('*',a,i,i||a.sub||no?'':'go')).join('')}</div>`:''};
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
// 「いま」の面: 上に いまの状態、中に その内訳、下に 次に押す所。どのアプリでも同じ順
const f1=v=>`<div class="f1"><i>${v.k}</i>${ctl('*',V(now(),'*|'+v.k))}</div>`,foot=w=>`${w.vals.map(f1).join('')}${w.note||''}${goBtn()}`;
// 広い画面では、一覧から開いた中身の隣に、もとの一覧を残す（並べる型の、行の並びだけ）
const two0=()=>on()&&pane()!='full'?two1():null;
// もとの一覧の側として行う。ほかの画面へ移らなければ、開いているものへ戻る
let base1=false;
function asList(f){const p=S.path,v=S.view,z=S.path=[];base1=true;S.hold={p,z,v};try{return f()}finally{base1=false;back1()}}
const back1=()=>{const h=S.hold;if(h){if(S.path==h.z&&!h.z.length&&S.view==h.v)S.path=h.p;S.hold=null}base1=false};
const inSide=(e,f)=>e.target&&e.target.closest&&e.target.closest('#side')&&two0()?asList(f):f();
const big=t=>low()&&t.length>16?esc(t):esc(t).replace(/(^|[^0-9.,:])([0-9][0-9.,:]*)(?= )/g,'$1<strong>$2</strong>');
function side(){if(!on())return ['','','',''];const w0=wait0(),p=deepAt(),line=pane()!='open',par=p&&(S.path.length>1?A().deep[S.path[S.path.length-2].s].name:(A().screens.find(x=>x.id==S.view)||{}).name);
 const tools=`${p?`<button data-leave>${ic('arrow-left')}${esc(par)}</button>`:''}<button class="fd0" data-pane="${line?'open':'line'}" title="${line?'内訳を出す':'たたむ'}" aria-label="「いま」の面を${line?'ひらく':'たたむ'}">${ic(line?'chevron-right':'chevron-left')}</button>${p?`<b class="tt">${esc(whole(now()).name)}</b>`:''}${w0||gone(shown())?'':cat('tool',p)}${line||scr().wide?`<button class="ex" data-pane="full" title="主役だけにする" aria-label="主役だけにする">${ic('expand')}</button>`:''}`;
 if(w0&&(w0.show||w0.kind=='fail'))return [tools,`<h1>${esc(A().name||scr().name)}</h1>`,'',''];
 if(!w0&&!ho('narrow')&&(gone(seen())||scr().empty&&scr().empty(seen(),arg())))return [tools,`<h1>${esc(p?whole(now()).name:scr().name)}</h1>`,'',''];
 const x=ho('side',tools);if(x)return x;
 const s=seen(),w=whole(s),pv=S.pv&&S.pv.key!='in',o=pv?whole(now()):w,h=w.html||(p?esc:big)(w.name);
 return [tools,`<h1>${h}</h1>${say1(w,pv,o)}${!pv&&scr().hint&&!hist().used?`<p class="hint">${esc(scr().hint)}</p>`:''}`,cat('inner',s)+(scr().side?scr().side(s,arg(),{low:low()}):''),blk('*')||ho('foot',w,line)||foot(w)]}
const say1=(w,pv,o)=>pv?`<p><span class="try">試し見</span>${o.name!=w.name?'いまは '+esc(o.name):gone(shown())?'ここから出ます':''}</p>`:`<p>${esc(w.sub||'')}</p>`;
function head(){const s=seen(),w=whole(s),pv=S.pv&&S.pv.key!='in',W0=wait0();return `<div class="ht"><h1>${w.html||esc(w.name)}</h1>${scr().wide?`<button data-pane="full" title="主役だけにする" aria-label="主役だけにする">${ic('expand')}</button>`:''}<button data-leave title="閉じる" aria-label="閉じて、${esc(two1().name)}に戻る">${ic('dismiss')}</button></div>${say1(w,pv,pv?whole(now()):w)}${W0?'':`<div class="ha">${blk('*')||foot(w)}</div>`}`}
// 行き先。PC は 6 つまで、スマホは 3 つまで帯に並べ、残りは「ほか」に入れる
const dest=()=>gate()?[[S.view,gate().name,gate().icon,0]]:[...A().screens.map(x=>[x.id,x.name,x.icon,x.n?x.n(now()):0]),...P.flatMap(p=>p.dests?p.dests():[]),['set','設定','settings',0]],cnt0=(n,u='件')=>n?`<em>${n}<span class="vh"> ${u}</span></em>`:'',shut=()=>low()?3:6;
function edge(){const h=hist(),e=h.list[h.cur],o=S.open||'',d=dest(),n=shut(),ph=low(),tabs=ph?d.filter(x=>x[0]!='set').slice(0,3):d.slice(0,n),rest=d.filter(x=>!tabs.includes(x)),exp=k=>`data-more="${k}" aria-expanded="${o==k}"`,L=lo();
 const log=()=>`<div class="dd" data-for="*log">${h.list.map((x,i)=>i<L?'':`<button data-go="${i}" aria-pressed="${i==h.cur}" class="${S.pv&&S.pv.key=='g'+i?'see':''}"><small>${x.t}</small>${i?esc(x.said):'はじめ'}</button>`).reverse().join('')}${L?`<p>これより前には戻せません。${esc(h.list[L].wall)}</p>`:''}</div>`;
 return `<div class="bar">${ph?'':`<b class="nm0">${esc(A().app||A().title)}</b>`}<nav aria-label="行き先">${tabs.map(([k,n,i,c])=>`<button data-view="${k}" ${S.view==k?'aria-current="page"':''}>${ic(i)}<span>${n}</span>${cnt0(c)}</button>`).join('')}${rest.length?`<button ${exp('*more')} ${rest.some(x=>x[0]==S.view)?'aria-current="page"':''}>${ic('more')}<span>ほか</span>${cnt0(rest.reduce((n,x)=>n+x[3],0))}</button>`:''}</nav>
 <div class="hs" ${gate()?'hidden':''}>${cat('bar',exp)}${h.cur&&!ph?`<button class="last" ${exp('*log')} aria-label="変えた記録">${ic('history')}<span class="lg">${esc(e.said)}</span><span class="sh">記録</span></button>`:''}<button ${exp('*wall')} data-undo ${h.cur&&!busy()?'':'disabled'}>${ic('undo')}戻す</button>${ph?'':`<button data-go="${h.cur+1}" ${h.cur<h.list.length-1?'':'disabled'}>${ic('redo')}やり直す</button>`}</div></div>
 ${S.net=='off'?`<div class="net">${ic('offline')}つながっていません。${S.unsent?`${S.unsent} 件は、つながったら送ります`:'変えたことは残ります'}</div>`:S.sent?`<div class="net">${ic('check')}つながりました。${S.sent} 件を送りました</div>`:''}${away()}${cat('strip')}
 ${o=='*log'?log():o=='*wall'?`<div class="dd msg" data-for="*wall"><p><b>これより前には戻せません</b><br>${esc(e.wall)}</p>${e.back?`<button class="a" data-counter>${esc(e.back.name)}</button><p>${esc(e.back.note||'')}</p>`:''}</div>`:o=='*more'?`<div class="dd" data-for="*more">${rest.map(([k,n,i,c])=>`<button data-view="${k}" aria-pressed="${S.view==k}">${ic(i)}${n}${cnt0(c)}</button>`).join('')}${ph?`<hr><button data-more="*log" ${h.cur?'':'disabled'}>${ic('history')}変えた記録</button><button data-go="${h.cur+1}" ${h.cur<h.list.length-1?'':'disabled'}>${ic('redo')}やり直す</button>`:''}</div>`:ho('drop',o)||''}`}
// 開いている途中・開けない・何もない。主役の場所に、理由と、次にできることを出す
function state0(){const w=wait0(),e=!w&&gone(seen())?{title:'この時は、まだありません'}:!w&&scr().empty&&scr().empty(seen(),arg())||!w&&ho('none',shown());
 if(w)return w.kind=='wait'?w.show?`<div class="st0"><h2>開いています</h2>${prog(w.p)}</div>`:null:`<div class="st0" role="alert"><h2>${ic('warning')}開けませんでした</h2><p>${esc(w.why)}。${w.first?'':'前に開いたときの中身なら、見られます。'}</p><div class="gs"><button class="a go" data-reload>もう一度開く</button>${w.first?'':'<button class="a" data-cache>前の中身を見る</button>'}</div></div>`;
 return e?`<div class="st0"><h2>${esc(e.title)}</h2><p>${esc(e.text||'')}</p>${e.act?`<div class="gs"><button class="a go" data-fill>${esc(e.act.name)}</button></div>`:e.btn?`<div class="gs">${e.btn}</div>`:''}</div>`:null}
function auto(){const x=ho('auto');if(x)return x;
 const o=(g,l)=>`<span class="sg">${l.map(([v,n])=>`<button class="c" data-set="${g}/${v}" aria-pressed="${set[g]==v}">${n}</button>`).join('')}</span>`;
 return `<div class="auto"><h2>設定</h2><div class="lr"><b>明るさ</b>${o('theme',[['light','明るい'],['dark','暗い']])}</div><div class="lr"><b>文字の大きさ</b>${o('size',[['n','ふつう'],['b','大きい']])}</div><div class="lr"><b>変えた記録</b>${blk('set')||`<span>${hist().list.length-1} 件</span>${hist().list.length>1?'<button class="a" data-forget>記録を消す</button>':''}`}</div>${low()?'':`<div class="lr"><b>キー</b>${[['次に押す所',KEY],['戻す',KEY.replace('Enter','Z')],['探す','/'],['隣のものへ','矢印']].map(([a,b])=>`<span><i>${a}</i>${b}</span>`).join('')}</div>`}</div>`}
// ---- 動かす ----
const drop=j=>{clearInterval(j.T);S.jobs=S.jobs.filter(x=>x!=j)},job=(id,a,st)=>{const o=jobAt(id);if(o)drop(o);const j={id,a,st,w:spotNow()};S.jobs.push(j);return j};
// ok: 1 は確かめた後、2 は待ち終わった後
function run(id,a,ok){
 if(ho('run',id,a))return;if(a.view)return visit(a.view);all('ran',id);if(a.open)enter(a.open,a.id);if(a.at){const f=$(a.at);if(f){if(!a.open)f.scrollIntoView({block:'center'});f.focus()}return}if(a.open)return;if(a.turn&&!a.send)return turn(a.set);
 if(a.check&&!ok){S.pv=null;S.open=null;S.ask={id,a,w:spotNow()};render();const b=$('.blk [data-no]');if(b)b.focus({preventScroll:true});return}
 S.ask=null;if(a.wait&&ok!=2){S.pv=null;S.open=null;const j=job(id,a,'count');j.left=a.wait;j.T=setInterval(()=>{if(--j.left<=0)fire(j);else render()},1000*(window.FAST||1));render();const b=$('.blk [data-stop]');if(b)b.focus({preventScroll:true});return}
 if(a.post)return ho('post',a);if(a.send)return send(id,a);fin(a)}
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
function setNet(n){if(S.net=='off'&&n!='off'&&S.unsent){S.sent=S.unsent;S.unsent=0;setTimeout(()=>{S.sent=0;render()},5000)}S.net=n;render();all('net',n)}
// 奥へ進む・戻る。戻ったら、見ていた所と、開いたものに戻る
const spot=()=>[$('#slot').scrollTop,$('#body').scrollTop],toSpot=p=>{$('#slot').scrollTop=p[0];$('#body').scrollTop=p[1]};
const rowY=(q,id)=>{const e=$$(q+' [data-into]').find(e=>e.dataset.into.endsWith('|'+id)),r=e&&e.getBoundingClientRect(),b=$('#body').getBoundingClientRect();return r&&r.height&&r.bottom>b.top&&r.top<b.bottom?r.top:null},keepY=(box,q,id,y)=>{const e=$$(q+' [data-into]').find(e=>e.dataset.into.endsWith('|'+id));if(!e)return;/* 押した行は、押した所の下に残す。上の端で行が切れない位置に寄せる */const r=e.getBoundingClientRect(),b=$(box).getBoundingClientRect();if(y!=null){if(Math.abs(r.top-y)<1)return;const B=$(box),py=S.py||y+24;B.scrollTop+=r.top-y;if(box=='#lst'){const t0=B.scrollTop,h=$('h2',B),top=b.top+(h?h.offsetHeight:0),l=$$('.kr',B).map(x=>t0+x.getBoundingClientRect().top-top).filter(t=>y-(t-t0)<=py-6&&y-(t-t0)+r.height>=py+6).sort((a,c)=>Math.abs(a-t0)-Math.abs(c-t0));if(t0&&l.length)B.scrollTop=Math.round(l[0])}}else if(r.top<b.top+48||r.bottom>b.bottom)$(box).scrollTop+=r.top-b.top-b.height/3};
function enter(s,id,from,y){const d=deepAt()||S.hold&&S.hold.p[0],in2=two0()||S.hold,y0=low()?null:y!=null?y:rowY(in2?'#lst':'#in',id);S.flow=y!=null||!!in2&&S.flow;S.ask=null;all('reset');if(d&&d.s==s)S.path=[...(S.hold?S.hold.p:S.path).slice(0,-1),{...d,id,from:from||d.from}];else S.path.push({s,id,v:S.view,from:from||S.sel,at:spot()});if(!on())S.view=A().screens[0].id;S.sel=null;if(scr().seen)hist().pt.push(scr().seen(id));pick(null);need();if(!scr().stick)toSpot([0,0]);if(two0())keepY('#lst','#lst',id,y0);say(whole(now()).name);const c=$('#lst [aria-current]'),b=c||$('[data-leave]');if(b)b.focus({preventScroll:true})}
function leave(){const y0=two0()?rowY('#lst',arg()):null;S.ask=null;all('reset');const p=S.path.pop();S.view=p.v;pick(null);toSpot(p.at);if(y0!=null&&rowY('#in',p.id)==null)keepY('#slot','#in',p.id,y0);const e=p.from&&$(`#in [data-pick="${p.from}"],#in [data-into$="|${p.from}"]`);if(e)e.focus({preventScroll:true})}
function visit(v){S.flow=0;S.view=v;S.path=[];S.ask=null;all('reset');pick(null);need();if(!scr().stick||!on())toSpot([0,0])}
const KEYS=['data-act','data-opt','data-step','data-more','data-ask','data-tap','data-view','data-in','data-go','data-undo','data-leave','data-pane','data-yes','data-no','data-into'],mark=f=>f&&KEYS.map(k=>f.getAttribute&&f.getAttribute(k)!=null&&`[${k}="${CSS.escape(f.getAttribute(k))}"]`).find(Boolean);
// 書いたものが読めないとき: 欄のすぐ下に理由を出し、書いたものは残す
function wrong(n){if(S.err)$$(`[data-ask="${S.err.key}"],[data-in="${S.err.key}"]`,n).forEach(e=>{e.classList.add('bad');if(e.nodeName=='TEXTAREA')e.textContent=S.err.v;else e.setAttribute('value',S.err.v);e.setAttribute('aria-invalid','true');e.setAttribute('aria-describedby','er');e.insertAdjacentHTML('afterend',`<p class="er" id="er">${esc(S.err.msg)}</p>`)})}
const put2=(el,h)=>{const t=document.createElement('template');t.innerHTML=h;all('paint',t.content);wrong(t.content);kids(el,t.content)};
function render(again){if(mute)return;back1();all('before');while(S.path.length&&on()&&gone(now())){const p=S.path.pop();S.view=p.v;S.sel=null}
 const c=R.classList,sc=on(),pn=pane(),B=$('#body');c.toggle('dark',set.theme=='dark');c.toggle('big',set.size=='b');c.toggle('pv',!!S.pv);c.toggle('mine',sc&&!!ho('mine'));c.toggle('full',pn=='full');all('cls',c);B.className=(sc?pn=='open'?'':'line':'solo')+(B.scrollTop>40&&low()?' sc':'')+(two0()?' two':'');
 const f=document.activeElement,fk=mark(f),fp=f&&f.closest&&(['#card','#edge','#side','#hd','#lst','#pen'].find(q=>f.closest(q))||'#in')+' ',sl=$('#slot'),I=$('#in');fill($('#unfull'),pn=='full'?`${wait0()||gone(shown())?'':goBtn()}<button class="a" data-pane="line">${ic('collapse')}もとの表示</button>`:'');
 const x={sc,pn,B,I,sl,C:$('#card'),ro:low()?B:sl};all('pre',x);
 const tw=two0(),me=S.app+'/'+S.view+(tw?'':S.path.map(x=>'/'+x.s+x.id).join());lit0=calm()||S.me!=me||wait0()?null:[];S.me=me;(tw?asList(side):side()).forEach((h,i)=>put2($('.s'+i),h));put2($('#hd'),tw?head():'');const H0=i=>$('.s'+i).offsetHeight;if(low()&&H0(3))S.h3=H0(3);
 const LS=$('#lst');LS.classList.toggle('flow',!!tw&&!!S.flow);const nx=tw&&asList(()=>ho('none',shown()));put2(LS,!tw?'':nx?`<p class="no0">${esc(nx.title)}</p>`:tw.draw(shown(),{w:LS.clientWidth,h:LS.clientHeight,two:arg()}));
 const box=x.box={w:sl.clientWidth,h:!low()?sl.clientHeight:pn=='full'?B.clientHeight:Math.max(Math.round(innerHeight*.44),sc&&scr().wide?B.clientHeight-(deepAt()?H0(0):0)-H0(1)-(S.h3||0)-$('#pen').offsetHeight-(scr().side?104:0):0),low:low()};
 const st=x.st=sc?state0():null,sd=tw&&!st&&scr().side?scr().side(seen(),arg(),{low:false,two:true}):'',tb=sc&&!st?cat('tail')+(sd?`<div class="ft" data-k="*ft">${sd}</div>`:''):'';I.inert=S.jobs.some(j=>j.st=='run'&&j.show&&here(j));I.style.gridTemplateRows=tb?tw?'auto auto':'1fr auto':'';I.classList.toggle('out',sc&&leaving());put2(I,st||(sc?scr().draw(seen(),box,arg())+tb:auto()));fill($('#edge'),edge());const br=$('.bar');if(!low()&&br.scrollWidth>br.clientWidth)br.classList.add('nn');glow();fill(x.C,ho('card')||'');R.style.setProperty('--eh',$('#edge').offsetHeight+'px');
 I.style.paddingBottom='';if(pn=='full'&&!low()&&I.scrollHeight>sl.clientHeight+1)I.style.paddingBottom='88px';
 if(again!==true&&(sl.clientWidth!=box.w||!low()&&sl.clientHeight!=box.h))return render(true);
 const dd=$('.dd');if(dd&&!low()){const b=$(`.bar [data-more="${dd.dataset.for}"]`).getBoundingClientRect();dd.style.left=Math.max(12,Math.min(b.left,innerWidth-dd.offsetWidth-24))+'px'}
 all('post0',x);if(scr().wire&&sc&&!st)scr().wire(I,box);all('done',x);
 if(fk&&document.activeElement!=f){const g=$(fp+fk)||$(fk);if(g&&!g.disabled)g.focus({preventScroll:true})}}
// 触ったものを選ぶ。null なら、選ぶのをやめる
function pick(id,nth=0){if(S.err&&S.err.card)S.err=null;if(S.ask&&S.ask.id!='*'&&S.ask.id!='set'&&S.ask.id!=id)S.ask=null;Object.assign(S,{sel:id,nth,open:null,pv:null,pos:null});render();const a=id&&!matchMedia('(pointer:coarse)').matches&&$('#card [data-ask]');if(a){a.focus();a.select()}}
let scrub=null,quiet=false,wait,tapAt=0;
const opt=b=>{const [id,k,i]=b.dataset.opt.split('|');if((S.open||'').startsWith('*|'))S.open=null;put(id+'|'+k,V(now(),id+'|'+k).opts[i])};
document.addEventListener('click',e=>inSide(e,()=>{const q=k=>e.target.closest(`[data-${k}]`);let b;if(quiet){quiet=false;return}
 const inC=e.target.closest('#card');if(ho('click',e,q,inC))return;
 if(b=q('view'))return visit(b.dataset.view);
 if(b=q('pane')){S.pane[pkey()]=b.dataset.pane;S.pos=null;render();const f=$(b.dataset.pane=='full'?'#unfull [data-pane]':'[data-pane]');if(f)f.focus({preventScroll:true});return}
 if(q('leave'))return leave();if(q('undo'))return S.open=='*wall'?pick(null):undo();
 if(q('no')){S.ask=null;return render()}if(q('yes')){const k=S.ask;return run(k.id,k.a,1)}if(b=q('stop')){const j=S.jobs[b.dataset.stop];if(j.a.stop&&here(j))j.a.stop();else if(j.a.stop)j.a.stop();drop(j);render();const f=j.id=='pen'&&$('[data-pen]');if(f)f.focus();return}if(b=q('now'))return fire(S.jobs[b.dataset.now]);if(b=q('again')){const j=S.jobs[b.dataset.again];return send(j.id,j.a)}
 if(b=q('see')){const j=S.jobs[b.dataset.see];Object.assign(S,j.w,{path:[...j.w.path]});pick(j.id=='*'?null:j.id);const f=$('.blk button');if(f)f.focus({preventScroll:true});return}
 if(q('counter')){const e=hist().list[hist().cur];S.open=null;return run('*',e.back)}if(q('reload'))return wait0().again();if(q('cache')){delete S.st[S.app];return render()}if(q('fill')){const e=scr().empty(now(),arg());return run('*',e.act)}
 if(q('forget'))return run('set',{name:'記録を消す',check:{q:'変えた記録を消しますか',facts:[['消えるもの',`記録 ${hist().list.length-1} 件`],['残るもの','いまの中身']],note:'消したあとは、「戻す」で前に戻れません。',yes:'記録を消す',no:'残しておく',red:1},go:()=>{const h=hist();h.list=[{s:now(),t:clock(),at:0,p:0}];h.pt=[];h.cur=0;say('記録を消した')}});
 if(b=q('step')){const [id,k,n]=b.dataset.step.split('|'),v=V(now(),id+'|'+k),i=v.opts.findIndex(o=>o.t==v.v)+ +n;if(v.opts[i])put(id+'|'+k,v.opts[i]);return}
 if(b=q('opt')){if(e.detail&&Date.now()-tapAt<500)return;return opt(b)}
 if(b=q('more')){const k=b.dataset.more;S.pv=null;S.open=S.open==k?null:k;if(k[0]=='*')S.sel=null;render();return}
 if(b=q('act')){const [id,i]=b.dataset.act.split('|'),a=thing(now(),id).acts[i];if(id=='*')Object.assign(S,{sel:null,open:null});return run(id,a)}
if(q('off')){if(!ho('back'))pick(null);return}if(b=q('go')){S.open=null;return go(+b.dataset.go)}
 if(b=q('set')){const [g,v]=b.dataset.set.split('/');set[g]=v;return render()}
 if(b=q('tap')){const a=scr().tap(now(),b.dataset.tap);S.sel=null;S.open=null;return change(a.set,a.said,a.key)}
 if(ho('touch',e,q,inC))return;if(b=q('into')){const [d,i]=b.dataset.into.split('|');S.py=e.detail?e.clientY:0;if(b.matches('#lst [aria-current]')){const l=$$('#lst .km'),n=l[l.indexOf(b)+1];if(!n||e.detail>1)return;const [d2,i2]=n.dataset.into.split('|');return enter(d2,i2,i2,b.getBoundingClientRect().top)}return enter(d,i,i)}
 if(!inC&&!e.target.closest('.dd,input,.blk,#side,#hd,#pen,#live')&&(S.sel||S.open))return pick(null);ho('bare',e,q,inC)}));
// 決める前に見せる: 候補に重ねる（指はなぞる・キーは移る）と、決めた後の姿が主役に出る
const want=e=>{const o=e&&e.closest('[data-opt]'),g=e&&e.closest('.dd [data-go]'),a=e&&e.closest('[data-act]'),x0=e&&ho('want',e);if(x0)return x0;if(o){const [id,k,i]=o.dataset.opt.split('|');return [id+'|'+k+i,V(now(),id+'|'+k).opts[i].set]}if(g)return ['g'+g.dataset.go,s=>{for(const k in s)delete s[k];const x=hist().list[g.dataset.go]&&fresh(hist(),+g.dataset.go);if(x)Object.assign(s,structuredClone(x.s))}];if(a){const [id,i]=a.dataset.act.split('|'),x=thing(now(),id).acts[i];if(x&&x.set&&!x.still&&!x.post&&!x.check&&!x.wait&&!x.send&&!x.wall&&!x.turn)return ['a'+a.dataset.act,x.set]}return [null,null]};
document.addEventListener('pointermove',e=>{if(e.pointerType=='mouse'){if(S.pv&&S.pv.hold||S.typing)return;const [k,f]=inSide(e,()=>want(e.target));clearTimeout(wait);if(!k)return S.pv&&preview(null);if(S.pv&&S.pv.key==k)return;wait=setTimeout(()=>preview(k,f),k[0]=='a'?260:60)}
 else if(scrub){const t=document.elementFromPoint(e.clientX,e.clientY),[k,f]=inSide({target:t},()=>want(t));preview(k,f)}});
document.addEventListener('pointerdown',e=>{clearTimeout(wait);if(e.pointerType=='mouse')return;const o=e.target.closest('[data-opt]');if(!o)return;if(o.hasPointerCapture(e.pointerId))o.releasePointerCapture(e.pointerId);const [k,f]=inSide(e,()=>want(o));scrub={k};preview(k,f)});
// 指は、離した時に決める（あとから届く click は数えない）
document.addEventListener('pointerup',e=>{if(!scrub)return;scrub=null;tapAt=Date.now();const el=document.elementFromPoint(e.clientX,e.clientY),o=el&&el.closest('[data-opt]');if(o)inSide({target:o},()=>opt(o));else preview(null)});document.addEventListener('pointercancel',()=>{if(scrub){scrub=null;preview(null)}});
document.addEventListener('focusin',e=>{const o=e.target.closest('[data-opt]');if(o&&o.matches(':focus-visible'))preview(...inSide(e,()=>want(o)));else if(S.pv&&!S.pv.hold&&e.target.matches(':focus-visible'))preview(null)});
document.addEventListener('keydown',e=>{const t=e.target,d={ArrowRight:[1,0],ArrowDown:[0,1],ArrowLeft:[-1,0],ArrowUp:[0,-1]}[e.key],o=t.closest('[data-opt],.dd button');if(e.key=='Enter'&&(e.ctrlKey||e.metaKey)&&!e.isComposing&&!t.matches('textarea')){e.preventDefault();if(S.typing&&inSide(e,()=>finish(t))===false)return;const g=$$('#body .a.go').find(b=>b.offsetWidth&&!b.disabled&&!b.closest('.blk'));if(g&&!$$('.blk .a.go').some(b=>b.offsetWidth))g.click();return}if(ho('key',e,t,d,o))return;if(d&&d[1]&&t.closest('#lst')){const l=$$('#lst .km'),n=l[l.indexOf(t.closest('.km'))+d[1]];e.preventDefault();if(n)n.click();return}
 if(e.key=='Escape'){if(S.ask){S.ask=null;return render()}if(S.typing){S.typing=false;S.pv=null}if(S.open&&S.open[0]=='*'){const k=S.open;S.open=null;S.pv=null;render();const b=$(`.bar [data-more="${k}"]`);if(b)b.focus()}else if(ho('esc')){}else if(pane()=='full'){S.pane[pkey()]='line';render()}else if(S.path.length&&on())leave()}
 else if(on()&&!t.closest('button:not([data-act]):not([data-leave]):not([data-pane]),input,textarea,[data-pick]')&&(whole(now()).acts||[]).some(a=>a.key==e.key)){e.preventDefault();run('*',whole(now()).acts.find(a=>a.key==e.key))}
 else if(d&&o){e.preventDefault();const l=$$('button',o.closest('.sg,.seg,.dd'));l[(l.indexOf(o)+d[0]+d[1]+l.length)%l.length].focus()}
 else if(e.key=='Enter'&&t.matches('[data-ask],[data-in]')&&(t.nodeName!='TEXTAREA'||e.ctrlKey||e.metaKey)&&!e.isComposing){e.preventDefault();const c=t.closest('#card'),bad=inSide(e,()=>finish(t))===false;if(bad){const f=$('.bad');if(f){f.focus();f.select()}}else if(c){if(!ho('back'))pick(null)}else t.blur()}
 else if((e.key=='z'||e.key=='y')&&(e.ctrlKey||e.metaKey)&&!S.typing){e.preventDefault();if(e.shiftKey||e.key=='y')go(hist().cur+1);else if(hist().cur)undo()}});
// 書く: 書いている間も主役に出て、Enter か、ほかへ移ると決まる
const read=f=>f.matches('[data-ask]')?V(now(),f.dataset.ask).read(f.value):V(now(),f.dataset.in).read(f.value);
document.addEventListener('input',e=>inSide(e,()=>{const f=e.target;if(ho('input',f))return;S.typing=true;S.err=null;const r=read(f);if(!r||r.err){S.pv=null;return render()}const s=structuredClone(now());r.set(s);S.pv={key:'in',s,hold:true};render()}));
function finish(f){if(!S.typing)return;const r=read(f);S.typing=false;S.pv=null;if(r&&r.err){S.err={key:f.dataset.ask||f.dataset.in,msg:r.err,v:f.value,card:!!f.closest('#card')};say(r.err);render();return false}if(r)put(f.dataset.ask||f.dataset.in,r);else render()}
document.addEventListener('focusout',e=>{if(e.target.matches('[data-ask],[data-in]'))inSide(e,()=>finish(e.target))});
document.addEventListener('scroll',e=>{if(e.target.id=='body')e.target.classList.toggle('sc',e.target.scrollTop>40)},true);
// アプリを足す。土台は、アプリの名前も中身の形も知らない
function add(k,a){APPS[k]=a;if(!a.screens)a.screens=[{...a,id:'main',name:a.main,load:null}];a.screens.forEach(x=>{x.name=x.name||x.main});for(const d in a.deep||{})a.deep[d].id=d;H[k]={list:[{s:a.first(),t:'8:00',at:0,p:0}],cur:0,pt:[]};(a.seed||[]).forEach(([f,said,t])=>{const s=structuredClone(H[k].list[H[k].cur].s);f(s);H[k].list.push({s,said,t,at:0,p:0});H[k].cur++})}
function start(id){for(const k in APPS)add(k,APPS[k]);S.app=id;S.view=APPS[id].screens[0].id;addEventListener('resize',()=>{S.pos=null;render()});render();R.dataset.ok=1}
