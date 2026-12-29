// KM2 の部品。使う型やアプリが読みこむ。どれも、土台の差し込み口（part）につなぐだけで、部品どうしは頼らない
// ==== 入口: ログインなど。gate {on(s)…画面} の間は、行き先・探す・戻すを出さず、この画面だけを出す
part({gate:()=>{const g=A()&&A().gate;return g&&g.on(now())?g:null}});
// ==== 探す・一覧: 画面が渡した「触れるもの」から引く
Object.assign(S,{q:'',hi:0,lim:0});KEYS.push('data-q','data-hit');
// 探す: 画面が渡した「触れるもの」から、名前と値で引く。ひらがな・カタカナ、全角・半角は区別しない
const fold=s=>String(s).normalize('NFKC').toLowerCase().replace(/[ァ-ヶ]/g,c=>String.fromCharCode(c.charCodeAt(0)-96)).replace(/[\s,]/g,'');
function hits(q){const f=fold(q),o=[],s=now();if(!f)return o;for(const [id,n] of dest())if(fold(n).includes(f))o.push({v:id,n,w:'画面',r:3});for(const x of A().screens)for(const t of x.things?x.things(s):[]){const v=t.vals.map(v=>v.v).filter(v=>v&&v!='まだ').join('、'),i=fold(t.name).indexOf(f);if(i>=0||fold(v).includes(f))o.push({v:x.id,id:t.id,n:t.name,d:v,w:x.name,r:i<0?2:i?1:0})}for(const x of A().screens)(x.whole(s).acts||[]).forEach((a,i)=>{if(fold(a.name).includes(f))o.push({v:x.id,act:i,n:a.name,w:'すること',r:1.5})});return o.sort((a,b)=>a.r-b.r)}
function find(){const l=hits(S.q),m=8;return `<div class="dd find" data-for="*find"><label>${ic('search')}<input data-q value="${esc(S.q)}" placeholder="名前や値で探す" aria-label="探す" autocomplete="off"></label>${l.slice(0,m).map((h,i)=>`<button data-hit="${i}" class="${i==S.hi?'hi':''}"><b>${esc(h.n)}</b><span>${esc(h.d||'')}</span><small>${esc(h.w)}</small></button>`).join('')}${l.length>m?`<p>ほかに ${D(l.length-m)} 件。言葉を足すと絞れます</p>`:''}${S.q&&!l.length?`<p><b>「${esc(S.q)}」は見つかりません</b><br>短くするか、ほかの言い方で探してください</p>`:''}${S.q?'':`<p>${A().screens.map(x=>x.name).join('・')}の中から探します</p>`}</div>`}
function hit(h){if(!h)return;S.q='';S.open=null;if(S.view!=h.v||S.path.length)visit(h.v);if(h.act!=null)return run('*',whole(now()).acts[h.act]);if(!h.id)return render();const tt=thing(now(),h.id),op=tt&&tt.into;if(op)return enter(op,h.id);S.pane[pkey()]=S.pane[pkey()]=='full'?'line':S.pane[pkey()];S.sel=null;render();const l=$$(`#body [data-pick="${h.id}"],#body [data-tap="${h.id}"]`),n=Math.max(0,l.findIndex(e=>e.closest('#in'))),e=l[n]||$(`#in [data-k="${h.id}"]`);if(!e){visit('list');S.lim=things(now()).findIndex(t=>t.id==h.id)+20;render();const e=$(`.lr[data-k="${h.id}"]`);if(e)e.scrollIntoView({block:'center'});return}e.scrollIntoView({block:'center'});if(l[n])pick(h.id,n);else{const b=e.matches('button')?e:$('button',e);if(b)b.focus()}}
const openFind=()=>{if(gate())return;pick(null);S.open='*find';S.hi=0;render();$('[data-q]').focus()};
function listAll(){const a=A(),s=shown(),L=things(s),m=S.lim||100;
 return `<div class="auto"><h2>${a.title}の一覧</h2>${L.slice(0,m).map(t=>`<div class="lr" data-k="${t.id}"><b>${esc(t.name)}</b>${blk(t.id)||`<div class="vs">${t.vals.map(v=>`<span data-k="${v.k}">${v.k==t.name||v.ask?'':`<i>${v.k}</i>`}${ctl(t.id,v,1)}</span>`).join('')}</div>${(t.acts||[]).map((x,i)=>act(t.id,x,i)).join('')}`}${S.open&&S.open.startsWith(t.id+'|')?`<span class="more">${chips(S.open,V(s,S.open))}</span>`:''}</div>`).join('')}${L.length>m?`<button class="a" data-lim="${m+100}" style="margin-top:16px">続きを出す（あと ${D(L.length-m)} 件）</button>`:''}</div>`;}
