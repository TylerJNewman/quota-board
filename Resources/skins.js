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
function dial(left){
  const angle=(left-50)*2.1
  return '<svg class="dial" aria-hidden="true" viewBox="-124 -117 248 157"><g>'+scale+'</g>'+
    '<path fill="#ff5426" stroke="none" transform="rotate('+angle+')" d="M-1.3 -84H1.3L4 10H-4Z"/>'+
    '<circle r="11" fill="#141416" stroke="#080809" stroke-width="3"/><circle r="8" fill="#272729" stroke="#444446" stroke-width="1"/></svg>'
}
