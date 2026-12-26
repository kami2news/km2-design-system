// KM2 の土台。アプリは 3 つだけ渡す。
//   first()      … はじめの中身
//   draw(s,box)  … 中身から主役を描く（好きに描いてよい）
//   things(s)    … 触れるものと、その値・できること（whole(s) は全体について同じもの）
// メニュー・手元・先に見せる・決める・戻す・一覧は、土台が受け持つ。
// 操作の部品 ctl(id,値) は主役の中にも置ける。置いたアプリでは、手元は出ない。
const $=(q,r=document)=>r.querySelector(q),$$=(q,r=document)=>[...r.querySelectorAll(q)],R=document.documentElement;
const D=n=>Math.round(n).toLocaleString('en-US'),yen=n=>D(n)+' 円',esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const APPS={},H={},S={app:null,view:'main',sel:null,nth:0,open:null,pv:null,pos:null,show:false},set={theme:'light',size:'n'};
const A=()=>APPS[S.app],hist=()=>H[S.app],now=()=>hist().list[hist().cur].s,shown=()=>S.pv?S.pv.s:now(),low=()=>innerWidth<=900,J=JSON.stringify;
const thing=(s,id)=>id==null?null:id=='*'?A().whole(s):A().things(s).find(t=>t.id==id);
const V=(s,key)=>{const [id,k]=key.split('|');return thing(s,id).vals.find(v=>v.k==k)};
const clock=()=>{const d=new Date;return d.getHours()+':'+String(d.getMinutes()).padStart(2,'0')},say=t=>{$('#say').textContent=t};
// 変える。同じ値を続けて動かしたときは 1 回にまとめる（1 回の「戻す」で、動かす前に戻る）
function change(fn,said,key){const h=hist(),s=structuredClone(now()),e=h.list[h.cur];fn(s);S.pv=null;if(J(s)==J(now()))return render();
 h.list.length=h.cur+1;if(key&&e.key==key&&h.cur&&Date.now()-e.at<4000){if(J(h.list[h.cur-1].s)==J(s)){h.list.pop();h.cur--}else Object.assign(e,{s,said,at:Date.now()})}else{h.list.push({s,said,t:clock(),key,at:Date.now()});h.cur++}say(said);render()}
function preview(key,fn){if(S.pv&&S.pv.key==key)return;if(!fn){if(S.pv){S.pv=null;render()}return}const s=structuredClone(now());fn(s);S.pv={key,s};render()}
function go(i){const h=hist();S.pv=null;h.cur=Math.max(0,Math.min(h.list.length-1,i));h.list[h.cur].at=0;say(h.cur?h.list[h.cur].said+' ところ':'はじめに戻した');render()}
const put=(key,o)=>{hist().used=1;const [id,k]=key.split('|'),t=thing(now(),id);change(o.set,o.said||`${t.name}の ${k}を ${o.t}に した`,key)};
// いまの DOM を、新しい中身に合わせて直す（作り直さないので、指とキーの位置が残る）
function morph(a,b){if(a.nodeType!=b.nodeType||a.nodeName!=b.nodeName){a.replaceWith(b);return}
 if(a.nodeType!=1){if(a.nodeType==3&&a.data!=b.data)a.data=b.data;return}
 for(const x of [...a.attributes])if(!b.hasAttribute(x.name)&&x.name!='style')a.removeAttribute(x.name);if(a.hasAttribute('style')&&!b.hasAttribute('style'))a.removeAttribute('style');for(const x of [...b.attributes])if(a.getAttribute(x.name)!=x.value)a.setAttribute(x.name,x.value);if(a.nodeName=='INPUT'&&(document.activeElement!=a||!S.typing))a.value=b.getAttribute('value')||'';kids(a,b)}
function kids(a,b){const key=n=>n.nodeType==1?n.getAttribute('data-k'):null,old=[...a.childNodes],by=new Map(old.filter(key).map(n=>[key(n),n])),free=old.filter(n=>!key(n));let at=a.firstChild;
 for(const n of [...b.childNodes]){const k=key(n);let m=k?by.get(k):null;if(k)by.delete(k);else{const i=free.findIndex(o=>o.nodeName==n.nodeName);if(i>=0)m=free.splice(i,1)[0]}
  if(m){if(m!=at)a.insertBefore(m,at);else at=at.nextSibling;morph(m,n)}else a.insertBefore(n,at)}
 for(const n of [...by.values(),...free])if(n.parentNode==a)n.remove()}
