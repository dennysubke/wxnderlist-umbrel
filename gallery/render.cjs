const fs=require('node:fs'),path=require('node:path'),sharp=require('sharp'),{ chromium }=require('playwright')
const src='src/site/public/',out='gallery/denny-wxnderlist/'
const read=p=>fs.readFileSync(p,'utf8')
const uri=(p,f='image/png')=>'data:'+f+';base64,'+fs.readFileSync(p).toString('base64')
const underline=read(src+'index.html').match(/<svg class="underline".*?<\/svg>/)[0]
const paths=JSON.parse('['+read(src+'home/films.js').split('paths = [')[1].split(']')[0].trim().replace(/,$/,'')+']')
const svg=(p,w=28,h=28)=>'<svg width="'+w+'" height="'+h+'" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round">'+p+'</svg>'
const check=svg('<path stroke="none" fill="white" d="'+paths[3]+'"/>',68,68)
const star=svg('<path fill="currentColor" d="'+paths[2]+'"/>',60,60)
const ribbon='<svg width="86" height="140" viewBox="0 0 24 39"><path fill="#e62e1e" d="'+paths[0]+'"/><path fill="white" d="'+paths[1]+'"/></svg>'
const deck=(side,count,hue,bg,emph,icon)=>'<div class="paper '+side+'" style="--hue:'+hue+';--back:'+bg+'"><b>'+icon+'</b>'+Array.from({length:count},(_,i)=>'<div class="item"><i class="'+(emph===i?'red':'')+'">'+(emph===i?check:'')+'</i><em>'+(emph===i?ribbon:star)+'</em></div>').join('')+'</div>'
const toolbar='<div class="toolbar"><div class="left"><div class="dots"><i></i><i></i><i></i></div>'+svg('<rect x="2.1" y="4" width="19.8" height="16" rx="3"/><path d="M9 4.5v15M5.2 8h.55M5.2 11h.55M5.2 14h.55"/>',31,31)+svg('<path d="M15 5l-7 7 7 7"/>')+svg('<path d="M9 5l7 7-7 7" opacity=".56"/>')+'</div><div class="url">'+svg('<rect x="5" y="10" width="14" height="11" rx="2.4" fill="currentColor" stroke="none"/><path d="M8 11V7a4 4 0 0 1 8 0v4" stroke-width="2.2"/>',22,22)+'umbrel.local'+svg('<path d="M18 7a8.3 8.3 0 1 0 2 7M18 2v5h-5"/>',22,22)+'</div><div class="right">'+svg('<path d="M8 8H5a1 1 0 0 0-1 1v11a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1V9a1 1 0 0 0-1-1h-3M12 14V2m-4 4 4-4 4 4"/>')+svg('<path d="M4 12h16M12 4v16"/>')+svg('<rect x="7.5" y="2.5" width="14" height="14" rx="3"/><path d="M4.6 7.5q-2.1.1-2.1 3v8q0 3 3 3h8q3 0 3-2.1"/>')+'</div></div>'
const styles=`
*{box-sizing:border-box}
@font-face{font-family:WX;src:url("${uri(src+'fonts/google-sans-flex.woff2','font/woff2')}") format("woff2");font-weight:400 800}
body{margin:0;width:2160px;height:1350px;overflow:hidden;background:#f2f2f2;color:#2a2722;font-family:WX}
.brand,h1{font-variation-settings:"opsz" 144;line-height:1.01}
.brand{position:absolute;top:31px;width:100%;display:flex;align-items:center;justify-content:center;gap:.32em;font-size:43px;font-weight:760;letter-spacing:-.01em}
.brand img{width:1.52em;height:1.52em}.brand span span{margin-left:-.04em}
h1{position:absolute;top:119px;left:0;width:100%;text-align:center;white-space:nowrap;margin:0;font-weight:710;font-size:130px;letter-spacing:-.012em}
h1 span{position:relative}
.underline{position:absolute;bottom:.011em;left:0;transform:rotate(-1deg);width:100%;height:.18em;fill:#e62e1e;stroke:none}
.paper{position:absolute;top:516px;width:1060px;padding:48px 46px 41px;border-radius:88px;background:var(--back);color:var(--hue);box-shadow:0 6px 6px #28180604,0 30px 60px -16px #3428110d}
.paper b{display:block;font:74px/1 'Noto Color Emoji';margin:0 0 41px 30px}
.paper.a{left:73px;transform:rotate(-9deg)}
.paper.b{right:73px;transform:rotate(9deg)}
.item{height:150px;display:flex;align-items:center;justify-content:space-between;border-radius:42px;background:#ffffffdf;padding:0 38px;margin-top:8px}
.item i{width:68px;height:68px;background:var(--hue);border-radius:20px;display:grid;place-items:center}
.item i.red{background:#ff414c}
.item em{display:flex;justify-content:center;width:70px;height:100%}
.item em svg{align-self:center}.item em svg[width="86"]{align-self:flex-start;flex-shrink:0}
.frame{position:absolute;left:224px;top:462px;width:1710px;height:888px;background:#f2f2f2;border:2px solid #b9b8b6;border-bottom:none;overflow:hidden;border-radius:38px 38px 0 0;box-shadow:0 3px 4px #2c201116,0 18px 36px -6px #2c201117,0 34px 90px -24px #34281126}
.toolbar{height:78px;background:linear-gradient(#fff,#f8f8f7);color:#696662;display:flex;align-items:center;justify-content:center;border-bottom:1px solid #d5d4d2;box-shadow:inset 0 2px 0 #ffffffc0;position:relative}
.left,.right,.url,.dots{display:flex;align-items:center}
.left,.right{position:absolute;gap:26px}.left{left:30px}.right{right:32px;gap:32px}
.dots{gap:12px;margin-right:20px}.dots i{display:block;width:19px;height:19px;border-radius:100%;background:#ff6259;box-shadow:inset 0 0 0 1px #0001}
.dots i:nth-child(2){background:#ffbd42}.dots i:nth-child(3){background:#29c741}
.url{position:relative;justify-content:center;gap:6px;border-radius:15px;height:48px;background:#ececeb;width:758px;font:500 24px/1 WX;color:#484642}
.url svg{color:#76736e}.url svg:last-child{position:absolute;right:16px}
.capture{width:100%;height:808px;display:block;object-fit:cover;object-position:center top}
`
const slides=[
 ['three-1440','A *home* for all','your shared lists.','🏡','#cbd1dd','#e5e9ef','#c6e8d9','#e7f0ec',2,-1],
 ['today','See what’s due *today*','across all your lists.','📆','#ded3ee','#ede8f3','#ffdbb0','#faf0e4',0,1],
 ['detail-1140','Plan a ride *together*,','down to the picnic.','🚲','#bddcec','#e4eff4','#d6d1ed','#ece9f4',1,0]
]
async function render(){
 fs.mkdirSync(out,{recursive:true})
 const browser=await chromium.launch({args:['--no-sandbox','--disable-background-networking']})
 try {
 const context=await browser.newContext({viewport:{width:2160,height:1350},deviceScaleFactor:1,offline:true})
 const page=await context.newPage()
 await page.route('**/*',r=>r.abort())
 const thumbs=[]
 for(const [index,[name,title,subtitle,emoji,la,lb,ra,rb,a,b]] of slides.entries()){
   const x=(title+'<br>'+subtitle).replace(/\*([^*]*)\*/,(_,t)=>'<span>'+t+underline+'</span>')
   const html='<!doctype html><meta charset="utf-8"><style>'+styles+'</style><div class="brand"><img src="'+uri(src+'icon.svg','image/svg+xml')+'"><span>W<span>x</span>nderlist</span></div><h1>'+x+'</h1>'+deck('a',4,la,lb,a,emoji)+deck('b',4,ra,rb,b,'')+'<section class="frame">'+toolbar+'<img class="capture" src="'+uri((process.env.CAPS||'screens')+'/'+name+'.png')+'"></section>'
   await page.setContent(html)
   const check=await page.evaluate(async()=>{
     await document.fonts.ready
     await Promise.all([...document.images].map(x=>x.decode()))
     let h=document.querySelector('h1'),r=document.querySelector('.frame').getBoundingClientRect()
     return {fonts:[...document.fonts].map(f=>[f.family,f.status]),title:h.innerText,box:[r.left,r.top,r.width,r.height,r.bottom],url:document.querySelector('.url').innerText}
   })
   if(check.fonts[0][1]!=='loaded'||check.box.join(',')!=='224,462,1710,888,1350'||check.url!=='umbrel.local'||!check.title.endsWith('.')||check.title.split(/\s+/).length<7)throw Error(JSON.stringify(check))
   console.log(index+1,check)
   let png=await page.screenshot({type:'png'})
   let file=out+(index+1)+'.webp'
   await sharp(png).webp({quality:96,effort:6,smartSubsample:true}).toFile(file)
   let data=await sharp(file).removeAlpha().raw().toBuffer()
   const p=(x,y)=>data[(y*2160+x)*3]
   console.log([460,461,462,463,464].map(y=>p(1050,y)), [223,224,225,226,1931,1932,1933,1934].map(x=>p(x,1349)))
   thumbs.push({input:await sharp(file).resize(1296,810).png().toBuffer(),top:index*830,left:0})
 }
 await sharp({create:{width:1296,height:2470,channels:3,background:'#fff'}}).composite(thumbs).jpeg({quality:95,chromaSubsampling:'4:4:4'}).toFile('Wxnderlist-Galerie.jpg')
 await sharp('src/server/priv/static/icon-maskable-512.png').extract({left:57,top:57,width:398,height:398}).resize(256).removeAlpha().png({compressionLevel:9}).toFile(out+'logo.png')
 } finally{await browser.close()}
}
render().catch(e=>{console.error(e);process.exit(1)})
