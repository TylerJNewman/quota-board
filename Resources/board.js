let accounts=[]
let current=0
let errorMessage=''
const $ = id => document.getElementById(id)
const clock = new Intl.DateTimeFormat('en-US',{hour:'numeric',minute:'2-digit'})
const date = new Intl.DateTimeFormat('en-US',{month:'short',day:'numeric'})
const zone = new Intl.DateTimeFormat('en-US',{timeZoneName:'short'}).formatToParts().find(v=>v.type==='timeZoneName').value
$('zone').textContent = 'Local time · '+zone
const safe = text => text.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
let reports = null
let tick
const STALE_MS=10*60000
const lastSeen=new Map()
const asOf=list=>Math.min(...list.map(w=>w.at))
const isStale=(list,now)=>list.length>0&&now-asOf(list)>STALE_MS
const loading = () => {
  $('refresh').disabled = true
  $('status').textContent = 'Checking accounts…'
}
function receive(data,message,demo){
  const now=Date.now()
  const remembered=message&&!data.length&&lastSeen.size>0
  errorMessage=remembered?'':message
  const rows=remembered?[...lastSeen.values()].map(list=>({provider:list[0].rawProvider,name:list[0].rawName,windows:[]})):data
  const colors=['#64dcb3','#88baff','#b79aff','#efb57c']
  accounts=rows.map((row,i)=>({
    provider:safe(row.provider),
    name:safe(row.name),
    mark:safe(row.provider.slice(0,2).toUpperCase()),
    color:colors[i%colors.length]
  }))
  reports=rows.map((row,i)=>{
    const key=row.provider+'|'+row.name
    const fresh=row.windows.map(w=>({
      ...accounts[i], rawProvider:row.provider, rawName:row.name, title:safe(w.title),
      at:Number.isFinite(w.at)?w.at:now, left:Math.min(100,Math.max(0,Math.round((100-w.used)*100)/100)), time:Date.parse(w.reset)
    }))
    if(fresh.length&&!demo)lastSeen.set(key,fresh)
    return fresh.length?fresh:(lastSeen.get(key)??[]).map(w=>({...w,...accounts[i]}))
  })
  const live=reports.filter(list=>list.length&&!isStale(list,now)).length
  const stale=reports.filter(list=>isStale(list,now)).length
  $('refresh').disabled=false
  const missing=reports.filter(list=>!list.length).length
  const chip=(n,kind)=>n?'<span class="chip chip-'+kind+'"><i></i>'+n+' '+kind+'</span>':''
  const text=value=>'<span>'+safe(value)+'</span>'
  $('status').innerHTML=(demo?text('Demo'):'')+(message?text(remembered?message+'  ·  Showing last readings':'Setup needed'):'')+
    chip(live,'live')+chip(stale,'stale')+(message?'':chip(missing,'missing'))+text('Checked '+clock.format(now))
  paint()
}
function paint(){
  clearTimeout(tick)
  const now=Date.now()
  const stage=$('stage')
  if(errorMessage||!reports){
    stage.textContent=errorMessage||'Checking accounts…'
    return
  }
  stage.innerHTML=variants[current](now)
  const times=upcoming(now)
  if(!document.hidden&&reports.some(list=>list.length)){
    const delay=Math.min(60000,...times.map(w=>(w.time-now)%60000||60000))
    tick=setTimeout(paint,delay+20)
  }
}
function when(t,now){
  if(!Number.isFinite(t))return 'Reset time unavailable'
  if(t<=now)return 'Awaiting update'
  return date.format(t)+' · '+clock.format(t)
}
function countdown(t,now){
  const ms=t-now
  if(ms<=60000)return 'Under 1m'
  const days=ms>=86400000
  const total=days?Math.floor(ms/3600000):Math.ceil(ms/60000)
  const base=days?24:60
  const big=Math.floor(total/base)
  const small=total%base
  return [big?big+(days?'d':'h'):'',small?small+(days?'h':'m'):''].filter(Boolean).join(' ')
}
function resetLine(t,now){
  if(!(t>now))return '<div class="stamp">'+when(t,now)+'</div>'
  const duration=countdown(t,now)
  const text=duration==='Under 1m'?'Resets in under 1m':'Resets in '+duration
  return '<div class="stamp reset"><span>'+text+'</span><time datetime="'+new Date(t).toISOString()+'">'+when(t,now)+'</time></div>'
}
const fmt=v=>v>=.95?Math.min(Math.round(v),v<100?99:100):v>0?Math.max(.1,v).toFixed(1):0
function pct(w){
  return '<strong class="'+(w.left<=5?'zero':'')+'">'+fmt(w.left)+'<small>%</small></strong>'
}
function bar(w){
  return '<div class="track"><div style="width:'+w.left+'%;background:'+w.color+'"></div></div>'
}
function label(a,pill=''){
  return '<div class="identity"><span aria-hidden="true" class="mark'+(/^antigravity$/i.test(a.provider)?' mono':'')+'" style="color:'+a.color+'">'+a.mark+'</span><h2>'+a.provider+' <span>'+a.name+'</span></h2>'+pill+'</div>'
}
const unavailable = '<div class="missing"><span>No data from this account yet</span><button type="button" class="retry">Retry</button></div>'
function readAt(list,now){
  const at=asOf(list)
  return (new Date(at).toDateString()===new Date(now).toDateString()?'':date.format(at)+' ')+clock.format(at)
}
function staleNote(list,now,full){
  if(!isStale(list,now))return ''
  return '<div class="pill stale" title="Last successful read '+readAt(list,now)+'">Stale · '+countdown(now,asOf(list))+(full?' · as of '+readAt(list,now):'')+'</div>'
}
const staleClass=(list,now)=>list&&isStale(list,now)?' class="is-stale"':''
const family=w=>w.title.replace(/\s*(weekly|5-hour)\s*$/i,'').trim()
const isShort=w=>/5-hour\s*$/i.test(w.title)
const twinScale=Array.from({length:21},(_,i)=>{
  const a=(i*5-50)*2.1*Math.PI/180, major=i%10===0, r1=major?70:76
  const line='<line x1="'+(Math.sin(a)*r1).toFixed(1)+'" y1="'+(-Math.cos(a)*r1).toFixed(1)+'" x2="'+(Math.sin(a)*86).toFixed(1)+'" y2="'+(-Math.cos(a)*86).toFixed(1)+'" stroke="currentColor" stroke-width="'+(major?5:2.5)+'"/>'
  return line+(i%5===0?'<text x="'+(Math.sin(a)*104).toFixed(1)+'" y="'+(-Math.cos(a)*104+9).toFixed(1)+'">'+i*5+'</text>':'')
}).join('')
function ruler(week,short){
  const bind=[week,short].filter(Boolean).sort((a,b)=>a.left-b.left)[0]
  const side=week&&short&&Math.abs(week.left-short.left)<9?(week.left>=short.left&&short.left>8?' l':' r'):short?.left>92?' l':short?.left<8?' r':''
  return '<div class="ruler"><div class="ticks"></div><div class="groove"><i style="width:'+bind.left+'%"></i></div>'+
    (week?'<i class="cur week" style="left:'+week.left+'%">'+(short?'<em>W</em>':'')+'</i>':'')+
    (short?'<i class="cur short'+side+'" style="left:'+short.left+'%"><em>5h</em></i>':'')+
    '</div><div class="ruler-nums"><span>0</span><span>50</span><span>100</span></div>'
}
function needle(w,len,kind){
  if(!w)return ''
  return '<path class="needle '+kind+'" transform="rotate('+((w.left-50)*2.1).toFixed(1)+')" d="M-1.5 -'+len+'H1.5L3.4 0L2.2 '+(kind==='week'?8:6)+'H-2.2L-3.4 0Z"/>'
}
function pairs(list){
  const groups=new Map()
  for(const w of list){
    const kind=isShort(w)?'short':/weekly\s*$/i.test(w.title)?'week':null
    const g=groups.get(family(w))??{}
    if(!kind||g[kind])return null
    g[kind]=w;groups.set(family(w),g)
  }
  return groups
}
function pods(groups,now){
  return [...groups].map(([name,g])=>{
    const bind=[g.week,g.short].filter(Boolean).sort((a,b)=>a.left-b.left)[0]
    const which=bind===g.short?'5h':'Weekly'
    const dual=g.week&&g.short
    const legend=(w,kind,text)=>'<span class="'+(w?'':'none')+(dual&&w===bind?' binding':'')+'"><i class="'+kind+'"></i>'+text+(dual?' <b class="'+(w.left<=5?'zero':'')+'">'+fmt(w.left)+'%</b>':w?'':' —')+'</span>'
    const gauge=skinName()?.startsWith('rams')?ruler(g.week,g.short):'<svg class="dial twin" aria-hidden="true" viewBox="-112 -116 228 154">'+dialBack+'<g>'+twinScale+'</g>'+
      needle(g.week,84,'week')+needle(g.short,52,'short')+hub+'</svg>'
    return '<div class="pod'+(bind.left<=5?' out':'')+'">'+gauge+
      '<div class="pod-head"><b class="pod-name">'+(name||which)+'</b>'+pct(bind)+'</div>'+
      '<div class="legend">'+legend(g.week,'week','Weekly')+legend(g.short,'short','5h')+'</div>'+
      '<div class="stamp pod-reset"><span>'+(bind.time>now?(dual?which+' resets in ':'Resets in ')+countdown(bind.time,now):dual?which:'')+'</span><time>'+when(bind.time,now)+'</time></div></div>'
  }).join('')
}
function tile(a,i,now){
  const list=reports?.[i]
  const old=list?.length&&isStale(list,now)
  const open='<article class="'+(old?'is-stale':!list?'':!list.length?'is-missing':list.every(w=>w.left<=5)?'is-out':'')+'">'+
    label(a,old?staleNote(list,now):list&&!list.length?'<div class="pill">Never read</div>':'')
  const groups=list?.length>1&&pairs(list)
  if(groups)return open+'<div class="meters pods">'+pods(groups,now)+'</div></article>'
  const rams=skinName()?.startsWith('rams'), solo=list?.length===1
  const body=!list?'Checking…':!list.length?unavailable:list.map(w=>{
    const line='<div class="line"><b>'+w.title+(old&&solo?'<span class="asof">Checked '+readAt(list,now)+'</span>':'')+'</b>'+pct(w)+'</div>'
    return '<section'+(w.left<=5?' class="out"':'')+'>'+(solo&&rams?ruler(w)+line:line+(solo&&skinName()==='corsa'?dial(w.left):bar(w)))+resetLine(w.time,now)+'</section>'
  }).join('')
  return open+'<div class="meters n'+list?.length+'">'+body+'</div></article>'
}
function upcoming(now=Date.now()){
  return (reports??[]).flat().filter(w=>w.time>now).sort((a,b)=>a.time-b.time)
}
function nextTile(now){
  const soon=upcoming(now)
  const next=soon.find(w=>w.left<=5)??soon[0]
  const icon='<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/></svg>'
  const details=next?
    '<div class="duration">'+countdown(next.time,now)+'</div><b>'+next.provider+(next.name?' · '+next.name:'')+'</b><div class="stamp">'+next.title+'</div><div class="deadline">'+when(next.time,now)+'</div>'+(next.left<=5?'<div class="stamp blocked">'+(family(next)||next.provider)+' exhausted</div>':''):
    reports?'No upcoming times reported':'Checking…'
  const wide=3-accounts.length%3, medium=2-accounts.length%2
  const later=Math.max(wide,medium)>1?soon.filter(w=>w!==next&&(!isShort(w)||w.left<=5)).slice(0,4):[]
  const queue=later.length?'<div class="later"><h3>Also coming up</h3><ul>'+later.map(w=>
    '<li><b>'+countdown(w.time,now)+'</b><span>'+w.provider+(w.name?' · '+w.name:'')+'<small>'+w.title+'</small></span>'+pct(w)+'</li>').join('')+'</ul></div>':''
  return '<article class="next"'+(later.length?' style="--wide:'+wide+';--medium:'+medium+'"':'')+'><div class="identity">'+icon+'<h2>'+(next?.left<=5?'Next unlock':'Next reset')+'</h2></div><div class="next-body"><div class="focus">'+details+'</div>'+queue+'</div></article>'
}
function tiles(now){
  return '<div class="tiles '+(accounts.length<=2?'few':accounts.length>5?'many':'')+'">'+accounts.map((a,i)=>tile(a,i,now)).join('')+nextTile(now)+'</div>'
}
function compare(now){
  return '<div class="comparison">'+accounts.map((a,i)=>'<article'+staleClass(reports?.[i],now)+'>'+label(a)+(reports?staleNote(reports[i],now,true):'')+'<div class="limits">'+
    (!reports?'Checking…':!reports[i].length?unavailable:reports[i].map(w=>'<section><b>'+w.title+'</b>'+pct(w)+bar(w)+'<div class="stamp">'+when(w.time,now)+'</div></section>').join(''))+'</div></article>').join('')+'</div>'
}
function agenda(now){
  const sorted=upcoming(now)
  const others=reports?.flat().filter(w=>!(w.time>now))??[]
  const missing=accounts.filter((_,i)=>reports&&!reports[i].length)
  return '<div class="agenda"><div class="row headings"><span>Time to reset</span><span>Account</span><span>Allowance</span><span>Remaining</span><span>Reset time</span></div>'+
  [...sorted,...others].map(w=>'<div class="row'+(now-w.at>STALE_MS?' is-stale':'')+'"><b>'+(w.time>now?countdown(w.time,now):'Unknown')+'</b>'+label(w)+'<span>'+w.title+'</span>'+pct(w)+'<span>'+when(w.time,now)+'</span></div>').join('')+
  missing.map(a=>'<div class="row"><b>Unknown</b>'+label(a)+unavailable+'</div>').join('')+(!reports?'Checking…':'')+'</div>'
}
const variants=[tiles,compare,agenda]
$('refresh').onclick=()=>window.webkit.messageHandlers.action.postMessage('refresh')
$('stage').addEventListener('click',e=>{if(e.target.closest('.retry'))$('refresh').click()})
$('close').onclick=()=>window.webkit.messageHandlers.action.postMessage('close')
document.addEventListener('visibilitychange',paint)
const buttons=[...document.querySelectorAll('nav button')]
function select(view){
  current=view
  buttons.forEach((button,i)=>button.setAttribute('aria-pressed',String(i===current)))
  paint()
  $('stage').scrollTop=0
}
buttons.forEach((button,i)=>button.onclick=()=>select(i))
document.addEventListener('keydown',event=>{
  if(event.altKey||event.ctrlKey||event.metaKey||event.shiftKey)return
  if(['1','2','3'].includes(event.key))select(Number(event.key)-1)
  if(event.key==='ArrowLeft'||event.key==='ArrowRight'){
    event.preventDefault()
    select((current+(event.key==='ArrowLeft'?2:1))%3)
  }
})