part({dests:()=>A().list===false?[]:[['list','一覧','list',0]],bar:exp=>`<button class="fi" ${exp('*find')} aria-label="探す">${ic('search')}<span>探す</span></button>`,drop:o=>o=='*find'&&find(),auto:()=>S.view=='list'&&listAll(),reset:()=>{S.lim=0},
 click:(e,q)=>{let b;if(b=q('hit')){hit(hits(S.q)[+b.dataset.hit]);return 1}if(b=q('lim')){S.lim=+b.dataset.lim;render();return 1}if((b=q('more'))&&b.dataset.more=='*find'&&S.open!='*find'){openFind();return 1}},
 input:f=>{if(!f.matches('[data-q]'))return;S.q=f.value;S.hi=0;render();return 1},
 key:(e,t,d)=>{if(t.matches('[data-q]')&&(d&&!d[0]||e.key=='Enter')){e.preventDefault();const l=Math.min(8,hits(S.q).length);if(d){S.hi=l?(S.hi+d[1]+l)%l:0;render()}else hit(hits(S.q)[S.hi]);return 1}if((e.key=='/'&&!t.matches('input,textarea'))||(e.key=='k'&&(e.ctrlKey||e.metaKey))){e.preventDefault();openFind();return 1}}});
// ==== 続いているもの: live(s)。曲・通話・時間
KEYS.push('data-live','data-seek');
// 画面を離れても続いているもの。名前を押すと、その画面へ行く。止める・進めるは、見る所を変えるだけなので記録しない
const mmss=n=>Math.floor(n/60)+':'+String(Math.floor(n%60)).padStart(2,'0');
function live(){const l=A().live&&A().live(shown());if(!l)return '';
 return `<div class="lv"><button class="nm" data-livego>${ic(l.icon||'play')}<b>${esc(l.name)}</b><span>${esc(l.sub||'')}</span></button>${l.len?`<label class="sk"><span>${mmss(l.at)}</span><input type="range" data-seek min="0" max="${Math.round(l.len)}" value="${Math.round(l.at)}" style="--p:${l.at/l.len*100}%" aria-label="今の所" aria-valuetext="${mmss(l.at)}"><span>${mmss(l.len)}</span></label>`:l.note?`<span class="sk">${esc(l.note)}</span>`:''}<span class="la">${l.acts.map((a,i)=>`<button data-live="${i}" title="${a.name}">${ic(a.icon)}<span>${a.name}</span></button>`).join('')}</span></div>`}
setInterval(()=>{const a=A();if(!a||!a.live||document.activeElement&&document.activeElement.matches('[data-seek]:active'))return;const l=a.live(now());if(!l||!l.run)return;if(l.len&&l.at>=l.len&&l.end)return turn(l.end);const e=$('#live');if(e)fill(e,live())},1000);
part({strip:()=>`<div id="live">${live()}</div>`,
 click:(e,q)=>{let b;if(q('livego')){const l=A().live(now());if(l.go){if(S.view!=l.go.v||S.path.length)visit(l.go.v);if(l.go.open)enter(l.go.open,l.go.id)}return 1}if(b=q('live')){turn(A().live(now()).acts[b.dataset.live].set);return 1}},
 input:f=>{if(!f.matches('[data-seek]'))return;f.style.setProperty('--p',f.value/f.max*100+'%');clearTimeout(S.skt);S.skt=setTimeout(()=>turn(A().live(now()).seek(+f.value)),120);return 1}});
// ==== 書く所: write {ph, yes, set(言葉)…}。書きかけは、画面を離れても残る。post は先に画面へ入れて裏で送る。stick は新しいものが下に付く画面
Object.assign(S,{draft:{},out:[]});KEYS.push('data-pen','data-sendpen');
// 書く所。主役のすぐ下に置く。送った後の待ち・失敗も、ここに出す
function pen(){const w=on()&&scr().write&&!S.many&&!S.aim?scr().write(now(),arg()):null;if(!w)return '';const b=blk('pen');if(b)return b;const d=S.draft[pid(S)]||'';
 return `<div class="pn"><textarea data-pen rows="1" placeholder="${esc(w.ph)}" aria-label="${esc(w.ph)}">${esc(d)}</textarea><button class="a go" data-sendpen ${d.trim()?'':'disabled'}>${esc(w.yes)}</button></div>`}
