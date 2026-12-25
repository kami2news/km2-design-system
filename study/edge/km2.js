// KM2 の土台。アプリは 3 つだけ渡す。
//   first()      … はじめの中身
//   draw(s,box)  … 中身から主役を描く（好きに描いてよい）
//   things(s)    … 触れるものと、その値・できること（whole(s) は全体について同じもの）
// メニュー・候補・先に見せる・決める・戻す・記録・一覧は、土台が受け持つ。
const $=(q,r=document)=>r.querySelector(q),$$=(q,r=document)=>[...r.querySelectorAll(q)],R=document.documentElement;
const D=n=>Math.round(n).toLocaleString('en-US'),yen=n=>D(n)+' 円',esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const APPS={},H={},S={app:null,view:'main',sel:null,open:null,pv:null,used:0,show:false},set={theme:'light',size:'n'};
const A=()=>APPS[S.app],hist=()=>H[S.app],now=()=>hist().list[hist().cur].s,shown=()=>S.pv?S.pv.s:now();
// 幅が足りないときは、選んだものの話をふちの上に重ねる（主役の場所は縮めない。縮めると、押すたびに絵が動く）
const tray=()=>innerWidth<=(set.size=='b'?1400:1100);
const thing=(s,id)=>id==null?null:id=='*'?A().whole(s):A().things(s).find(t=>t.id==id);
const clock=()=>{const d=new Date;return d.getHours()+':'+String(d.getMinutes()).padStart(2,'0')};
function change(fn,said){const h=hist(),s=structuredClone(now());fn(s);S.pv=null;if(JSON.stringify(s)==JSON.stringify(now()))return render();h.list.length=h.cur+1;h.list.push({s,said,t:clock()});h.cur++;say(said);render()}
function preview(key,fn){if(S.pv&&S.pv.key==key)return;if(!fn){if(S.pv){S.pv=null;render()}return}const s=structuredClone(now());fn(s);S.pv={key,s};render()}
function go(i){const h=hist();S.pv=null;h.cur=Math.max(0,Math.min(h.list.length-1,i));say(h.cur?h.list[h.cur].said+' ところ':'はじめに戻した');render()}
const say=t=>{$('#say').textContent=t};
// いまの DOM を、新しい中身に合わせて直す（作り直さないので、指とキーの位置が残り、動きもつながる）
function morph(a,b){if(a.nodeType!=b.nodeType||a.nodeName!=b.nodeName){a.replaceWith(b);return}
 if(a.nodeType!=1){if(a.nodeType==3&&a.data!=b.data)a.data=b.data;if(a.nodeType!=11)return}
 else{for(const x of [...a.attributes])if(!b.hasAttribute(x.name))a.removeAttribute(x.name);for(const x of [...b.attributes])if(a.getAttribute(x.name)!=x.value)a.setAttribute(x.name,x.value);if(a.nodeName=='INPUT'&&document.activeElement!=a)a.value=b.getAttribute('value')||''}
 kids(a,b)}
function kids(a,b){const key=n=>n.nodeType==1?n.getAttribute('data-k'):null,old=[...a.childNodes],by=new Map(old.filter(key).map(n=>[key(n),n])),free=old.filter(n=>!key(n));let at=a.firstChild;
 for(const n of [...b.childNodes]){const k=key(n);let m=k?by.get(k):null;if(k)by.delete(k);else{const i=free.findIndex(o=>o.nodeName==n.nodeName);if(i>=0)m=free.splice(i,1)[0]}
  if(m){if(m!=at)a.insertBefore(m,at);else at=at.nextSibling;morph(m,n)}else a.insertBefore(n,at)}
 for(const n of [...by.values(),...free])if(n.parentNode==a)n.remove()}
