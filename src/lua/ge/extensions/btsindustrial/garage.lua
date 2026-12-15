local M={}
local session,pending=false,false
local launchWait=0
local homeFile,accountFile,file,home,bay
local function path(slot,kind)
  return '/settings/btsIndustrial'..(slot==1 and '' or tostring(slot))..kind..'.json'
end
function M.profilePath(kind)
  if kind=='Home' then return homeFile end
  if kind=='Account' then return accountFile end
end
local out={}
local function vec(a) return vec3(a.x,a.y,a.z) end

local function inIndustrial()
  return session and (getCurrentLevelIdentifier() or ''):lower()=='industrial' and not (career_career and career_career.isActive())
end
local function active() return bay and inIndustrial() end
local function read()
  if not FS:fileExists(file) then return {schema=1,cars={}} end
  local db=jsonReadFile(file)
  if db and db.schema==1 and type(db.cars)=='table' then return db end
end
local function here(v)
  return v and v:getPosition():distance(bay)<=65
end
local function live(i)
  return out[i] and getObjectByID(out[i])
end
local function slot(id)
  for i,x in pairs(out) do if x==id then return i end end
end
local function clearance(skip)
  for _,v in ipairs(getAllVehiclesByType()) do
    if v:getID()~=skip and v:getActive() and v:getJBeamFilename()~='unicycle' and v:getPosition():distance(bay)<12 then return false end
  end
  return true
end

-- Slots are permanent IDs. Never renumber them when changing the catalog.
local stock={
  {slot=2,name='D15 4WD',model='pickup',pc='d15_4wd_A',price=450000},
  {slot=3,name='H15 Vanster',model='van',pc='h15_ext_vanster',price=850000},
  {slot=4,name='MD70 Box Truck',model='md_series',pc='md_70_cargobox_facelift',price=2200000},
  {slot=5,name='T-Series T82',model='us_semi',pc='t82_base',price=4500000}
}
local function commit(a)
  local tmp=accountFile..'.dealer.tmp'
  a.dealerRevision=(a.dealerRevision or 0)+1
  if not jsonWriteFile(tmp,a,true) then return false end
  local check=jsonReadFile(tmp)
  if not check or check.dealerRevision~=a.dealerRevision or check.balanceCents~=a.balanceCents
    or not check.ledger or #check.ledger~=#a.ledger then return false end
  for _,item in ipairs(stock) do
    local key='slot'..item.slot
    local before=a.fleet[key]
    local after=check.fleet and check.fleet[key]
    if before then
      if not after or not after.config or before.model~=after.model or before.paid~=after.paid
        or before.stamp~=after.stamp then return false end
    elseif after then return false end
  end
  return FS:renameFile(tmp,accountFile)==0