function sendPen(){const k=pid(S),w=scr().write(now(),arg()),t=(S.draft[k]||'').trim();if(!t)return;delete S.draft[k];const e=$('[data-pen]');if(e){e.value='';e.style.height=''}S.toEnd=1;run('pen',{name:w.yes,...w,set:w.set(t),post:w.post&&(rep=>w.post(rep,t)),stop:()=>{S.draft[k]=t}})}
const grow=()=>{const e=$('[data-pen]');if(e){e.style.height='auto';e.style.height=Math.min(e.scrollHeight+2,168)+'px'}};
// 先に画面へ入れて、裏で送る。戻した分は送らない。つながっていなければ、つながった時に送る
async function post(a,e,app=S.app){if(!e){const h=hist(),c=h.cur;change(a.set,a.said);if(h.cur==c)return;e=h.list[h.cur];e.sent=1;render()}const h=H[app],live=()=>h.list.indexOf(e)>=0&&h.list.indexOf(e)<=h.cur;if(S.net=='off'){S.out.push([a,e,app]);return}
 try{await a.post();if(!live())return;if(a.wall){e.wall=a.wall;e.back=a.back}arrive(app,x=>a.done&&a.done(x,1))}catch(x){if(!live())return;if(S.net=='off')S.out.push([a,e,app]);else arrive(app,y=>a.done&&a.done(y,0))}if(a.after&&live()&&S.net!='off')a.after()}
part({post:a=>post(a),net:n=>{if(n!='off')for(const x of S.out.splice(0))post(...x)},reset:()=>{S.sticky=null},
 tool:p=>p&&low()&&!ho('side','')?whole(now()).vals.filter(v=>v.rare).map(v=>`<button class="rr" data-more="*|${v.k}" aria-expanded="${S.open=='*|'+v.k}">${v.k}${ic('chevron-down')}</button>`).join(''):'',
 foot:w=>{if(!low()||!scr().write)return;const cw=scr().write(now(),arg()),vo=w.vals.find(v=>(cw||v.rare)&&S.open=='*|'+v.k),cv=cw?w.vals.filter(v=>!v.rare):[];return `${vo?`<div class="f1"><i>${vo.k}</i>${chips('*|'+vo.k,V(now(),'*|'+vo.k))}</div>`:''}${cv.length?`<div class="gs cw">${cv.map(v=>`<button class="a" data-more="*|${v.k}" aria-expanded="${S.open=='*|'+v.k}">${v.k}${v.v?': '+v.v:''}${ic('chevron-down')}</button>`).join('')}${(w.acts||[]).map((a,i)=>act('*',a,i,i||a.sub?'':'go')).join('')}</div>`:`${cw?'':w.vals.filter(v=>!v.rare).map(f1).join('')}${w.note||''}${goBtn()}`}`||' '},
 pre:x=>{x.sk=x.sc&&scr().stick;x.h0=x.ro.scrollHeight;x.end=x.sk&&(S.toEnd||S.sticky!=pid(S)||x.h0-x.ro.scrollTop-x.ro.clientHeight<48);S.toEnd=0;fill($('#pen'),x.sc?pen():'');grow();R.style.setProperty('--pen',$('#pen').offsetHeight+'px')},
 done:x=>{if(x.sk&&!x.st){if(x.end){x.ro.scrollTop=x.ro.scrollHeight;S.newer=0}else if(x.ro.scrollHeight>x.h0+4&&!S.pv)S.newer=1;S.sticky=pid(S)}else S.newer=0;$('#newer').hidden=!S.newer},
 click:(e,q)=>{if(q('sendpen')){sendPen();return 1}if(q('end')){S.toEnd=1;render();return 1}},
 input:f=>{if(!f.matches('[data-pen]'))return;S.draft[pid(S)]=f.value;const b=$('[data-sendpen]');if(b)b.disabled=!f.value.trim();grow();return 1},
 key:(e,t)=>{if(t.matches('[data-pen]')&&e.key=='Enter'&&!e.shiftKey&&!e.isComposing&&e.keyCode!=229&&!matchMedia('(pointer:coarse)').matches){e.preventDefault();sendPen();return 1}}});