const tree=h=>{const t=document.createElement('template');t.innerHTML=h;return t.content};
let PO=[],AC={};
const act=(k,a,c='')=>{AC[k]=a;return `<button class="a ${c}" data-act="${k}">${a.name}</button>`};
const val=(id,v)=>v.ro?`<span class="v"><small>${v.k}</small><b>${esc(v.v)}</b></span>`:`<button class="v ${S.open==id+'|'+v.k?'on':''}" data-val="${id}|${v.k}" aria-expanded="${S.open==id+'|'+v.k}"><small>${v.k}</small><b><span class="t">${esc(v.v)}</span></b></button>`;
function panel(){PO=[];if(!S.open)return '';const [id,k]=S.open.split('|'),t=thing(now(),id),v=t&&t.vals.find(x=>x.k==k);if(!v)return '';
 PO=v.opts||[];const i0=v.ask?`<input data-ask value="" placeholder="${v.ask}" aria-label="${v.ask}" inputmode="${v.num?'numeric':'text'}" autocomplete="off">`:'';
 return `<div class="pn" role="group" aria-label="${k}の候補">${PO.map((o,i)=>`<button class="o ${o.t==v.v?'cur':''} ${S.pv&&S.pv.key=='o'+i?'pv':''}" data-opt="${i}"><b><span class="t">${esc(o.t)}</span></b>${o.n?`<small>${o.n}</small>`:''}</button>`).join('')}${i0}${S.used<2?`<span class="hint">${matchMedia('(hover:hover)').matches?'重ねると 先に見える。押すと 決まる':'なぞると 先に見える。離すと 決まる'}</span>`:''}</div>`}
function edge(pn){const a=A(),s=shown(),w=a.whole(s),t=S.sel&&S.sel!='*'?thing(s,S.sel):null,h=hist(),x=t||w,id=t?t.id:'*';AC={};
 const card=(x,id,t)=>`<div class="th ${t&&(t.acts||[]).length?'wa':''}" aria-label="${t?'選んでいるもの':'全体'}">${x.vals.length==1&&x.vals[0].k==x.name?'':`<span class="nm">${esc(x.name)}</span>`}${x.vals.map(v=>val(id,v)).join('')}${(t?t.acts||[]:[]).map((y,i)=>act('t'+i,y)).join('')}${t?`<button class="a sm off" data-off>閉じる</button>`:''}</div>`,up=tray();
 const L=h.list.length,from=Math.max(0,Math.min(h.cur-10,L-16)),cur=S.pv&&S.pv.at!=null?S.pv.at:h.cur;
 return `<div class="up">${pn}${up&&t?card(t,id,t):''}</div><div class="bar"><nav aria-label="行き先">${[['main',a.main],['list','一覧'],['log','記録'],['set','設定']].map(([k,n])=>`<button data-view="${k}" ${S.view==k?'aria-current="page"':''}><span class="t">${n}</span></button>`).join('')}</nav>
 ${up?card(w,'*',null):card(x,id,t)}<div class="brk"></div>
 <div class="end">${(w.acts||[]).map((y,i)=>act('w'+i,y,'go')).join('')}<div class="hs"><p>${cur?esc(h.list[cur].said):'まだ 何も変えていない'}</p><div class="rl" title="なぞると 前の姿が 見える" role="slider" tabindex="0" aria-label="変えた順" aria-valuemin="0" aria-valuemax="${L-1}" aria-valuenow="${cur}" aria-valuetext="${cur?esc(h.list[cur].said):'はじめ'}" data-from="${from}">${h.list.slice(from,from+16).map((_,i)=>`<i class="${from+i==cur?'now':''}"></i>`).join('')}</div><button class="a sm" data-back ${h.cur?'':'disabled style="visibility:hidden"'}>戻す</button></div></div></div>`}