const fill=(el,h)=>{const t=document.createElement('template');t.innerHTML=h;kids(el,t.content);return el};
// ---- 操作の部品 ----
const chips=(key,v)=>`<span class="ch" role="group" aria-label="${key.split('|')[1]}">${v.opts.map((o,i)=>`<button class="c ${S.pv&&S.pv.key==key+i?'see':''}" data-opt="${key}|${i}" aria-pressed="${o.t==V(now(),key).v}" ${o.s?`aria-label="${esc(o.t)}"`:''}>${esc(o.s||o.t)}${o.n?`<small>${o.n}</small>`:''}</button>`).join('')}${v.u?`<span class="un">${v.u}</span>`:''}</span>`;
// 候補が 8 つまでなら全部並べる（一覧だけは − と ＋ に縮める）。多いものは − と ＋、割合は棒
function ctl(id,v,small){const key=id+'|'+v.k,i=(v.opts||[]).findIndex(o=>o.t==v.v);if(v.ro)return `<span class="vv ro">${esc(v.v)}</span>`;
 if(v.ask)return `<input class="ty" data-ask="${key}" value="${esc(v.raw)}" aria-label="${v.k}" inputmode="${v.num?'numeric':'text'}" autocomplete="off">`;
 if(v.bar)return `<span class="br"><span class="seg" role="group" aria-label="${v.k}">${v.opts.map((o,n)=>n?`<button data-opt="${key}|${n}" class="${n<=i?'in':''}" aria-label="${o.t}" aria-pressed="${n==i}"></button>`:'').join('')}</span><b>${esc(v.v)}</b></span>`;
 if(v.seq&&(small||v.opts.length>8))return `<span class="st"><button class="sb" data-step="${key}|-1" aria-label="${v.k}を 前へ" ${i<=0?'disabled':''}>−</button><button class="vv" data-more="${key}" aria-expanded="${S.open==key}"><span class="t">${esc(v.v)}</span></button><button class="sb" data-step="${key}|1" aria-label="${v.k}を 次へ" ${i>=v.opts.length-1?'disabled':''}>＋</button></span>`;
 return chips(key,v)}
const act=(id,a,i,c='')=>`<button class="a ${c}" data-act="${id}|${i}">${a.name}</button>`,goBtn=()=>(A().whole(shown()).acts||[]).map((a,i)=>act('*',a,i,'go')).join('');
function card(){const t=S.view=='main'&&S.sel?thing(shown(),S.sel):null;if(!t)return '';
 return `<h2><span>${esc(t.name)}</span>${t.vals.filter(v=>v.ro).map(v=>`<span class="ro">${v.k} ${esc(v.v)}</span>`).join('')}<i></i>${(t.acts||[]).map((a,i)=>act(t.id,a,i)).join('')}${S.pv&&S.pv.key!='in'?'<span class="try">試し見</span>':'<button data-off><span class="t">閉じる</span></button>'}</h2>${t.vals.filter(v=>!v.ro&&(!low()||!S.open||S.open==t.id+'|'+v.k)).map(v=>{const key=t.id+'|'+v.k;return `<div class="f" data-k="${v.k}"><span>${v.k}</span><div>${ctl(t.id,v)}</div>${(v.ask&&v.opts)||S.open==key?`<div class="more">${chips(key,v)}</div>`:''}</div>`}).join('')}`}
// 見出し: いまどうなっているかを、いちばん大きな 1 行で言う。次に押す所を、その横に 1 つだけ濃く置く
function head(){const a=A();if(S.view!='main'||a.own)return '';const w=a.whole(shown()),pv=S.pv&&S.pv.key!='in',o=pv?a.whole(now()):w;
 return `<div class="hd"><div class="now"><h1>${esc(w.name)}${pv?'<span class="try">試し見</span>':''}</h1><p>${pv&&o.name!=w.name?`いまは ${esc(o.name)}`:hist().used||!a.hint?esc(w.sub||''):`<b>${esc(a.hint)}</b>`}</p></div>${w.vals.length||(w.acts||[]).length?`<div class="do">${w.vals.map(v=>`<span class="f1"><i>${v.k}</i>${ctl('*',V(now(),'*|'+v.k))}</span>`).join('')}${goBtn()}</div>`:''}</div>`}