document.addEventListener('scroll',e=>{const x=low()?$('#body'):$('#slot');if(S.newer&&e.target==x&&x.scrollHeight-x.scrollTop-x.clientHeight<48){S.newer=0;$('#newer').hidden=true}},true);
// ==== 続きを読む: tail {name, load}。押したときだけ足す
S.tl={};
// 続きを読む。だめなら、その場所に理由と「もう一度」
async function tail(){const k=pid(S),w=spotNow(),t=scr().tail(now(),arg());S.tl[k]={st:'run'};render();try{const f=await t.load(p=>{if(S.tl[k]){S.tl[k].p=p;render()}});delete S.tl[k];arrive(w.app,f)}catch(e){S.tl[k]={st:'fail',why:e.message}}render()}
function tailBox(){const t=scr().tail&&scr().tail(now(),arg()),k=S.tl[pid(S)];return !t?'':`<div class="tail" data-k="*tail">${k&&k.st=='run'?`<div>${prog(k.p)}</div>`:`${k?`<p>${ic('warning')}${esc(k.why)}</p>`:''}<button class="a" data-tail>${k?'もう一度読む':esc(t.name)}</button>`}</div>`}
part({tail:tailBox,click:(e,q)=>{if(q('tail')){tail();return 1}}});
// ==== 絞る: sift [{k 名前, opts:[{t, n 件数, on, set}]}]。見る所を変えるだけなので、記録しない
const sift=s=>on()&&scr().sift?scr().sift(s,arg()).map(x=>({...x,v:'',turn:1,multi:1})):[],sifted=s=>sift(s).reduce((n,x)=>n+x.opts.filter(o=>o.on).length,0);
const unsift=()=>{S.pv=null;const l=[];sift(now()).forEach((x,i)=>x.opts.forEach((o,j)=>o.on&&l.push([i,j])));turn(s=>{for(const [i,j] of l){const o=sift(s)[i].opts[j];if(o.on)o.set(s)}})};
part({thing:(s,id)=>id=='~'&&{id:'~',name:'',vals:sift(s),acts:[]},narrow:()=>sifted(shown())>0,none:s=>sifted(s)&&!things(s).length&&{title:'当てはまるものがありません',text:'絞る言葉を減らすと、出てきます。',btn:'<button class="a go" data-unsift>絞りをやめる</button>'},mine:()=>S.open=='*sift',
 inner:s=>{const l=low()?[]:sift(s);return l.length?`<div class="sf">${l.map(v=>`<div data-k="${v.k}"><i>${v.k}</i>${chips('~|'+v.k,v)}</div>`).join('')}${sifted(now())?'<button class="a" data-unsift>絞りをやめる</button>':''}</div>`:''},
 foot:(w,line)=>{const l=low()||line?sift(shown()):[],sn=sifted(now()),no=!!ho('none',shown());if(!l.length)return;const v0=w.vals.filter(v=>!(low()&&v.turn));return `${v0.map(f1).join('')}${w.note||''}<div class="gs"><button class="a" ${low()?`data-more="*sift" aria-expanded="${S.open=='*sift'}"`:'data-pane="open"'}>${ic('filter')}${low()&&w.vals.some(v=>v.turn)?'絞る・並べる':'絞る'}${sn?`<small>${sn}</small>`:''}</button>${(w.acts||[]).map((a,i)=>act('*',a,i,i||a.sub||no?'':'go')).join('')}</div>`},
 card:()=>{if(S.open!='*sift'||!low())return;return `<h2><span>${whole(now()).vals.some(v=>v.turn)?'絞る・並べる':'絞る'}</span><i></i>${sifted(now())?'<button class="a" data-unsift>絞りをやめる</button>':''}<button data-off aria-label="閉じる">${ic('dismiss')}</button></h2><p class="ros">${esc(whole(shown()).name)}</p>${whole(shown()).vals.filter(v=>v.turn).map(v=>`<div class="f" data-k="${v.k}"><span>${v.k}</span><div>${chips('*|'+v.k,v)}</div></div>`).join('')}${sift(shown()).map(v=>`<div class="f" data-k="${v.k}"><span>${v.k}</span><div>${chips('~|'+v.k,v)}</div></div>`).join('')}`},
 post0:x=>{x.B.style.paddingBottom=S.open=='*sift'&&low()?x.C.offsetHeight+'px':''},
 click:(e,q)=>{if(q('unsift')){unsift();return 1}}});
// ==== 置く・引く・つなぐ: blank 空いた所（data-blank）でできること、drag 引いて動かす（data-drag）、aim 相手を選ぶ {q, ok(id), set(id), said(id)}
Object.assign(S,{aim:null,at:null});
// 主役の中の場所。data-blank に書いた横幅の目盛りに直して、アプリへ渡す
const at0=(b,e)=>{b=b||$('#in');const r=b.getBoundingClientRect(),q=$('#slot').getBoundingClientRect(),k=(+b.dataset.blank||r.width)/r.width;return {x:(e.clientX-r.left)*k,y:(e.clientY-r.top)*k,k,l:e.clientX-q.left+$('#slot').scrollLeft,t:e.clientY-q.top+$('#slot').scrollTop}};
function aimAt(id){const {a,from}=S.aim;if(!a.ok(id))return;S.aim=null;change(a.set(id),a.said(id));pick(from)}
// 引いて動かす: 5 px 動いたら始まる。離すまでは試し見で、Esc でやめられる
let dg=null;
const dragFn=(id,d)=>{const ids=(S.many||[]).includes(id)?S.many:[id],l=ids.map(i=>scr().drag(now(),i,{...d,all:ids}));return l.some(x=>!x)?null:{set:x=>l.forEach(f=>f.set(x)),said:ids.length>1?`${ids.length} ${unit()}を動かした`:l[0].said}};
document.addEventListener('pointerdown',e=>{const b=e.target.closest('#in [data-drag]');if(b&&!e.button&&scr().drag&&!S.aim)dg={id:b.dataset.drag,x:e.clientX,y:e.clientY,b:b.closest('[data-blank]'),p:e.pointerId}},true);
document.addEventListener('pointermove',e=>{if(!dg||dg.p!=e.pointerId)return;const dx=e.clientX-dg.x,dy=e.clientY-dg.y;if(!dg.on&&Math.hypot(dx,dy)<5)return;e.stopPropagation();clearTimeout(wait);if(!dg.on){dg.on=1;if(S.sel)pick(null);R.classList.add('drg');dg.o=low()?$('#body'):$('#slot');dg.s0=dg.o.scrollTop;dg.R=$$('#in [data-pick]').filter(x=>x.dataset.pick!=dg.id).map(x=>[x.dataset.pick,x.getBoundingClientRect()]).reverse()}
 dg.e={clientX:e.clientX,clientY:e.clientY};aimDrag();if(!dg.t)dg.t=requestAnimationFrame(dragStep)},true);
