const skins=['modern','corsa','rams','rams-black']
const skinButton=document.getElementById('skin')
const skinName=()=>document.documentElement.dataset.skin
function changeSkin(name,save=true){
  if(!skins.includes(name))name='modern'
  document.documentElement.dataset.skin=name
  skinButton.querySelector('b').textContent=name==='rams-black'?'Rams Black':name[0].toUpperCase()+name.slice(1)
  if(save)window.webkit?.messageHandlers?.action?.postMessage(name)
  if(typeof paint==='function')paint()
}
function cycleSkin(){
  changeSkin(skins[(skins.indexOf(skinName())+1)%skins.length])
}
skinButton.onclick=cycleSkin
document.addEventListener('keydown',event=>{
  if(event.key.toLowerCase()==='s'&&!event.repeat&&!event.metaKey&&!event.ctrlKey&&!event.altKey)cycleSkin()
})
changeSkin(window.initialSkin,false)

const scale=Array.from({length:51},(_,i)=>{
  const angle=(i-25)*4.2
  const major=i%5===0
  const tick='<path transform="rotate('+angle+')" d="M0 -87v'+(major?14:7)+'" stroke-width="'+(major?3:1.5)+'"/>'
  if(!major)return tick
  const radians=angle*Math.PI/180
  return tick+'<text x="'+104*Math.sin(radians)+'" y="'+(5-104*Math.cos(radians))+'">'+i*2+'</text>'
}).join('')
const arc=(r,from,to)=>{
  const p=v=>{const a=(v-50)*2.1*Math.PI/180;return (Math.sin(a)*r).toFixed(1)+' '+(-Math.cos(a)*r).toFixed(1)}
  return 'M'+p(from)+'A'+r+' '+r+' 0 '+((to-from)*2.1>180?1:0)+' 1 '+p(to)
}
const dialBack='<path class="rim" d="'+arc(92.5,-1.8,101.8)+'"/><path class="well" d="'+arc(76,-1.5,101.5)+'"/><path class="reserve" d="'+arc(89,0,20)+'"/>'
const hub='<circle r="7.5" fill="#1a1a1d" stroke="#3e3e42" stroke-width="1"/><circle r="2.5" fill="#76767b" stroke="none"/>'
function dial(left){
  return '<svg class="dial" aria-hidden="true" viewBox="-124 -117 248 157">'+dialBack+'<g>'+scale+'</g>'+
    needle({left},84,'week')+hub+'</svg>'
}