function edge(){const a=A(),h=hist(),e=h.list[h.cur],dd=S.open=='*log';
 return `<div class="bar"><nav aria-label="行き先">${[['main',a.main],['list','一覧'],['set','設定']].map(([k,n])=>`<button data-view="${k}" ${S.view==k?'aria-current="page"':''}>${n}</button>`).join('')}</nav>
 <div class="hs">${h.cur?`<button class="last" data-more="*log" aria-expanded="${dd}" aria-label="変えた記録"><span class="t lg">${esc(e.said)}</span><span class="t sh">記録</span></button>`:''}<button class="a" data-go="${h.cur-1}" ${h.cur?'':'disabled'}>戻す</button><button class="a re" data-go="${h.cur+1}" ${h.cur<h.list.length-1?'':'disabled'}>やり直す</button></div></div>
 ${dd?`<div class="dd" data-for="*log">${h.list.map((x,i)=>`<button data-go="${i}" aria-pressed="${i==h.cur}" class="${S.pv&&S.pv.key=='g'+i?'see':''}"><small>${x.t}</small>${i?esc(x.said):'はじめ'}</button>`).reverse().join('')}</div>`:''}`}
function auto(){const a=A(),s=shown();
 if(S.view=='list')return `<div class="auto"><h2>${a.title}の 一覧</h2>${a.things(s).map(t=>`<div class="lr" data-k="${t.id}"><b>${esc(t.name)}</b>${t.vals.map(v=>`<span data-k="${v.k}">${v.k==t.name||v.ask?'':`<i>${v.k}</i>`}${ctl(t.id,v,1)}</span>`).join('')}${(t.acts||[]).map((x,i)=>act(t.id,x,i)).join('')}${S.open&&S.open.startsWith(t.id+'|')?`<span class="more">${chips(S.open,V(s,S.open))}</span>`:''}</div>`).join('')}</div>`;
 const o=(g,l)=>`<span class="ch">${l.map(([v,n])=>`<button class="c" data-set="${g}/${v}" aria-pressed="${set[g]==v}">${n}</button>`).join('')}</span>`;
 return `<div class="auto"><h2>設定</h2><div class="lr"><b>明るさ</b>${o('theme',[['light','明るい'],['dark','暗い']])}</div><div class="lr"><b>文字の大きさ</b>${o('size',[['n','ふつう'],['b','大きい']])}</div></div>`}