// どこに重なっているかは、引き始めた時の並びで決める（動いた後の並びで決めると、行ったり来たりする）
function aimDrag(){const e=dg.e,a=at0(dg.b,e),y=e.clientY+dg.o.scrollTop-dg.s0,o=dg.R.find(([,r])=>e.clientX>=r.left&&e.clientX<=r.right&&y>=r.top&&y<=r.bottom);dg.f=dragFn(dg.id,{dx:(e.clientX-dg.x)*a.k,dy:(e.clientY-dg.y)*a.k,x:a.x,y:a.y,k:a.k,over:o&&o[0]})}
// 端まで引いたら、続きを送る
function dragStep(){if(!dg||!dg.on)return;dg.t=0;const q=dg.o.getBoundingClientRect(),v=dg.b?0:dg.e.clientY<q.top+40?-9:dg.e.clientY>q.bottom-40?9:0,t0=dg.o.scrollTop;if(v){dg.o.scrollTop+=v;if(dg.o.scrollTop!=t0){aimDrag();dg.t=requestAnimationFrame(dragStep)}}if(!dg.f)return;const s=structuredClone(now());dg.f.set(s);S.pv={key:'drag',s,hold:true};render()}
const endDrag=ok=>{const d=dg;dg=null;if(!d||!d.on)return;R.classList.remove('drg');cancelAnimationFrame(d.t);S.pv=null;quiet=true;setTimeout(()=>quiet=false,0);if(ok&&d.f)change(d.f.set,d.f.said);else render()};
document.addEventListener('pointerup',()=>endDrag(1),true);document.addEventListener('pointercancel',()=>endDrag(0),true);
document.addEventListener('touchmove',e=>{if(dg&&dg.on)e.preventDefault()},{passive:false});
document.addEventListener('contextmenu',e=>{if(matchMedia('(pointer:coarse)').matches&&e.target.closest('#in [data-pick],#in [data-into]'))e.preventDefault()});
part({thing:(s,id)=>id=='@'&&{id:'@',vals:[],acts:[],...scr().blank(s,S.at,arg())},ran:id=>{if(id=='@')S.sel=null},hold:()=>{dg=null},reset:()=>{S.aim=null},cls:c=>c.toggle('aim',!!S.aim),
 run:(id,a)=>{if(!a.aim)return;all('reset');Object.assign(S,{sel:null,open:null,pv:null,aim:{from:id,a:a.aim}});render();say(a.aim.q);const f=$(`#in [data-pick="${id}"]`);if(f)f.focus({preventScroll:true});return 1},
 side:tools=>S.aim&&[tools,`<h1>${esc(S.aim.a.q)}</h1><p>${low()?'':'重ねると、決めた後の姿が見えます'}</p>`,'',`<div class="gs"><button class="a" data-noaim>選ぶのをやめる</button></div>`],
 paint:n=>{if(S.aim)$$('[data-pick]',n).forEach(e=>{const i=e.getAttribute('data-pick');if(i==S.aim.from)e.setAttribute('data-on','');else if(S.aim.a.ok(i))e.setAttribute('data-aim','')})},
 pre:x=>{const h=$('#here');h.hidden=S.sel!='@';if(S.sel=='@'){h.style.left=S.at.l+'px';h.style.top=S.at.t+'px'}},
 want:e=>{const m=S.aim&&e.closest('#in [data-pick]');return m&&(S.aim.a.ok(m.dataset.pick)?['m'+m.dataset.pick,S.aim.a.set(m.dataset.pick)]:[null,null])},
 click:(e,q)=>{if(q('noaim')){const f=S.aim.from;S.aim=null;pick(f);return 1}},touch:(e,q)=>{if(!S.aim)return;const p=q('pick');if(p)aimAt(p.dataset.pick);return 1},
 bare:(e,q,inC)=>{const b=q('blank');if(b&&!S.sel&&scr().blank&&!inC){S.at=at0(b,e);if(scr().blank(now(),S.at,arg()))pick('@')}},
 esc:()=>{if(S.sel||!S.aim)return;const f=S.aim.from;S.aim=null;S.pv=null;pick(f);return 1},
 key:(e,t,d)=>{if(e.key=='Escape'&&dg&&dg.on){endDrag(0);return 1}if(d&&e.shiftKey&&t.closest('[data-drag]')&&scr().drag){e.preventDefault();const g=dragFn(t.closest('[data-drag]').dataset.drag,{dx:d[0]*10,dy:d[1]*10,step:d});if(g)change(g.set,g.said,'mv'+t.dataset.pick);return 1}if((e.key=='Enter'||e.key==' ')&&S.aim&&t.matches('#body [data-pick]')){e.preventDefault();aimAt(t.dataset.pick);return 1}}});
