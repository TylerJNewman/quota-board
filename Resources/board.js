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
const loading = () => {
  $('refresh').disabled = true
  $('status').textContent = 'Checking accounts…'
}
function receive(data,message,demo){
  errorMessage=message
  const colors=['#64dcb3','#88baff','#b79aff','#efb57c']
  accounts=data.map((row,i)=>({
    provider:safe(row.provider),
    name:safe(row.name),
    mark:safe(row.provider.slice(0,2).toUpperCase()),
    color:colors[i%colors.length]
  }))
  reports=data.map((row,i)=>row.windows.map(w=>({
    ...accounts[i], title:safe(w.title), left:Math.round((100-w.used)*100)/100, time:Date.parse(w.reset)
  })))
  const count=reports.filter(list=>list.length).length
  $('refresh').disabled=false
  $('status').textContent=(demo?'Demo  ·  ':'')+(message?'Setup needed':count+' of '+accounts.length+' reporting')+'  ·  Checked '+clock.format(Date.now())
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
  if(!document.hidden&&times.length){
    const delay=Math.min(...times.map(w=>(w.time-now)%60000||60000))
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
function pct(w){
  return '<strong class="'+(w.left===0?'zero':'')+'">'+w.left+'<small>%</small></strong>'
}
function bar(w){
  return '<div class="track"><div style="width:'+w.left+'%;background:'+w.color+'"></div></div>'
}
function label(a){
  return '<div class="identity"><span aria-hidden="true" class="mark" style="color:'+a.color+'">'+a.mark+'</span><h2>'+a.provider+' <span>'+a.name+'</span></h2></div>'
}
const unavailable = '<div class="error">Quota unavailable</div>'
function tile(a,i,now){
  const list=reports?.[i]
  const body=!list?'Checking…':!list.length?unavailable:list.map(w=>
    '<section><div class="line"><b>'+w.title+'</b>'+pct(w)+'</div>'+(list.length===1 && skinName()==='corsa'?dial(w.left):bar(w))+
    resetLine(w.time,now)+'</section>').join('')
  return '<article>'+label(a)+'<div class="meters n'+list?.length+'">'+body+'</div></article>'
}
function upcoming(now=Date.now()){
  return (reports??[]).flat().filter(w=>w.time>now).sort((a,b)=>a.time-b.time)
}
function nextTile(now){
  const next=upcoming(now)[0]
  const icon='<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/></svg>'
  const details=next?
    '<div class="duration">'+countdown(next.time,now)+'</div><b>'+next.provider+(next.name?' · '+next.name:'')+'</b><div class="stamp">'+next.title+'</div><div class="deadline">'+when(next.time,now)+'</div>':
    reports?'No upcoming times reported':'Checking…'
  return '<article class="next"><div class="identity">'+icon+'<h2>Next reset</h2></div><div class="focus">'+details+'</div></article>'
}
function tiles(now){
  return '<div class="tiles '+(accounts.length<=2?'few':accounts.length>5?'many':'')+'">'+accounts.map((a,i)=>tile(a,i,now)).join('')+nextTile(now)+'</div>'
}
function compare(now){
  return '<div class="comparison">'+accounts.map((a,i)=>'<article>'+label(a)+'<div class="limits">'+
    (!reports?'Checking…':!reports[i].length?unavailable:reports[i].map(w=>'<section><b>'+w.title+'</b>'+pct(w)+bar(w)+'<div class="stamp">'+when(w.time,now)+'</div></section>').join(''))+'</div></article>').join('')+'</div>'
}
function agenda(now){
  const sorted=upcoming(now)
  const others=reports?.flat().filter(w=>!(w.time>now))??[]
  const missing=accounts.filter((_,i)=>reports&&!reports[i].length)
  return '<div class="agenda"><div class="row headings"><span>Time to reset</span><span>Account</span><span>Allowance</span><span>Remaining</span><span>Reset time</span></div>'+
  [...sorted,...others].map(w=>'<div class="row"><b>'+(w.time>now?countdown(w.time,now):'Unknown')+'</b>'+label(w)+'<span>'+w.title+'</span>'+pct(w)+'<span>'+when(w.time,now)+'</span></div>').join('')+
  missing.map(a=>'<div class="row"><b>Unknown</b>'+label(a)+unavailable+'</div>').join('')+(!reports?'Checking…':'')+'</div>'
}
const variants=[tiles,compare,agenda]
$('refresh').onclick=()=>window.webkit.messageHandlers.action.postMessage('refresh')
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