function auto(){const a=A(),s=shown(),h=hist();
 if(S.view=='list')return `<div class="auto"><h2>${a.title}の 一覧</h2>${a.things(s).map(t=>`<div class="lr" data-k="${t.id}"><button class="n" data-pick="${t.id}"><span class="t">${esc(t.name)}</span></button>${t.vals.map(v=>val(t.id,v)).join('')}</div>`).join('')}</div>`;
 if(S.view=='log')return `<div class="auto"><h2>変えた記録</h2>${h.list.map((x,i)=>`<div class="lr ${i>h.cur?'fut':''}"><span class="tm">${x.t}</span><span class="sd">${i?esc(x.said):'はじめ'}</span>${i==h.cur?'<span>いま ここ</span>':`<button class="a sm" data-go="${i}">ここにする</button>`}</div>`).reverse().join('')}</div>`;
 const o=(g,l)=>l.map(([v,n])=>`<button class="o2" data-set="${g}/${v}" aria-pressed="${set[g]==v}"><span class="t">${n}</span></button>`).join('');
 return `<div class="auto"><h2>設定</h2><div class="lr"><span class="n" style="padding-top:.6em">明るさ</span>${o('theme',[['light','明るい'],['dark','暗い']])}</div><div class="lr"><span class="n" style="padding-top:.6em">文字の大きさ</span>${o('size',[['n','ふつう'],['b','大きい']])}</div></div>`}