// ==== まとめて選ぶ: many。同じ値・同じ操作を持つものを、まとめて直す（unit は数え方: 通・冊）
S.many=null;KEYS.push('data-mark');let hold1=0;
// まとめて選んだもの。どれにも同じ値・同じ操作があれば、1 つのもののように直せる
function bunch(s){const ids=S.many||[],L=ids.map(id=>things(s).find(t=>t.id==id)).filter(Boolean),n=L.length,each=(x,f)=>{for(const id of ids){const t=things(x).find(t=>t.id==id),g=t&&f(t);if(g)g.set(x)}};if(!n)return {id:'+',name:'',vals:[],acts:[]};
 return {id:'+',name:`${n} ${unit()}`,vals:L[0].vals.filter(v=>v.opts&&!v.ro&&!v.ask&&!v.turn&&L.every(t=>{const w=t.vals.find(w=>w.k==v.k);return w&&w.opts&&w.opts.length==v.opts.length&&w.opts.every((o,i)=>o.t==v.opts[i].t)})).map(v=>({...v,v:L.every(t=>t.vals.find(w=>w.k==v.k).v==v.v)?v.v:'',opts:v.opts.map((o,i)=>({t:o.t,s:o.s,set:x=>each(x,t=>t.vals.find(w=>w.k==v.k).opts[i])}))})),
  acts:(L[0].acts||[]).filter(a=>a.set&&!a.turn&&!a.check&&!a.wait&&!a.send&&!a.post&&!a.wall&&L.every(t=>(t.acts||[]).some(b=>b.name==a.name))).map(a=>({name:a.name,sub:a.sub,said:`${n} ${unit()}を${a.did||'「'+a.name+'」にした'}`,set:x=>each(x,t=>(t.acts||[]).find(b=>b.name==a.name))}))}}
// まとめて選ぶ。Shift なら、前に選んだものからここまで
function mark1(id,shift){const m=S.many||[];if(shift&&S.last&&S.last!=id){const l=[...new Set($$('#in [data-pick],#in [data-into]').map(e=>e.dataset.pick||e.dataset.into.split('|')[1]))],a=l.indexOf(S.last),b=l.indexOf(id);if(a>=0&&b>=0)for(const x of l.slice(Math.min(a,b),Math.max(a,b)+1))if(!m.includes(x))m.push(x);S.many=m}else S.many=m.includes(id)?m.filter(x=>x!=id):[...m,id];S.last=id;Object.assign(S,{sel:null,open:null,pv:null,pos:null});if(!S.many.length)S.many=null;render();say(S.many?`${S.many.length} ${unit()}を選んでいます`:'選び終えた')}
part({thing:(s,id)=>id=='+'&&bunch(s),reset:()=>{S.many=null},ran:id=>{if(id=='+')S.many=null},cls:c=>c.toggle('many',!!S.many),before:()=>{if(S.many){S.many=on()?S.many.filter(id=>things(now()).some(t=>t.id==id)):[];if(!S.many.length)S.many=null}},
 side:tools=>{if(!S.many)return;const b=bunch(now());return [tools,`<h1>${big(b.name+'を選んでいます')}</h1><p>押すと足せます。もう一度押すと外れます</p>`,low()?'':`<div class="pk">${S.many.map(id=>thing(now(),id)).filter(Boolean).map(t=>`<div data-k="${t.id}"><span>${esc(t.name)}</span><button data-mark="${t.id}" aria-label="${esc(t.name)}を外す">${ic('dismiss')}</button></div>`).join('')}</div>`,`${b.vals.map(v=>`<div class="f1"><i>${v.k}</i>${ctl('+',v)}${S.open=='+|'+v.k?`<div class="more">${chips('+|'+v.k,v)}</div>`:''}</div>`).join('')}<div class="gs">${b.acts.map((a,i)=>act('+',a,i,i||a.sub?'':'go')).join('')}<button class="a" data-manyoff>選び終える</button></div>`]},
 paint:n=>{const M=S.many||[];$$('[data-mark]',n).forEach(e=>e.setAttribute('aria-pressed',M.includes(e.getAttribute('data-mark'))));if(S.many)$$('[data-pick],[data-into]',n).forEach(e=>{const i=e.getAttribute('data-pick')||e.getAttribute('data-into').split('|')[1];if(M.includes(i))e.setAttribute('data-on','');e.setAttribute('aria-pressed',M.includes(i))})},
 cardbtn:t=>scr().many&&t.id!='@'&&`<button class="mo" data-manyon="${t.id}">ほかも選ぶ</button>`,
 click:(e,q)=>{let b;if(b=q('mark')){mark1(b.dataset.mark,e.shiftKey);return 1}if(b=q('manyon')){S.many=[];mark1(b.dataset.manyon);return 1}if(q('manyoff')){S.many=null;render();return 1}},
 touch:(e,q)=>{const c=scr().many&&(S.many||e.ctrlKey||e.metaKey),b=c&&(q('into')||q('pick'));if(b){mark1(b.dataset.pick||b.dataset.into.split('|')[1],e.shiftKey);return 1}return !!S.many},
 esc:()=>{if(S.sel||!S.many)return;S.many=null;render();return 1},
 key:(e,t)=>{if(!S.many)return;if(e.key=='a'&&(e.ctrlKey||e.metaKey)&&!t.matches('input,textarea')){e.preventDefault();S.many=things(now()).map(x=>x.id);render();return 1}if((e.key=='Enter'||e.key==' ')&&t.matches('#body [data-pick]')){e.preventDefault();mark1(t.dataset.pick,e.shiftKey);return 1}}});
