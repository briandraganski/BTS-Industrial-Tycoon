let root,box,timer,pending,version=0
function add(p,tag,text,click){
  const e=document.createElement(tag)
  e.textContent=text
  if(click)e.onclick=click
  p.appendChild(e)
  return e
}
function clear(){
  version++
  root?.remove()
  root=box=null
  pending=false
}
function send(cmd,k=0){
  const api=window.bngApi||window.beamng
  if(pending||!api?.engineLua)return
  const token=version
  pending=true
  api.engineLua("tycoonjobs_main and tycoonjobs_main.menu('"+cmd+"',"+Number(k)+") or false",d=>{
    if(token!==version)return
    pending=false
    if(!d){clear();return}
    if(cmd==='check'){
      root=add(document.body,'div','')
      root.id='tycoonjobs'
      const css=add(root,'link','')
      css.rel='stylesheet'
      css.href='/ui/ui-vue/mods/tycoonjobs/jobs.css'
      add(root,'button','Freight Jobs  >',()=>send('open'))
      return
    }
    box?.remove()
    box=add(root,'section','')
    const p=add(box,'article','')
    const close=()=>{box.remove();box=null}
    add(p,'button','Close',close).className='exit'
    const cash=Number.isFinite(d.cash)?(d.cash/100).toLocaleString('en-US',{style:'currency',currency:'USD'}):'Offline'
    add(p,'small','INDUSTRIAL TYCOON   /   '+cash)
    add(p,'h2',d.run?'Active delivery':d.location||'Choose a pickup')
    if(d.rank){
      add(p,'b','Level '+d.level+'  /  '+d.rank+'  /  '+d.xp+' XP')
      add(p,'p',d.completed+' delivered'+(d.nextXP?'   |   Pickup freight in '+(d.nextXP-d.xp)+' XP':'   |   Pickup freight unlocked'))
    }
    if(d.info)add(p,'strong',d.info)
    if(d.run){
      add(p,'h3',d.run)
      add(p,'p',d.step)
      add(p,'button','Show route',()=>send('gps'))
      if(d.failed)add(p,'button','Retry payment',()=>send('retry'))
      else{
        const b=add(p,'button','Cancel job',()=>{
          b.textContent='Confirm cancellation'
          b.onclick=()=>send('cancel')
        })
      }
      add(p,'p','Resume to drive. Finish before changing maps. Active jobs end on exit.')
    }else{
      add(p,'p',d.location?'Select a run to load cargo. GPS will guide you to the drop-off.':'Follow GPS, park in the orange circle and reopen Freight Jobs.')
      for(const r of Object.values(d.rows||{})){
        const b=add(p,'button','',()=>send(r.kind?'take':'route',r.key))
        b.className='offer'
        add(b,'span',r.kind?r.kind+'  /  '+r.cargo+'  >  '+r.to:r.to)
        add(b,'b',r.kind?'$'+r.pay+'  /  '+r.xp+' XP':'GPS')
      }
      add(p,'button','Refresh',()=>send('open'))
    }
  })
}
export function onLoad(){
  window.__tycoonJobsOff?.()
  window.__tycoonJobsOff=onUnload
  timer=setInterval(()=>{
    if(window.vueRouter?.currentRoute?.value?.name==='pause'){
      if(!root)send('check')
    }else if(root||pending)clear()
  },550)
}
export function onUnload(){
  clearInterval(timer)
  clear()
  if(window.__tycoonJobsOff===onUnload)delete window.__tycoonJobsOff
}
