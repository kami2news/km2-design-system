# 会計: 品物 3 つの組み合わせを 2 万通り選び、会計するまでのマウスの移動と、画面を送る長さの平均を、KM1 と KM2 で比べる。使い方: python3 avg.py
# 時間は、狙う物の遠さと大きさから見積もる式（Card・Moran・Newell、0.8 + 0.1 log2(距離/大きさ + 0.5) 秒）による
import asyncio,math,random
from pathlib import Path
from playwright.async_api import async_playwright
P=Path(__file__).parent.resolve()
near=lambda a,r:(max(r[0]+10,min(a[0],r[0]+r[2]-10)),max(r[1]+8,min(a[1],r[1]+r[3]-8)))
def run(T,G,vh,top,mx,N=20000):
    random.seed(1); tm=ts=0; ti=0
    for _ in range(N):
        p=(640,380); sc=0
        for r in [T[i] for i in random.sample(range(len(T)),3)]+[G]:
            fx=r[4]
            y=r[1]-(0 if fx else sc)
            if not fx:
                if y<top: d=y-top; 
                elif y+r[3]>vh: d=y+r[3]-vh
                else: d=0
                sc+=d; ts+=abs(d); y=r[1]-sc
            q=near(p,(r[0],y,r[2],r[3])); d=math.dist(p,q); tm+=d; ti+=.8+.1*math.log2(max(d,1)/min(r[2],r[3])+.5) ; p=q
    return round(tm/N),round(ts/N),round(ti/N,2)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(); q=await b.new_page(viewport={'width':1280,'height':760})
        await q.goto(f'file://{P}/km1/km1.html#pan'); await q.wait_for_timeout(700)
        bx="s=>[...document.querySelectorAll(s)].map(e=>{const r=e.getBoundingClientRect();return [r.x,r.y+scrollY,r.width,r.height,0]})"
        T=await q.evaluate(bx,'.tiles .km1-card'); G=(await q.evaluate("()=>[...document.querySelectorAll('button')].filter(e=>e.textContent.includes('会計する')).map(e=>{const r=e.getBoundingClientRect();return [r.x,r.y+scrollY,r.width,r.height,0]})"))[0]
        print('KM1 札',len(T),[round(x) for x in T[0]],[round(x) for x in T[-1]],'会計する',[round(x) for x in G],'→ 移動・送り・時間',run(T,G,760,0,0))
        await q.goto(f'file://{P}/index.html'); await q.evaluate("()=>{document.querySelector('#demo').style.cssText='height:0;overflow:hidden;border:0';show1('pan')}"); await q.wait_for_timeout(300)
        bx=bx.replace(',0]',',1]'); T=await q.evaluate(bx,'#in .ti'); G=(await q.evaluate(bx,'#side .a.go'))[0]
        print('KM2 札',len(T),[round(x) for x in T[0]],[round(x) for x in T[-1]],'会計する',[round(x) for x in G],'→ 移動・送り・時間',run(T,G,760,0,0))
        await b.close()
asyncio.run(main())