// 指なら、長く押すと選び始める
document.addEventListener('pointerdown',e=>{clearTimeout(hold1);const p=e.pointerType!='mouse'&&on()&&scr().many&&!S.many&&!ho('side','')&&e.target.closest('#in [data-pick],#in [data-into]');if(p){const i=p.dataset.pick||p.dataset.into.split('|')[1];hold1=setTimeout(()=>{if(R.classList.contains('drg'))return;all('hold');quiet=true;mark1(i)},480)}},true);
document.addEventListener('pointermove',e=>{if(hold1&&e.pointerType!='mouse'&&Math.hypot(e.movementX||0,e.movementY||0)>3)clearTimeout(hold1)},true);for(const t of ['pointerup','pointercancel'])document.addEventListener(t,()=>clearTimeout(hold1),true);
// ==== 手元: 触ったもの（data-pick）のすぐ横に、直せる値とできることを出す
KEYS.push('data-pick');
const anchor=()=>{if(S.sel=='@')return $('#here');const l=$$(`#body [data-pick="${S.sel}"],#body [data-tap="${S.sel}"]`);return l[Math.min(S.nth,l.length-1)]},body=e=>($('[data-body]',e)||e).getBoundingClientRect();
const root=e=>e.closest('#side')?'#side':'#in';
function card(){const t=on()&&S.sel&&!wait0()?thing(shown(),S.sel):null;if(!t)return '';
 const k=blk(t.id),R0=k?[]:t.vals.filter(v=>v.ro),ro=R0.map(v=>`<span class="ro">${v.k} ${esc(v.v)}</span>`).join('');
 return `<h2><span>${esc(t.name)}</span>${R0.length<2?ro:''}<i></i>${k?'':(t.acts||[]).map((a,i)=>act(t.id,a,i)).join('')}${S.pv&&S.pv.key!='in'?'<span class="try">試し見</span>':`${k?'':cat('cardbtn',t)}<button data-off aria-label="閉じる">${ic('dismiss')}</button>`}</h2>${R0.length>1?`<p class="ros">${ro}</p>`:''}${k||t.vals.filter(v=>!v.ro&&(!low()||!S.open||S.open==t.id+'|'+v.k)).map(v=>{const key=t.id+'|'+v.k;return `<div class="f" data-k="${v.k}"><span>${v.k}${v.u?`<small> ${v.u}</small>`:''}</span><div>${ctl(t.id,v)}</div>${(v.ask&&v.opts)||S.open==key?`<div class="more">${chips(key,v)}</div>`:''}</div>`}).join('')}`}