end
local function resale(car) return math.floor(car.paid*7/10) end
local function trade(cmd,i)
  local a=jsonReadFile(accountFile)
  local item=type(i)=='number' and stock[i-1]
  if not item or item.slot~=i then return 'Choose a dealership vehicle.' end
  if not a or a.schema~=1 or type(a.balanceCents)~='number' or type(a.ledger)~='table' then
    return 'Account unavailable.'
  end
  a.fleet=a.fleet or {}
  local key='slot'..i
  local car=a.fleet[key]
  local amount,label
  if live(i) then return 'Store this vehicle before trading.' end
  if cmd=='buy' then
    if car then return 'Already owned.' end
    if a.balanceCents<item.price then return 'Insufficient funds.' end
    local config='vehicles/'..item.model..'/'..item.pc..'.pc'
    if not FS:fileExists('/'..config) then return 'Stock configuration unavailable.' end
    a.fleet[key]={model=item.model,config=config,paid=item.price,updated='Stock'}
    amount,label=-item.price,'Purchased '
  else
    if not car or car.model~=item.model then return 'Vehicle unavailable.' end
    amount,label=resale(car),'Sold '
    a.fleet[key]=nil
  end
  a.balanceCents=a.balanceCents+amount
  a.ledger[#a.ledger+1]={amountCents=amount,label=label..item.name}
  if not commit(a) then return 'Transaction failed. Account unchanged.' end
  return label..item.name..(cmd=='buy' and '. Ready in storage.' or '.')
end
local function save(v,db)
  local id=v:getID()
  local data=core_vehicle_manager.getVehicleData(id)
  if not data or not data.config then return nil end
  local c=deepcopy(data.config)
  if c.partsTree then
    c.parts=core_vehicle_partmgmt.partsTreeToPartsMap(c.partsTree)
    c.partsTree=nil
  end
  if not c.parts or not next(c.parts) then return nil end
  local i=slot(id) or #db.cars+1
  local stamp=tostring(os.time())..'-'..tostring(id)..'-'..tostring(i)..'-'..tostring(os.clock())
  local build={model=v:getJBeamFilename(),config=c,stamp=stamp,updated=os.date('%Y-%m-%d %H:%M')}
  if i~=1 then
    local a=jsonReadFile(accountFile)
    local key='slot'..i
    local car=a.fleet and a.fleet[key]
    if not car or car.model~=build.model then return nil end
    build.paid=car.paid
    a.fleet[key]=build
    return commit(a) and i or nil
  end
  db.cars[i]=build
  if FS:fileExists(file) then jsonWriteFile((file:gsub('%.json$','_previous.json')),jsonReadFile(file),true) end
  jsonWriteFile(file,db,true)
  local check=read()
  local car=check and check.cars[i]
  if not car or car.stamp~=stamp or not car.config or not car.config.parts or not next(car.config.parts) then return nil end
  out[i]=id
  return i
end
local permit
local function owned(i,db,a)
  a=a or jsonReadFile(accountFile)
  if not a or a.schema~=1 or not i then return end
  if i==1 then
    local car=db.cars[1]
    if car and a.starter and a.starter.slot==1 and a.starter.model==car.model then return car end
  else
    local car=a.fleet and a.fleet['slot'..i]
    local item=stock[i-1]
    if car and item and item.slot==i and car.model==item.model then return car end
  end
end
local function deploy(i,car)
  permit={config=deepcopy(car.config),pos=bay+vec3(0,0,0.2),
    rot=quatFromDir(vec(home.forward),vec(home.up)),autoEnterVehicle=true,cling=true}
  local ok,spawned=pcall(core_vehicles.spawnNewVehicle,car.model,permit)
  permit=nil
  if not ok then log('E','BTSIndustrial',tostring(spawned)) return false end
  if not spawned then return false end
  out[i]=spawned:getID()
  return true
end
local function act(cmd,i,db)
  local v=getPlayerVehicle(0)
  if cmd=='status' or cmd=='dealer' then return end
  if tycoonjobs_main and tycoonjobs_main.busy() and cmd~='gps' then
    return 'Finish or cancel your delivery first.'
  end
  if cmd=='gps' then core_groundMarkers.setPath({bay}) return 'Route set to Industrial HQ.' end
  if cmd=='travel' then
    if not v or v:getID()~=i then return 'Reopen Pause to update your vehicle.' end
    if v:getVelocity():length()>0.3 then return 'Stop before traveling.' end
    local walking=gameplay_walk.isWalking()
    local target=walking and (bay+vec3(8,0,0)) or bay
    if v:getPosition():distance(target)<3 then return 'Already at Industrial HQ.' end
    if not walking then
      for other in pairs(core_trailerRespawn.getVehicleTrain(i)) do
        if other~=i then return 'Detach the trailer first.' end
      end
      if not clearance(i) then return 'Spawn bay occupied. Clear the bay first.' end
    end
    spawn.safeTeleport(v,target,quatFromDir(vec(home.forward),vec(home.up)),false,nil,false,false,false)
    return 'Industrial HQ travel requested. Resume to continue.'
  end
  if not here(v) then return 'Return to Industrial HQ first.' end
  if v:getVelocity():length()>0.3 then return 'Stop first.' end
  local walking=gameplay_walk.isWalking()
  if cmd=='buy' or cmd=='sell' then return trade(cmd,i) end
  if cmd=='spawn' then
    local car=owned(i,db)
    if not car then return 'Only owned vehicles can be spawned.' end
    if live(i) then return 'Already out. Store it before spawning again.' end
    if not clearance() then return 'Move vehicles at least 12 m from the bay or store them.' end
    if walking and v:getPosition():distance(bay)<7 then return 'Walk at least 7 m away from the bay first.' end
    if not deploy(i,car) then return 'Spawn failed. Your build is still saved.' end
    return 'Spawned at Industrial HQ.'
  end
  if walking then return 'Enter a vehicle first.' end
  local id=v:getID()
  if i~=id then return 'Vehicle changed. Reopen the computer.' end
  for other in pairs(core_trailerRespawn.getVehicleTrain(id)) do
    if other~=id then return 'Detach the trailer first.' end
  end
  local n=slot(id)
  local car=n and owned(n,db)
  if not car or car.model~=v:getJBeamFilename() then return 'Use the vehicle retrieved from Industrial HQ.' end
  if cmd=='repair' then
    v:requestReset()
    v:resetBrokenFlexMesh()
    return 'Full reset requested. Resume to apply.'
  elseif cmd=='bay' then
    if not clearance(id) then return 'Spawn bay occupied.' end
    spawn.safeTeleport(v,bay,quatFromDir(vec(home.forward),vec(home.up)),nil,nil,nil,false,true)
    return 'Returned to the bay and reset.'
  elseif cmd=='save' or cmd=='store' then
    local n=save(v,db)
    if not n then return 'Save verification failed. Vehicle kept in the world.' end
    if cmd=='save' then return 'Saved build in slot '..n..'.' end
    local ok=gameplay_walk.setWalkingMode(true)
    if not ok or not gameplay_walk.isWalking() or getPlayerVehicle(0)==v then return 'Build saved. Could not exit, so the vehicle remains outside.' end
    out[n]=nil
    v:delete()
    return 'Stored in slot '..n..'. Walk 7 m clear to spawn.'
  end
end
function M.ownsCurrent(v)
  if not active() or not v then return false end
  local i=slot(v:getID())
  if not i then return false end
  local db=read()
  local car=db and owned(i,db)
  return car and car.model==v:getJBeamFilename()
end
function M.enabled() return active() end
local function menu(cmd,i)
  if not inIndustrial() then return false end
  if cmd=='check' then
    local a=jsonReadFile(accountFile)
    local player=getPlayerVehicle(0)
    return {balanceCents=a and a.schema==1 and a.balanceCents or nil,player=player and player:getID()}
  end
  local db=read()
  if not db then return {message='Garage data unreadable. No changes made.'} end
  local message=act(cmd,i,db)
  local v=getPlayerVehicle(0)
  local account=jsonReadFile(accountFile)
  local res={message=message,near=here(v),distance=v and math.floor(v:getPosition():distance(bay)),cars={}}
  if account and account.schema==1 and type(account.balanceCents)=='number' then
    res.balanceCents=account.balanceCents
    res.starter=account.starter
  end
  if v and not gameplay_walk.isWalking() then res.model=v:getJBeamFilename() res.id=v:getID() res.managed=slot(res.id)~=nil end
  db=read() or db
  res.catalog={}
  local function list(n,item)
    local car=owned(n,db,account)
    local away=live(n)~=nil
    if car then
      res.cars[#res.cars+1]={slot=n,model=car.model,name=item and item.name or 'D15 (starter)',updated=car.updated,away=away}
    end
    if item then
      res.catalog[#res.catalog+1]={slot=n,name=item.name,price=item.price,offer=car and resale(car),away=away}
    end
  end
  list(1)
  for _,item in ipairs(stock) do list(item.slot,item) end
  return res
end
function M.menu(cmd,i)
  local ok,data=pcall(menu,cmd,i)
  if ok then return data end
  log('E','BTSIndustrial',tostring(data))
  return {message='Garage action failed. Check BeamNG log.'}
end
function M.onGetRawPoiListForLevel(level,elements)
  if not active() or level:lower()~='industrial' then return end
  local img='/levels/Industrial/Industrial_preview.jpg'
  elements[#elements+1]={id='btsIndustrialHQ',data={type='garage'},markerInfo={bigmapMarker={
    name='Industrial HQ - Home Garage',pos=bay,icon='poi_garage_2_round',cluster=false,
    description='Stop within 65 m. Open Pause > Industrial HQ Computer.',thumbnail=img,previews={img}}}}
end
function M.onVehicleDestroyed(id) local i=slot(id) if i then out[i]=nil end end
-- Limit player spawning only in this Industrial freeroam session.
local starting,armed,filters=false,false,false
local patches={}
local function stopGuards()
  for _,p in ipairs(patches) do
    if p.owner[p.key]==p.fn then p.owner[p.key]=p.old end
  end
  patches={}
  if filters and core_input_actionFilter then
    core_input_actionFilter.addAction(0,'btsIndustrialOwnedOnly',false)
  end
  filters=false
end
local function restricted()
  return active() and freeroam_freeroam and freeroam_freeroam.state and freeroam_freeroam.state.freeroamActive
    and not (gameplay_missions_missionManager and gameplay_missions_missionManager.getForegroundMissionId())
    and not (core_multiseat and core_multiseat.isMultiseatActive())
end
local function guard(owner,key,allowed)
  if not owner or type(owner[key])~='function' then return end
  for _,p in ipairs(patches) do if p.owner==owner and p.key==key then return end end
  local old=owner[key]
  local function fn(...)
    if not restricted() or (allowed and allowed(...)) then return old(...) end
    ui_message('Industrial: use Industrial HQ Computer to retrieve your owned truck.',5,'btsindustrial')
    return false
  end
  patches[#patches+1]={owner=owner,key=key,old=old,fn=fn}
  owner[key]=fn
end
local function installGuards()
  if not filters and core_input_actionFilter then
    core_input_actionFilter.setGroup('btsIndustrialOwnedOnly',{'vehicle_selector'})
    core_input_actionFilter.addAction(0,'btsIndustrialOwnedOnly',true)
    filters=true
  end
  guard(core_vehicles,'openSelectorUI')
  guard(core_vehicles,'openSelectorUI_legcay')
  guard(core_vehicles,'cloneCurrent')
  guard(core_vehicles,'spawnDefault')
  guard(core_vehicles,'spawnNewVehicle',function(model,opt)
    return model=='unicycle' or (permit and opt==permit) or (type(opt)=='table' and opt.autoEnterVehicle==false)
  end)
  guard(core_vehicles,'replaceVehicle',function(model,opt,other)
    return model=='unicycle' or (other and other~=getPlayerVehicle(0) and type(opt)=='table' and opt.autoEnterVehicle==false)
  end)
  guard(ui_vehicleSelector_general,'openFromPause')
  guard(ui_vehicleSelector_general,'openVehicleSelectorForFreeroamModal')
end
-- Surveyed Industrial Site bay. Existing custom HQ files take precedence.
local defaultHome={
  schema=1,level='industrial',label='Industrial HQ',startInTruck=true,
  position={x=21.583938598633,y=172.82614135742,z=37.627742767334},
  forward={x=-0.99990248680115,y=-0.00035662230220623,z=-0.013959233649075},
  up={x=-0.013956244103611,y=-0.0073368879966438,z=0.99987578392029}
}
local function summary(i)
  local ap,gp,hp=path(i,'Account'),path(i,'Garage'),path(i,'Home')
  if not FS:fileExists(ap) and not FS:fileExists(gp) and not FS:fileExists(hp) then return end
  local a=jsonReadFile(ap)
  local g=jsonReadFile(gp)
  local h=FS:fileExists(hp) and jsonReadFile(hp)
  if not a or a.schema~=1 or type(a.balanceCents)~='number' or not a.starter
    or not g or g.schema~=1 or not g.cars or not g.cars[1] or g.cars[1].model~=a.starter.model
    or (FS:fileExists(hp) and not (h and h.position and h.forward and h.up)) then
    return {slot=i,invalid=true}
  end
  local cars={'D15 (starter)'}
  for _,item in ipairs(stock) do
    if a.fleet and a.fleet['slot'..item.slot] then cars[#cars+1]=item.name end
  end
  return {slot=i,balance=a.balanceCents,xp=a.xp or 0,deliveries=a.deliveries or 0,cars=cars,hq=h and true or false}
end
function M.launcher(cmd,i)
  if session or pending or (career_career and career_career.isActive()) then
    return {error='A session is already starting or active.'}
  end
  if cmd=='list' then
    local data={companies={}}
    for n=1,3 do
      local row=summary(n)
      if row then data.companies[#data.companies+1]=row
      elseif not data.free then data.free=n end
    end
    return data
  end
  if (i~=1 and i~=2 and i~=3) or (cmd~='new' and cmd~='continue') then return {error='Invalid selection.'} end
  local row=summary(i)
  if cmd=='new' then
    if row then return {error='Slot occupied. No existing business was changed.'} end
    local a={schema=1,xp=0,deliveries=0,currency='USD',balanceCents=500000,starter={slot=1,model='pickup'},
      ledger={{label='Starting funds',amountCents=500000}}}
    local g={schema=1,cars={{model='pickup',config='vehicles/pickup/d15_A.pc',updated='Starter'}}}
    if not jsonWriteFile(path(i,'Garage'),g,true) or not jsonWriteFile(path(i,'Account'),a,true) then
      return {error='Could not save business. Check settings folder.'}
    end
    row=summary(i)
  end
  if not row or row.invalid then return {error='Business unavailable. Check your save files.'} end
  homeFile,accountFile,file=path(i,'Home'),path(i,'Account'),path(i,'Garage')
  if not FS:fileExists(homeFile) and not jsonWriteFile(homeFile,defaultHome,true) then
    return {error='Could not save the default HQ. Retry with Continue Business.'}
  end
  home=jsonReadFile(homeFile)
  if not home or not home.position or not home.forward or not home.up then
    return {error='HQ unavailable. Check the business save.'}
  end
  bay=vec(home.position)
  launchWait=0
  pending=true
  local ok,started=pcall(function() return freeroam_freeroam.startFreeroamByName('industrial') end)
  if not ok or not started then
    pending=false
    return {error='Industrial Site failed to start. Retry with Continue Business.'}
  end
  return {started=true}
end
local function cleanup()
  session=false
  if armed and spawn then spawn.preventPlayerSpawning=nil end
  starting,armed=false,false
  stopGuards()
  out={}
end
function M.onClientPreStartMission(path)
  local requested=pending
  pending,session=false,false
  if not requested then return end
  local level=(path or ''):lower():gsub('\\','/')
  if not level:find('levels/industrial/',1,true) then return end
  if not (freeroam_freeroam and freeroam_freeroam.state and freeroam_freeroam.state.freeroamActive) then return end
  if (career_career and career_career.isActive()) or spawn.preventPlayerSpawning then return end
  if core_multiseat and core_multiseat.isMultiseatActive() then return end
  session=true
  if not bay then return end
  starting,armed=true,true
  spawn.preventPlayerSpawning=true
end
local function arrive()
  if not starting or not restricted() then return end
  if home.startInTruck then
    local db=read()
    local car=db and owned(1,db)
    starting=false
    if car and clearance() and deploy(1,car) then
      log('I','BTSIndustrial','Started in owned D15 at Industrial HQ')
      return
    end
    starting=true
    ui_message('HQ spawn unavailable. Retrieve the D15 from the HQ computer.',6,'btsindustrial')
  end
  if not gameplay_walk then return end
  local dest=bay+vec3(8,0,0)
  if not gameplay_walk.isWalking() then
    gameplay_walk.setWalkingMode(true,dest,nil,true,0)
  end
  if gameplay_walk.isWalking() then
    starting=false
    log('I','BTSIndustrial','Industrial HQ on foot: '..tostring(getPlayerVehicle(0):getPosition()))
  end
end
function M.onPlayerCameraReady()
  armed=false
  arrive()
end
function M.onClientPostStartMission()
  arrive()
  if restricted() then installGuards() end
end
function M.onWorldReadyState(state)
  if state==2 then arrive() end
end
local interval=0
function M.onUpdate(dt)
  if pending then
    launchWait=launchWait+dt
    if launchWait>120 then pending=false end
  end
  interval=interval+dt
  if interval<0.5 then return end
  interval=0
  if restricted() and not starting then installGuards()
  elseif filters then stopGuards() end
end
M.onClientEndMission=cleanup
local function clear() if gameplay_rawPois then gameplay_rawPois.clear() end end
function M.onExtensionLoaded() log('I','BTSIndustrial','Industrial Tycoon v0.2.0-alpha.1 launcher ready') clear() end
function M.onExtensionUnloaded() pending=false cleanup() clear() end
return M
