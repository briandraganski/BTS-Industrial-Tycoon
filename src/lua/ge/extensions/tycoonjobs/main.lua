local M={}
local function profile(kind) return btsindustrial_garage.profilePath(kind) end
local destinations={
  {'industrial2','Factory','Parts order','Machine components'},
  {'port','Port','Customs papers','Crated tools'},
  {'docks','Docks','Shipping labels','Marine supplies'},
  {'tankfarm','Tank farm','Safety kits','Pump equipment'},
  {'containerland','Container yard','Scanner kits','Packing supplies'}
}
local tiers={
  {xp=0,name='Parcel courier',rate=0.20,base=80,reward=10},
  {xp=30,name='Pickup freight',rate=0.36,base=160,reward=15}
}
local stops,job,last,elapsed={},nil,nil,0
local function active()
  return btsindustrial_garage and btsindustrial_garage.enabled()
    and not (gameplay_missions_missionManager and gameplay_missions_missionManager.getForegroundMissionId())
end
local function read()
  local a=jsonReadFile(profile('Account'))
  if a and a.schema==1 and type(a.ledger)=='table' and type(a.balanceCents)=='number'
    and type(a.xp)=='number' and type(a.deliveries)=='number' then return a end
end
local function level(xp)
  for n=#tiers,1,-1 do if xp>=tiers[n].xp then return n end end
  return 1