// 手元の置き場所: 触ったもののすぐ横で、ほかの触れるものをいちばん隠さない側。いちど出たら、選び直すまで動かさない
// 横に長い行は、箱ではなく、字のある所だけを隠さないようにする
const letters=e=>[...e.children].map(c=>{const r=document.createRange();r.selectNodeContents(c);return r.getBoundingClientRect()}).filter(r=>r.width);
let hold=false;
function place(C,re){const B=$('#body'),m=S.sel&&C.offsetHeight?anchor():null;
 if(!m){C.removeAttribute('style');return}
 if(low()){C.removeAttribute('style');B.style.paddingBottom=C.offsetHeight+'px';if(!S.pos||C.offsetHeight>S.pos[2]){S.pos=[0,0,C.offsetHeight];const r=body(m),q=B.getBoundingClientRect(),b=q.bottom-C.offsetHeight;if(r.bottom+12>b)B.scrollTop+=Math.min(r.bottom+12-b,r.top-q.top-8);else if(r.top<q.top+8+(deepAt()?$('.s0').offsetHeight:0))B.scrollTop-=q.top+8+(deepAt()?$('.s0').offsetHeight:0)-r.top}return}
 if(!S.pos){const op=S.open;S.wh=[0,0];for(const k of [op,null,...thing(shown(),S.sel).vals.filter(v=>v.seq).map(v=>S.sel+'|'+v.k)]){S.open=k;fill(C,card());S.wh=[Math.max(S.wh[0],C.offsetWidth),Math.max(S.wh[1],C.offsetHeight)]}S.open=op;
  if(!S.ask)for(const a of thing(shown(),S.sel).acts||[])if(a.check){S.ask={id:S.sel,a,w:spotNow()};fill(C,card());S.wh=[Math.max(S.wh[0],C.offsetWidth),Math.max(S.wh[1],C.offsetHeight)];S.ask=null}fill(C,card())}
 const q=B.getBoundingClientRect(),[w,h]=S.wh,g=8,cx=x=>Math.max(q.left+g,Math.min(x,q.right-w-g)),cy=y=>Math.max(q.top+g,Math.min(y,q.bottom-h-g));
 if(!S.pos){const r=m.getBoundingClientRect(),me=$$(`#body [data-pick="${S.sel}"]`).map(e=>e.getBoundingClientRect()),af=after($('#in'),m),O=$$('#body [data-pick],#body [data-keep],.s1 h1,.s3>*').filter(e=>e.dataset.pick!=S.sel).map(e=>[e,e.getBoundingClientRect()]).filter(([,o])=>o.bottom>q.top&&o.top<q.bottom).flatMap(([e,o])=>o.width>w*1.4&&e.children.length?letters(e):[o]),ov=(b,x,y)=>Math.max(0,Math.min(b.right,x+w)-Math.max(b.left,x))*Math.max(0,Math.min(b.bottom,y+h)-Math.max(b.top,y));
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
const back=()=>{const m=S.sel&&anchor();S.open=null;S.pv=null;const k=S.sel;pick(null);if(m){const e=$(`${root(m)} [data-pick="${k}"]`);if(e)e.focus({preventScroll:true})}};
// 矢印キー: 主役がどんな形でも、その向きでいちばん近い「触れるもの」へ移る
function step(e,dx,dy){const R0=root(e),r=body(e),c=[(r.left+r.right)/2,(r.top+r.bottom)/2],l=$$(`${R0} [data-pick],${R0} [data-tap],${R0} [data-into]`).filter(x=>x!=e).map(x=>{const q=body(x),X=(q.left+q.right)/2-c[0],Y=(q.top+q.bottom)/2-c[1],a=X*dx+Y*dy,b=Math.abs(X*dy)+Math.abs(Y*dx);return [a>4?a+b*2.5:1e9,x]}).sort((a,b)=>a[0]-b[0]);if(l[0]&&l[0][0]<1e9)l[0][1].focus()}
part({mine:()=>!!S.sel,card,post0:x=>place(x.C),back:()=>{if(S.sel){back();return 1}},esc:()=>{if(!S.sel)return;back();return 1},
 paint:n=>{$$('[data-pick]',n).forEach(e=>{if(e.getAttribute('data-pick')==S.sel)e.setAttribute('data-on','');if(e.nodeName!='BUTTON'){e.setAttribute('tabindex','0');e.setAttribute('role','button')}});if(S.sel)$$(`[data-tap="${S.sel}"]`,n).forEach(e=>e.setAttribute('data-on',''))},
 touch:(e,q,inC)=>{const b=q('pick');if(!b)return;S.px=e.detail?e.clientX:0;const n=$$(`#body [data-pick="${b.dataset.pick}"]`).indexOf(b);if(S.sel==b.dataset.pick&&S.nth==n&&!inC)pick(null);else pick(b.dataset.pick,n);return 1},
 key:(e,t,d,o)=>{const p=t.closest('#body [data-pick],#body [data-tap],#body [data-into]');if(d&&p&&!o&&!(d[1]&&p.closest('#lst'))&&!t.matches('input,textarea')){e.preventDefault();step(p,...d);return 1}if((e.key=='Enter'||e.key==' ')&&t.matches('[data-pick]')){e.preventDefault();pick(t.dataset.pick,$$(`#body [data-pick="${t.dataset.pick}"]`).indexOf(t));const v=$('#card input,#card [aria-pressed=true],#card button:not([data-off]):not(:disabled)');if(v)v.focus();return 1}}});
document.addEventListener('scroll',e=>{if((e.target.id=='slot'||e.target.className=='s2')&&S.sel&&!low()){if(hold){hold=false;return}S.pos=null;place($('#card'))}},true);
