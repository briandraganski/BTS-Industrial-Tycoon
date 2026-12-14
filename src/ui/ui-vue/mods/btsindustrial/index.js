let notice,root,panel,timer,pending,version=0
function clear(){
  version++
  root?.remove()
  root=panel=null
  pending=false
}
function add(parent,tag,text,click){
  const e=document.createElement(tag)
  e.textContent=text
  if(click)e.onclick=click
  parent.appendChild(e)
  return e
}
function send(action,id=0){
  const api=window.bngApi||window.beamng
  if(pending||!api?.engineLua)return
  pending=true
  const token=version
  api.engineLua("btsindustrial_garage and btsindustrial_garage.menu('"+action+"',"+Number(id)+") or false",d=>{
    if(token!==version)return
    pending=false
    if(!d){clear();return}
    const funds=Number.isFinite(d.balanceCents)?(d.balanceCents/100).toLocaleString('en-US',{style:'currency',currency:'USD'}):'Unavailable'
    if(action==='travel'||action==='locate'){
      notice.textContent=d.message||'Travel unavailable.'
      if(d.saved)notice.parentNode.querySelector('button').remove()
      return
    }
    if(action==='check'){
      root=add(document.body,'div','')
      root.id='tycoonhq'
      const link=add(root,'link','')
      link.rel='stylesheet'
      link.href='/ui/ui-vue/mods/btsindustrial/garage.css'
      const dock=add(root,'aside','')
      add(dock,'small','INDUSTRIAL TYCOON ACCOUNT')
      add(dock,'b',funds)
      if(d.setup){
        notice=add(dock,'output','Park on flat ground facing your preferred spawn direction. Leave 8 m clear to the east.')
        const set=add(dock,'button','Set HQ Here',()=>{
          set.textContent='Confirm this location'
          set.onclick=()=>send('locate',d.player||0)
        })
        return
      }
      add(dock,'button','Quick Travel to Industrial HQ',()=>send('travel',d.player||0))
      add(dock,'button','Industrial HQ Computer  >',()=>send('status'))
      notice=add(dock,'output','')
      return
    }
    panel?.remove()
    panel=add(root,'section','')
    const box=add(panel,'article','')
    const close=()=>{panel.remove();panel=null}
    add(box,'button','Close',close).className='exit'
    add(box,'small','INDUSTRIAL TYCOON   /   HOME GARAGE')
    add(box,'h2','Home garage')
    add(box,'div','Industrial account').appendChild(Object.assign(document.createElement('strong'),{textContent:funds}))
    if(d.message)add(box,'strong',d.message)
    const btn=(label,cmd,id,confirm)=>{
      const b=add(box,'button',label,()=> {
        if(confirm){b.textContent=confirm;b.onclick=()=>send(cmd,id)}
        else send(cmd,id)
      })
      return b
    }
    if(!d.near){
      add(box,'p','Garage access within 65 m. Distance: '+(d.distance??'?')+' m')
      btn('Route to Industrial HQ','gps')
     }else if(d.id&&!d.managed){
      add(box,'p','Only vehicles retrieved from Industrial HQ can be managed here.')
    }else if(d.id){
      add(box,'h3','Current vehicle  /  '+d.model)
      btn('Save build','save',d.id)
      btn('Store','store',d.id,'Confirm store and exit')
      btn('Repair free','repair',d.id,'Confirm full reset')
      btn('Move to bay','bay',d.id,'Confirm move and reset')
      add(box,'p','Save keeps the vehicle outside. Store saves the build and removes the vehicle. Damage and fuel levels are not saved.')
    }else add(box,'p','On foot. Stand at least 7 m from the bay to spawn.')
    const cars=Object.values(d.cars||{})
    add(box,'h3','Vehicle storage  /  '+cars.length)
    if(!cars.length)add(box,'p','No owned vehicles found. Check the Industrial account and garage files.')
    for(const car of cars){
      const owned=d.starter?.slot===car.slot && d.starter.model===car.model
      const row=add(box,'div','#'+car.slot+'   '+(owned?'D15 (owned)':car.model)+'   /   '+car.updated)
      if(car.away)add(row,'small','OUT')
      else if(d.near)add(row,'button','Spawn',()=>send('spawn',car.slot))
    }
    btn('Refresh','status')
  })
}
function tick(){
  if(!['pause','pause.career'].includes(window.vueRouter?.currentRoute?.value?.name)){
    if(root||pending)clear()
  }else if(!root)send('check')
}
export function onLoad(){
  window.__tycoonCleanup?.()
  window.__tycoonCleanup=onUnload
  console.info('[BTSIndustrial] Computer UI ready')
  timer=setInterval(tick,650)
}
export function onUnload(){
  clearInterval(timer)
  clear()
  if(window.__tycoonCleanup===onUnload)delete window.__tycoonCleanup
}