function render(again){R.classList.toggle('dark',set.theme=='dark');R.classList.toggle('big',set.size=='b');R.classList.toggle('show',S.show);
 const f=document.activeElement,fk=f&&f!=document.body?['data-act','data-val','data-opt','data-pick','data-view','data-in'].map(k=>f.getAttribute(k)!=null&&`[${k}="${CSS.escape(f.getAttribute(k))}"]`).find(Boolean):null;
 let pn=panel();const sl=$('#slot'),box={w:sl.clientWidth,h:sl.clientHeight,sel:S.sel,pv:!!S.pv};
 const n=tree(S.view=='main'?A().draw(shown(),box):auto());
 $$('[data-pick]',n).forEach(e=>{if(e.getAttribute('data-pick')==S.sel)e.setAttribute('data-on','');if(e.nodeName!='BUTTON'&&!e.hasAttribute('data-plain')){e.setAttribute('tabindex','0');e.setAttribute('role','button')}});
 // 主役が候補の場所を空けていれば、そこに出す。なければ、ふちから出す
 const at=S.open&&pn&&$(`[data-here="${S.open.split('|')[0]}"]`,n);if(at){at.append(tree(pn));pn=''}
 kids($('#in'),n);const e=document.createElement('div');e.append(tree(edge(pn)));kids($('#edge'),e);
 $('#demo').querySelectorAll('[data-app]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.app==S.app));$('[data-show]').setAttribute('aria-pressed',S.show);
 if(fk&&document.activeElement!=f){const g=$(fk);if(g)g.focus({preventScroll:true})}
 R.style.setProperty('--eh',$('#edge').offsetHeight+'px');
 // 候補が、選んでいるものを隠さないように、主役を上へずらす
 const P=$('#edge .up'),I=$('#in');let d=0;if(P.offsetHeight&&S.sel){const l=$$(S.view=='main'?`[data-pick="${S.sel}"]`:`.lr[data-k="${S.sel}"]`,I),m=l[Math.min(S.nth||0,l.length-1)];if(m){const y=shiftNow(I),r=m.getBoundingClientRect(),q=sl.getBoundingClientRect();d=Math.max(0,Math.min(r.bottom+y+16-(q.bottom-P.offsetHeight),r.top+y-q.top-12))}}
 I.style.transform=d?`translateY(${-Math.round(d)}px)`:'';if(A().wire&&S.view=='main')A().wire(I,box);if(again!==true&&(sl.clientHeight!=box.h||sl.clientWidth!=box.w))render(true)}
const shiftNow=I=>{const m=getComputedStyle(I).transform;return m=='none'?0:-new DOMMatrix(m).m42};
const pick=id=>{S.sel=id;S.open=null;S.pv=null;render()};
const focusVal=k=>{const e=$(`#edge [data-val="${CSS.escape(k)}"]`)||$(`[data-val="${CSS.escape(k)}"]`);if(e)e.focus({preventScroll:true})};
function choose(i){const o=PO[i],k=S.open,[id,n]=k.split('|'),nm=id=='*'?'':thing(now(),id).name+'の ';S.open=null;S.used++;change(o.set,o.said||`${nm}${n}を ${o.t}に した`);focusVal(k)}
document.addEventListener('click',e=>{const q=k=>e.target.closest(`[data-${k}]`);let b;if(quiet){quiet=false;return}
 if(b=q('app')){S.app=b.dataset.app;Object.assign(S,{view:'main',sel:null,open:null,pv:null});$('#slot').scrollTop=0;return render()}
 if(q('show')){S.show=!S.show;return render()}
 if(b=q('view')){Object.assign(S,{view:b.dataset.view,sel:null,open:null,pv:null});$('#slot').scrollTop=0;return render()}
 if(b=q('opt'))return choose(+b.dataset.opt);
 if(b=q('val')){const k=b.dataset.val,[id]=k.split('|'),same=S.open==k;S.pv=null;S.sel=id=='*'?null:id;S.open=same?null:k;render();const f=$(`[data-in="${id}"]`);if(!same&&f){S.open=null;render();f.focus()}return}
 if(b=q('act')){const a=AC[b.dataset.act];S.open=null;if(a.pick)return pick(a.pick);return change(a.set,a.said)}
 if(q('off')){return pick(null)}if(q('back'))return go(hist().cur-1);if(b=q('go'))return go(+b.dataset.go);
 if(b=q('set')){const [g,v]=b.dataset.set.split('/');set[g]=v;return render()}
 if(b=q('tap')){const a=A().tap(now(),b.dataset.tap);S.sel=tray()?null:b.dataset.tap;S.nth=0;S.open=null;return change(a.set,a.said)}
 if(b=q('pick')){S.nth=$$(`[data-pick="${b.dataset.pick}"]`,$('#in')).indexOf(b);return pick(b.dataset.pick)}
 if(e.target.closest('#slot')&&!e.target.closest('.pn')&&(S.sel||S.open))pick(null)});
// 先に見せる: マウスは重ねる、指はなぞる、キーは移るだけで、決める前の姿が主役に出る
let scrub=null,quiet=false,wait;
const want=e=>{const o=e&&e.closest('[data-opt]'),a=e&&e.closest('[data-act]');if(o){const i=+o.dataset.opt;return ['o'+i,PO[i]&&PO[i].set]}if(a&&AC[a.dataset.act]&&AC[a.dataset.act].set&&!AC[a.dataset.act].still)return ['a'+a.dataset.act,AC[a.dataset.act].set];return [null,null]};
document.addEventListener('pointermove',e=>{if(e.pointerType=='mouse'){if(ruler||scrub||(S.pv&&S.pv.hold))return;const [k,f]=want(e.target);clearTimeout(wait);if(!k)return S.pv&&S.pv.at==null&&preview(null);if(k[0]=='o')preview(k,f);else wait=setTimeout(()=>preview(k,f),140)}
 else if(scrub){const [k,f]=want(document.elementFromPoint(e.clientX,e.clientY));scrub.moved=scrub.moved||k!=scrub.k;scrub.last=k;preview(k,f)}});
document.addEventListener('pointerdown',e=>{if(e.pointerType=='mouse')return;const o=e.target.closest('[data-opt]');if(!o)return;if(o.hasPointerCapture(e.pointerId))o.releasePointerCapture(e.pointerId);const [k,f]=want(o);scrub={k,last:k,moved:false};preview(k,f)});
document.addEventListener('pointerup',e=>{if(!scrub)return;const s=scrub;scrub=null;if(s.moved){if(s.last&&s.last[0]=='o')choose(+s.last.slice(1));else preview(null)}});document.addEventListener('pointercancel',()=>{scrub=null;preview(null)});
document.addEventListener('focusin',e=>{const o=e.target.closest('[data-opt]');if(o&&o.matches(':focus-visible'))preview('o'+o.dataset.opt,PO[+o.dataset.opt].set);const f=e.target.closest('[data-in]');if(f&&S.sel!=f.dataset.in){S.sel=f.dataset.in;S.open=null;S.pv=null;render()}});
// 変えた順の目盛り: なぞると、その時の姿が見える。離すと、そこになる
let ruler=null;const rAt=e=>{const r=$('.rl'),l=$$('i',r),x=e.clientX;let i=l.findIndex(t=>x<t.getBoundingClientRect().right);if(i<0)i=l.length-1;return +r.dataset.from+i},rShow=i=>{if(!S.pv||S.pv.at!=i){S.pv={key:'r'+i,at:i,s:hist().list[i].s};render()}};
document.addEventListener('pointerdown',e=>{const r=e.target.closest('.rl');if(!r)return;ruler=true;r.setPointerCapture(e.pointerId);rShow(rAt(e))});document.addEventListener('pointermove',e=>{if(ruler)rShow(rAt(e))});
document.addEventListener('pointerup',()=>{if(ruler){ruler=null;const i=S.pv?S.pv.at:hist().cur;S.open=null;go(i)}});
document.addEventListener('keydown',e=>{const o=e.target.closest('[data-opt]'),a={ArrowRight:1,ArrowDown:1,ArrowLeft:-1,ArrowUp:-1}[e.key];
 if(e.key=='Escape'){const k=S.open;if(S.open){S.open=null;S.pv=null;render();focusVal(k)}else if(S.sel){const k=S.sel;pick(null);const m=$(`#in [data-pick="${k}"]`);if(m)m.focus()}}
 else if(a&&e.target.closest('.rl')){e.preventDefault();go(hist().cur+a)}
 else if(a&&o){e.preventDefault();const l=$$('[data-opt]');(l[(l.indexOf(o)+a+l.length)%l.length]).focus()}
 else if((e.key=='Enter'||e.key==' ')&&e.target.matches('[data-pick]:not(button)')&&!e.target.hasAttribute('data-plain')){e.preventDefault();pick(e.target.dataset.pick);const v=$('#edge .th [data-val]');if(v)v.focus()}
 else if(e.key=='Enter'&&e.target.matches('[data-ask]')){const [id,k]=S.open.split('|'),t=thing(now(),id),v=t.vals.find(x=>x.k==k),r=v.read(e.target.value);if(r){const op=S.open;S.open=null;S.used++;change(r.set,`${t.name}の ${k}を ${r.t}に した`);focusVal(op)}}
 else if(e.key=='Enter'&&e.target.matches('[data-in]'))e.target.blur();
 else if(e.key=='z'&&(e.ctrlKey||e.metaKey)&&!e.target.matches('input')){e.preventDefault();go(hist().cur+(e.shiftKey?1:-1))}});
document.addEventListener('input',e=>{const f=e.target;if(f.matches('[data-in]')){const s=structuredClone(now());A().type(f.dataset.in,f.value).set(s);S.pv={key:'in',s,hold:true};render()}else if(f.matches('[data-ask]')){const [id,k]=S.open.split('|'),r=thing(now(),id).vals.find(x=>x.k==k).read(f.value);S.pv=null;preview(r?'ask'+f.value:null,r&&r.set)}});
document.addEventListener('focusout',e=>{if(e.target.matches('[data-in]')&&S.pv&&S.pv.key=='in'){const a=A().type(e.target.dataset.in,e.target.value);S.pv=null;change(a.set,a.said)}});
function start(id){for(const k in APPS){const a=APPS[k];H[k]={list:[{s:a.first(),t:'9:00'}],cur:0};S.app=k;(a.seed||[]).forEach(([f,said,t])=>{const s=structuredClone(now());f(s);H[k].list.push({s,said,t});H[k].cur++})}S.app=id;addEventListener('resize',render);render();R.dataset.ok=1}