const KEYS=['data-act','data-opt','data-step','data-more','data-ask','data-pick','data-tap','data-view','data-in','data-go'],mark=f=>f&&KEYS.map(k=>f.getAttribute&&f.getAttribute(k)!=null&&`[${k}="${CSS.escape(f.getAttribute(k))}"]`).find(Boolean);
const anchor=()=>{const l=$$(`#in [data-pick="${S.sel}"]`);return l[Math.min(S.nth,l.length-1)]},body=e=>($('[data-body]',e)||e).getBoundingClientRect();
function render(again){R.classList.toggle('dark',set.theme=='dark');R.classList.toggle('big',set.size=='b');R.classList.toggle('show',S.show);R.classList.toggle('pv',!!S.pv);R.classList.toggle('mine',S.view=='main'&&!!S.sel);
 const f=document.activeElement,fk=mark(f),fp=f&&f.closest&&(f.closest('#card')?'#card ':f.closest('#edge')?'#edge ':f.closest('#head')?'#head ':'#in '),sl=$('#slot'),I=$('#in'),C=$('#card'),box={w:sl.clientWidth,h:sl.clientHeight};
 const t=document.createElement('template');t.innerHTML=S.view=='main'?A().draw(shown(),box):auto();
 $$('[data-pick]',t.content).forEach(e=>{if(e.getAttribute('data-pick')==S.sel)e.setAttribute('data-on','');if(e.nodeName!='BUTTON'){e.setAttribute('tabindex','0');e.setAttribute('role','button')}});
 kids(I,t.content);fill($('#edge'),edge());fill($('#head'),head());fill(C,card());
 $$('#demo [data-app]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.app==S.app));$('[data-show]').setAttribute('aria-pressed',S.show);R.style.setProperty('--eh',$('#edge').offsetHeight+'px');R.style.setProperty('--top',sl.getBoundingClientRect().top+'px');
 if(again!==true&&(sl.clientHeight!=box.h||sl.clientWidth!=box.w))return render(true);
 const dd=$('.dd');if(dd&&!low()){const b=$(`[data-more="${dd.dataset.for}"]`).getBoundingClientRect();dd.style.left=Math.max(12,Math.min(b.left-14,innerWidth-dd.offsetWidth-12))+'px'}
 place(sl,I,C);if(A().wire&&S.view=='main')A().wire(I,box);
 if(fk&&document.activeElement!=f){const g=$(fp+fk)||$(fk);if(g&&!g.disabled)g.focus({preventScroll:true})}}
// 手元の置き場所: 触ったもののすぐ横で、ほかの触れるものをいちばん隠さない側。いちど出たら、選び直すまで動かさない
function place(sl,I,C){let d=0;const m=S.sel&&C.offsetHeight?anchor():null;
 if(!m){I.style.transform='';C.removeAttribute('style');return}
 if(low()){C.removeAttribute('style');const y=shift(I),r=body(m),q=sl.getBoundingClientRect();d=Math.max(0,Math.min(r.bottom+y+12-(q.bottom-C.offsetHeight),r.top+y-q.top-8));I.style.transform=d?`translateY(${-Math.round(d)}px)`:'';return}
 I.style.transform='';if(!S.pos){const op=S.open;S.big=[0,0];for(const k of [op,null,...thing(shown(),S.sel).vals.filter(v=>v.seq).map(v=>S.sel+'|'+v.k)]){S.open=k;fill(C,card());S.big=[Math.max(S.big[0],C.offsetWidth),Math.max(S.big[1],C.offsetHeight)]}S.open=op;fill(C,card())}
 const q=sl.getBoundingClientRect(),[w,h]=S.big,g=8,cx=x=>Math.max(q.left+g,Math.min(x,q.right-w-g)),cy=y=>Math.max(q.top+g,Math.min(y,q.bottom-h-g));
 if(!S.pos){const r=m.getBoundingClientRect(),af=after(I,m),O=$$('#in [data-pick],#in [data-keep]').filter(e=>e!=m).map(e=>e.getBoundingClientRect()),ov=(b,x,y)=>Math.max(0,Math.min(b.right,x+w)-Math.max(b.left,x))*Math.max(0,Math.min(b.bottom,y+h)-Math.max(b.top,y));
  let best=1e12;const ea=1400/Math.max(6,O.length);const fr=(o,x,y)=>ov(o,x,y)/(o.width*o.height||1);
  const try1=(x,y)=>{x=cx(x);y=cy(y);const gap=Math.hypot(Math.max(0,x-r.right,r.left-x-w),Math.max(0,y-r.bottom,r.top-y-h)),c=(fr(r,x,y)?1e5:0)+af.reduce((n,o)=>n+fr(o,x,y)*1500,0)+O.reduce((n,o)=>n+(fr(o,x,y)?ea*(fr(o,x,y)+.15):0),0)+gap*3+Math.abs(gap-12);if(c<best){best=c;S.pos=[x,y,x+w<=r.left,y+h<=r.top]}};
  for(const x of [r.right+12,r.left-w-12,r.left,r.right-w])for(const y of [r.top,r.bottom-h,r.bottom+12,r.top-h-12])try1(x,y);for(let x=q.left+g;x<q.right-w;x+=36)for(let y=q.top+g;y<q.bottom-h;y+=30)try1(x,y)}
 // 候補を全部出して大きくなっても、触ったものの側へは伸びない
 C.style.left=cx(S.pos[0])+(S.pos[2]?w-C.offsetWidth:0)+'px';C.style.top=cy(S.pos[1])+(S.pos[3]?h-C.offsetHeight:0)+'px'}
function after(I,m){const t=thing(now(),S.sel),o=[],put1=x=>{const p=document.createElement('template');p.innerHTML=A().draw(x,{w:$('#slot').clientWidth,h:$('#slot').clientHeight});$$(`[data-pick="${S.sel}"]`,p.content).forEach(e=>e.setAttribute('data-on',''));kids(I,p.content)};
 for(const v of t.vals)if(v.opts&&!v.seq&&!v.ask)for(const c of v.opts){const x=structuredClone(now());c.set(x);put1(x);const e=anchor();if(e)o.push(e.getBoundingClientRect())}if(o.length)put1(shown());return o}
const shift=I=>{const m=getComputedStyle(I).transform;return m=='none'?0:-new DOMMatrix(m).m42};
function pick(id,nth=0){Object.assign(S,{sel:id,nth,open:null,pv:null,pos:null});render();const a=id&&!matchMedia('(pointer:coarse)').matches&&$('#card [data-ask]');if(a){a.focus();a.select()}}
const back=()=>{const m=S.sel&&anchor();S.open=null;S.pv=null;const k=S.sel;pick(null);if(m){const e=$(`#in [data-pick="${k}"]`);if(e)e.focus({preventScroll:true})}};
let scrub=null,quiet=false,wait,tapAt=0;
const opt=b=>{const [id,k,i]=b.dataset.opt.split('|');if(id=='*')S.open=null;put(id+'|'+k,V(now(),id+'|'+k).opts[i])};
document.addEventListener('click',e=>{const q=k=>e.target.closest(`[data-${k}]`);let b;if(quiet){quiet=false;return}
 const inC=e.target.closest('#card');
 if(b=q('app')){Object.assign(S,{app:b.dataset.app,view:'main'});$('#slot').scrollTop=0;return pick(null)}
 if(q('show')){S.show=!S.show;return render()}
 if(b=q('view')){S.view=b.dataset.view;$('#slot').scrollTop=0;return pick(null)}
 if(b=q('step')){const [id,k,n]=b.dataset.step.split('|'),v=V(now(),id+'|'+k),i=v.opts.findIndex(o=>o.t==v.v)+ +n;if(v.opts[i])put(id+'|'+k,v.opts[i]);return}
 if(b=q('opt')){if(e.detail&&Date.now()-tapAt<500)return;return opt(b)}
 if(b=q('more')){const k=b.dataset.more;S.pv=null;S.open=S.open==k?null:k;if(k[0]=='*')S.sel=null;render();return}
 if(b=q('act')){const [id,i]=b.dataset.act.split('|'),a=thing(now(),id).acts[i];if(id=='*')Object.assign(S,{sel:null,open:null});if(a.at){const f=$(a.at);if(f){f.scrollIntoView({block:'center'});f.focus()}return}return change(a.set,a.said)}
 if(q('off'))return back();if(b=q('go')){S.open=null;return go(+b.dataset.go)}
 if(b=q('set')){const [g,v]=b.dataset.set.split('/');set[g]=v;return render()}
 if(b=q('tap')){const a=A().tap(now(),b.dataset.tap);S.open=null;return change(a.set,a.said,a.key)}
 if(b=q('pick')){const n=$$(`[data-pick="${b.dataset.pick}"]`,$('#in')).indexOf(b);return S.sel==b.dataset.pick&&!inC?pick(null):pick(b.dataset.pick,n)}
 if(!inC&&!e.target.closest('.dd,input')&&(S.sel||S.open))pick(null)});
// 決める前に見せる: 候補に重ねる（指はなぞる・キーは移る）と、決めた後の姿が主役に出る
const want=e=>{const o=e&&e.closest('[data-opt]'),g=e&&e.closest('.dd [data-go]'),a=e&&e.closest('[data-act]');if(o){const [id,k,i]=o.dataset.opt.split('|');return [id+'|'+k+i,V(now(),id+'|'+k).opts[i].set]}if(g)return ['g'+g.dataset.go,s=>{for(const k in s)delete s[k];Object.assign(s,structuredClone(hist().list[g.dataset.go].s))}];if(a){const [id,i]=a.dataset.act.split('|'),x=thing(now(),id).acts[i];if(x&&x.set&&!x.still)return ['a'+a.dataset.act,x.set]}return [null,null]};
document.addEventListener('pointermove',e=>{if(e.pointerType=='mouse'){if(S.pv&&S.pv.hold||S.typing)return;const [k,f]=want(e.target);clearTimeout(wait);if(!k)return S.pv&&preview(null);if(S.pv&&S.pv.key==k)return;wait=setTimeout(()=>preview(k,f),k[0]=='a'?260:60)}
 else if(scrub){const [k,f]=want(document.elementFromPoint(e.clientX,e.clientY));preview(k,f)}});
document.addEventListener('pointerdown',e=>{clearTimeout(wait);if(e.pointerType=='mouse')return;const o=e.target.closest('[data-opt]');if(!o)return;if(o.hasPointerCapture(e.pointerId))o.releasePointerCapture(e.pointerId);const [k,f]=want(o);scrub={k};preview(k,f)});
// 指は、離した時に決める（あとから届く click は数えない）
document.addEventListener('pointerup',e=>{if(!scrub)return;scrub=null;tapAt=Date.now();const el=document.elementFromPoint(e.clientX,e.clientY),o=el&&el.closest('[data-opt]');if(o)opt(o);else preview(null)});document.addEventListener('pointercancel',()=>{if(scrub){scrub=null;preview(null)}});
document.addEventListener('focusin',e=>{const o=e.target.closest('[data-opt]');if(o&&o.matches(':focus-visible'))preview(...want(o));else if(S.pv&&!S.pv.hold&&e.target.matches(':focus-visible'))preview(null)});
// 矢印キー: 主役がどんな形でも、その向きでいちばん近い「触れるもの」へ移る
function step(e,dx,dy){const r=body(e),c=[(r.left+r.right)/2,(r.top+r.bottom)/2],l=$$('#in [data-pick],#in [data-tap]').filter(x=>x!=e).map(x=>{const q=body(x),X=(q.left+q.right)/2-c[0],Y=(q.top+q.bottom)/2-c[1],a=X*dx+Y*dy,b=Math.abs(X*dy)+Math.abs(Y*dx);return [a>4?a+b*2.5:1e9,x]}).sort((a,b)=>a[0]-b[0]);if(l[0]&&l[0][0]<1e9)l[0][1].focus()}
document.addEventListener('keydown',e=>{const t=e.target,d={ArrowRight:[1,0],ArrowDown:[0,1],ArrowLeft:[-1,0],ArrowUp:[0,-1]}[e.key],o=t.closest('[data-opt],.dd button'),p=t.closest('#in [data-pick],#in [data-tap]');
 if(e.key=='Escape'){if(S.typing){S.typing=false;S.pv=null}if(S.open&&S.open[0]=='*'){const k=S.open;S.open=null;S.pv=null;render();$(`[data-more="${k}"]`).focus()}else if(S.sel)back()}
 else if(d&&o){e.preventDefault();const l=$$('button',o.closest('.ch,.dd'));l[(l.indexOf(o)+d[0]+d[1]+l.length)%l.length].focus()}
 else if(d&&p&&!t.matches('input')){e.preventDefault();step(p,...d)}
 else if((e.key=='Enter'||e.key==' ')&&t.matches('[data-pick]')){e.preventDefault();pick(t.dataset.pick,$$(`#in [data-pick="${t.dataset.pick}"]`).indexOf(t));const v=$('#card input,#card [aria-pressed=true],#card button:not([data-off]):not(:disabled)');if(v)v.focus()}
 else if(e.key=='Enter'&&t.matches('[data-ask],[data-in]')){e.preventDefault();const c=t.closest('#card');finish(t);if(c)back();else t.blur()}
 else if((e.key=='z'||e.key=='y')&&(e.ctrlKey||e.metaKey)&&!S.typing){e.preventDefault();go(hist().cur+(e.shiftKey||e.key=='y'?1:-1))}});
// 書く: 書いている間も主役に出て、Enter か、ほかへ移ると決まる
const read=f=>f.matches('[data-ask]')?V(now(),f.dataset.ask).read(f.value):V(now(),f.dataset.in).read(f.value);
document.addEventListener('input',e=>{const f=e.target;S.typing=true;const r=read(f);if(!r){S.pv=null;return render()}const s=structuredClone(now());r.set(s);S.pv={key:'in',s,hold:true};render()});
function finish(f){if(!S.typing)return;const r=read(f);S.typing=false;S.pv=null;if(r)put(f.dataset.ask||f.dataset.in,r);else render()}
document.addEventListener('focusout',e=>{if(e.target.matches('[data-ask],[data-in]'))finish(e.target)});
document.addEventListener('scroll',e=>{if(e.target.id=='slot'&&S.sel&&!low()){S.pos=null;place($('#slot'),$('#in'),$('#card'))}},true);
function start(id){for(const k in APPS){const a=APPS[k];H[k]={list:[{s:a.first(),t:'8:00',at:0}],cur:0};S.app=k;(a.seed||[]).forEach(([f,said,t])=>{const s=structuredClone(now());f(s);H[k].list.push({s,said,t,at:0});H[k].cur++})}S.app=id;addEventListener('resize',()=>{S.pos=null;render()});render();R.dataset.ok=1}
