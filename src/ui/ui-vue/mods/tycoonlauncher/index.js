let root, timer, panel, trigger, pending=false
function add(parent,tag,text,handler){
  const el=document.createElement(tag)
  el.textContent=text
  if(handler)el.onclick=handler
  parent.appendChild(el)
  return el
}
function close(){
  panel?.remove()
  panel=null
  trigger?.focus()
}
function clear(){
  root?.remove()
  root=panel=trigger=null
  pending=false
}
function page(title){
  panel?.remove()
  panel=add(root,'section','')
  const box=add(panel,'article','')
  add(box,'small','INDUSTRIAL SITE   /   BUSINESS MANAGEMENT')
  add(box,'h1',title)
  return box
}
function money(n){
  return (n/100).toLocaleString('en-US',{style:'currency',currency:'USD'})
}
function request(action,slot=0){
  if(pending)return
  pending=true
  const box=page(action==='list'?'Industrial Tycoon':'Starting business…')
  const msg=add(box,'p','Loading…')
  const api=window.bngApi||window.beamng
  function done(data){
    if(!panel||panel!==box.parentNode)return
    pending=false
    if(data?.started){
      msg.textContent='Loading Industrial Site…'
      add(box,'button','Back to Main Menu',close)
      return
    }
    if(!data||data.error){
      msg.textContent=data?.error||'Business data unavailable. Try again.'
      add(box,'button','Back',close)
      return
    }
    menu(data)
  }
  if(!api?.engineLua)return done(false)
  api.engineLua("btsindustrial_garage and btsindustrial_garage.launcher('"+action+"',"+Number(slot)+") or false",done)
}
function menu(data){
  const rows=Object.values(data.companies||{})
  const box=page('Industrial Tycoon')
  if(!rows.length)add(box,'p','Start a freight business with $5,000 and a Gavril D15.')
  for(const row of rows){
    const card=add(box,'div','')
    add(card,'strong','Business '+row.slot)
    if(row.invalid){add(card,'p','Save unavailable. This slot is protected.');continue}
    add(card,'p',money(row.balance)+'   /   '+row.xp+' XP   /   '+(row.hq?'HQ established':'Default HQ'))
    add(card,'button','Continue Business',()=>request('continue',row.slot)).className='primary'
    add(card,'button','Company Statistics',()=>{
      const stats=page('Business '+row.slot)
      add(stats,'strong',money(row.balance))
      add(stats,'p','Completed deliveries: '+row.deliveries+'   /   XP: '+row.xp)
      const cars=Object.values(row.cars||{})
      add(stats,'small','OWNED VEHICLES   /   '+cars.length)
      for(const car of cars)add(stats,'p',car)
      add(stats,'button','Back',()=>menu(data))
    })
  }
  if(data.free)add(box,'button','New Business',()=>{
    const create=page('New Business')
    add(create,'p','Start Business '+data.free+' with $5,000 and a D15. Existing businesses stay saved.')
    add(create,'p','Start in your D15 at Industrial HQ. Open Pause to select Freight Jobs.')
    add(create,'button','Start Business',()=>request('new',data.free)).className='primary'
    add(create,'button','Back',()=>menu(data))
  })
  else add(box,'p','All three business slots are in use.')
  add(box,'button','Back to Main Menu',close)
}
function tick(){
  if(window.vueRouter?.currentRoute?.value?.name!=='menu'){
    if(root)clear()
    return
  }
  if(root)return
  root=add(document.body,'div','')
  root.id='btsTycoon'
  const link=add(root,'link','')
  link.rel='stylesheet'
  link.href='/ui/ui-vue/mods/tycoonlauncher/launcher.css'
  trigger=add(root,'button','Industrial Tycoon',()=>request('list'))
}
export function onLoad(){
  window.__industrialLauncherOff?.()
  window.__industrialLauncherOff=onUnload
  timer=setInterval(tick,350)
}
export function onUnload(){
  clearInterval(timer)
  clear()
  if(window.__industrialLauncherOff===onUnload)delete window.__industrialLauncherOff
}