end
local function sites()
  if #stops>0 then return stops end
  local h=jsonReadFile(profile('Home'))
  if not h or not h.position then return stops end
  local p=h.position
  stops[1]={name='Industrial HQ',p=vec3(p.x,p.y,p.z),goods={'Office supplies','Warehouse stock'}}
  for _,spec in ipairs(destinations) do
    local obj=scenetree.findObject('spawn_'..spec[1])
    if obj then
      local pos=obj:getPosition()
      local clear=true
      for _,s in ipairs(stops) do if pos:distance(s.p)<65 then clear=false end end
      if clear then
        stops[#stops+1]={name=spec[2],p=pos,goods={spec[3],spec[4]},id=spec[1]}
      end
    end
  end
  return stops
end
local function nearby(v)
  if not v or v:getVelocity():length()>0.5 then return end
  for i,s in ipairs(sites()) do
    if v:getPosition():distance(s.p)<=(i==1 and 30 or 16) then return i end
  end
end
local function route(p)
  core_groundMarkers.setPath(p and {p} or nil,{clearPathOnReachingTarget=false})
end
local function offers(i,a)
  local rows={}
  for k=1,level(a.xp) do
    local tier=tiers[k]
    for j,s in ipairs(stops) do
      if j~=i then
        local amount=math.floor(tier.base+tier.rate*stops[i].p:distance(s.p))
        rows[#rows+1]={key=i*1000+k*100+j,to=s.name,dest=j,pay=amount,xp=tier.reward,
          cargo=stops[i].goods[k],kind=k==1 and 'Parcel' or 'Pickup'}
      end
    end
  end
  return rows
end
local function pay()
  local a=read()
  if not a then return false end
  for _,tx in ipairs(a.ledger) do if tx.job==job.uid then return true end end
  a.balanceCents=a.balanceCents+job.pay*100
  a.xp=a.xp+job.xp
  a.deliveries=a.deliveries+1
  a.ledger[#a.ledger+1]={job=job.uid,label=job.cargo..' to '..job.to,amountCents=job.pay*100,xp=job.xp}
  local account=profile('Account')
  local tmp=account..'.tmp'
  if not jsonWriteFile(tmp,a,true) then return false end
  local check=jsonReadFile(tmp)
  if not check or check.balanceCents~=a.balanceCents or check.xp~=a.xp or not check.ledger
    or not check.ledger[#check.ledger] or check.ledger[#check.ledger].job~=job.uid then return false end
  return FS:renameFile(tmp,account)==0
end
function M.busy() return job~=nil end
local function complete()
  if not job or job.failed then return end
  local v=getPlayerVehicle(0)
  if not v or v:getID()~=job.truck or not btsindustrial_garage.ownsCurrent(v) or nearby(v)~=job.dest then return end
  job.failed=true
  if not pay() then
    ui_message('Payment pending. Open Freight Jobs to retry.',6,'tycoon')
    return
  end
  last=string.format('%s delivered  |  +$%d  |  +%d XP',job.cargo,job.pay,job.xp)
  job=nil
  route(nil)
  ui_message(last,7,'tycoon')
end
function M.menu(cmd,key)
  if not active() then return false end
  if cmd=='check' then return true end
  local a=read()
  if not a then return {info='Account unavailable. No changes made.'} end
  local v=getPlayerVehicle(0)
  local i=nearby(v)
  local msg
  local owned=btsindustrial_garage.ownsCurrent(v)
  if job then
    if cmd=='cancel' and not job.failed then job=nil last='Canceled without penalty.' route(nil)
    elseif cmd=='gps' then route(stops[job.dest].p)
    elseif cmd=='retry' and job.failed then job.failed=false complete() a=read() or a end
  elseif cmd=='route' and sites()[key] then
    route(stops[key].p)
    msg='GPS set to '..stops[key].name
  elseif cmd=='take' and owned and i then
    for _,r in ipairs(offers(i,a)) do
      if r.key==key then
        job=r
        job.truck=v:getID()
        job.uid=table.concat({'industrial',a.deliveries+1,os.time(),key},'-')
        last=nil
        route(stops[r.dest].p)
        break
      end
    end
    if not job then msg='Stop or offer changed. Pick a run again.' end
  end
  local n=level(a.xp)
  local d={level=n,rank=tiers[n].name,xp=a.xp,nextXP=tiers[n+1] and tiers[n+1].xp,
    cash=a.balanceCents,completed=a.deliveries,rows={},info=msg or last}
  if job then
    d.run=job.cargo..' to '..job.to
    d.step=string.format('Stop in the orange zone for $%d and %d XP.',job.pay,job.xp)
    d.failed=job.failed
  elseif not owned then
    d.info='Spawn an owned vehicle at Industrial HQ to begin.'
  elseif i then
    d.location=stops[i].name
    d.rows=offers(i,a)
  else
    for j,s in ipairs(sites()) do d.rows[j]={key=j,to=s.name} end
  end
  return d
end
function M.onUpdate(dt)
  if not active() then return end
  local v=getPlayerVehicle(0)
  if not v then return end
  for i,s in ipairs(sites()) do
    if (not job or i==job.dest) and v:getPosition():distance(s.p)<120 and debugDrawer then
      debugDrawer:drawCylinder(s.p,s.p+vec3(0,0,4),0.3,ColorF(1,0.52,0.08,0.85))
      debugDrawer:drawCylinder(s.p-vec3(0,0,1),s.p+vec3(0,0,0.2),i==1 and 30 or 16,ColorF(1,0.46,0.04,0.12))
    end
  end
  elapsed=elapsed+dt
  if elapsed>=0.4 then elapsed=0 complete() end
end
function M.onGetRawPoiListForLevel(map,items)
  if map:lower()~='industrial' or not active() then return end
  local img='/levels/Industrial/Industrial_preview.jpg'
  for _,s in ipairs(sites()) do
    if s.id then
      items[#items+1]={id='tycoon_'..s.id,data={type='tycoonDepot'},markerInfo={bigmapMarker={
        pos=s.p,name=s.name..' - Freight',description='Stop here and open Pause > Freight Jobs.',
        icon='poi_delivery_round',cardIcon='boxTruckFast',cluster=false,thumbnail=img,previews={img}}}}
    end
  end
end
function M.onClientEndMission() stops,job,last,elapsed={},nil,nil,0 end
function M.onClientPostStartMission() stops={} end
return M
