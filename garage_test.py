from pathlib import Path

from lupa.luajit21 import LuaRuntime
r=LuaRuntime()
src=Path(__file__).resolve().parent/'src'
import json
r.globals().account=r.table_from({'schema':1,'balanceCents':500000,'starter':{'slot':1,'model':'pickup'}},recursive=True)
r.globals().homeData=r.table_from(json.loads('{"position":{"x":1166,"y":0,"z":0},"forward":{"x":0,"y":-1,"z":0},"up":{"x":0,"y":0,"z":1}}'),recursive=True)
r.execute("""
local mt={}
mt.__index=mt
function vec3(x,y,z) return setmetatable({x=x,y=y,z=z},mt) end
function mt:distance(v) return math.abs(self.x-v.x) end
function mt.__add(a,b) return vec3(a.x+b.x,a.y+b.y,a.z+b.z) end
function quatFromDir(d,u) assert(d.y<-.99) return 1 end
function deepcopy(d) if type(d)~='table' then return d end local t={} for k,v in pairs(d) do t[k]=deepcopy(v) end return t end
function jsonReadFile(f) if f:find('Account') then return deepcopy(account) end if f:find('Home') then return homeData end return deepcopy(db) end
FS={fileExists=function(_,f) if f:find('Home') then return homeData~=nil end return db~=nil end}
function jsonWriteFile(f,d) if f:find('Home') then homeData=deepcopy(d) return true elseif not fail and not f:find('previous') then db=deepcopy(d) end end
function getCurrentLevelIdentifier() return 'industrial' end
function log(a,b,c) if a=='E' then error(c) end end
local function car(id,x)
 return {getID=function()return id end,getActive=function()return true end,getPosition=function()return vec3(x,0,0) end,getVelocity=function()return {length=function()return 0 end} end,getJBeamFilename=function()return id==2 and 'unicycle' or 'pickup' end,delete=function()deleted=true end,requestReset=function()fixed=true end,resetBrokenFlexMesh=function() end}
end
truck=car(1,1166)
person=car(2,1175)
current=truck
function getPlayerVehicle()return current end
function getObjectByID(id) if id==1 then return truck else return current end end
function getAllVehiclesByType()return {current} end
gameplay_walk={isWalking=function()return current==person end,setWalkingMode=function()if stuck then return false end current=person return true end}
core_trailerRespawn={getVehicleTrain=function(id)return connected and {[id]=true,[99]=true} or {[id]=true} end}
core_vehicle_manager={getVehicleData=function()return {config={partsTree={a='b'}}} end}
core_vehicle_partmgmt={partsTreeToPartsMap=function(t)return t end}
core_vehicles={spawnNewVehicle=function(model,o)assert(o.config.parts.a=='b' and model=='pickup')current=car(3,1166) return current end}
""")
r.execute("function loadPlayer(s) assert(s.preventPlayerSpawning) s.preventPlayerSpawning=nil end")
r.globals().m=r.execute((src/'lua/ge/extensions/btsindustrial/garage.lua').read_text())
r.execute("""
function launch(mod)
  freeroam_freeroam={state={freeroamActive=true},startFreeroamByName=function(name)return name=='industrial' end}
  spawn=spawn or {}
  assert(mod.launcher('continue',1).started)
  mod.onClientPreStartMission('/levels/industrial/main.level.json')
end
db={schema=1,cars={{model='pickup'}}}
launch(m)
local f=m.menu
local pins={}
assert(f('check').balanceCents==500000 and f('check').player==1)
spawn={safeTeleport=function(v,p,r,statics,vis,traffic,center,reset)
 assert(reset==false and traffic==false and p.x==homeData.position.x)
 moved=true
end}
local pos=truck.getPosition
assert(f('travel',1).message:find('Already') and not moved)
truck.getPosition=function()return vec3(0,0,0)end
connected=true assert(f('travel',1).message:find('Detach') and not moved)
connected=false
assert(f('travel',2).message:find('Reopen') and not moved)
assert(f('travel',1).message:find('requested') and moved and not fixed)
assert(f('check').balanceCents==500000)
truck.getPosition=pos
print('PASS pause balance, free travel, no reset, trailer and stale player checks')
assert(f('status').balanceCents==500000 and f('status').starter.slot==1)
account.balanceCents=490500
assert(f('status').balanceCents==490500)
m.onGetRawPoiListForLevel('industrial',pins)
assert(#pins==1 and f('status').near)
db={schema=1,cars={{model='pickup',config={parts={a='b'}}},{model='pessima',config={}}}}
assert(f('save',1).message:find('retrieved'))
assert(f('spawn',2).message:find('owned'))
db.cars[2]=nil
freeroam_freeroam={state={freeroamActive=true}}
function ui_message()end
core_input_actionFilter={setGroup=function()end,addAction=function(p,k,b)blocked=b end}
core_vehicles.cloneCurrent=function() return true end
core_vehicles.spawnDefault=function() return true end
core_vehicles.replaceVehicle=function() return true end
ui_vehicleSelector_general={openFromPause=function()return true end}
local normal=core_vehicles.spawnNewVehicle
core_vehicles.spawnNewVehicle=function(model,opt)
 if model=='unicycle' or opt.autoEnterVehicle==false then return true end
 return normal(model,opt)
end
local industrial='/levels/industrial/main.level.json'
m.onClientEndMission()
m.onClientPreStartMission('/levels/utah/main.level.json')
assert(not spawn.preventPlayerSpawning)
career_career={isActive=function()return true end}
m.onClientPreStartMission(industrial)
assert(not spawn.preventPlayerSpawning)
career_career=nil
current=nil
local walk=gameplay_walk.setWalkingMode
gameplay_walk.setWalkingMode=function(on,p,r,force)
 assert(on and force and p.x==homeData.position.x+8)
 current=person return true
end
launch(m)
assert(spawn.preventPlayerSpawning)
loadPlayer(spawn)
assert(not spawn.preventPlayerSpawning)
m.onPlayerCameraReady()
m.onClientPostStartMission()
m.onWorldReadyState(2)
assert(current==person and blocked and f('status').near)
assert(not core_vehicles.spawnNewVehicle('pessima',{}) and not core_vehicles.cloneCurrent() and not core_vehicles.spawnDefault())
assert(not core_vehicles.replaceVehicle('pessima',{}) and not ui_vehicleSelector_general.openFromPause())
assert(core_vehicles.spawnNewVehicle('unicycle',{}) and core_vehicles.spawnNewVehicle('traffic',{autoEnterVehicle=false}))
gameplay_walk.setWalkingMode=walk
assert(f('spawn',1).id==3)
assert(f('status').managed)
print('PASS simulated default spawn skip, arrival on foot, selector and clone blocks, traffic, garage retrieval')
connected=true f('repair',3) assert(not fixed)
connected=false f('repair',3) assert(fixed)
fail=true f('store',3) assert(not deleted)
fail=false stuck=true f('store',3) assert(not deleted and db.cars[1])
stuck=false assert(#f('save',3).cars==1)
assert(#f('store',3).cars==1 and deleted)
assert(f('spawn',1).id==3 and f('spawn',1).message:find('Already'))
assert(f('status').balanceCents==490500 and f('status').starter.model==db.cars[1].model)
m.onClientEndMission()
assert(not blocked and core_vehicles.cloneCurrent() and ui_vehicleSelector_general.openFromPause())
m.onClientPreStartMission(industrial)
m.onClientPostStartMission()
assert(not f('check') and not m.enabled() and not blocked and not spawn.preventPlayerSpawning)
assert(core_vehicles.cloneCurrent() and ui_vehicleSelector_general.openFromPause())
print('PASS normal Industrial Freeroam after Tycoon session')
account=nil
assert(not f('status'))
print('PASS opening balance, starter, changed balance persists, no automatic reset')
career_career={isActive=function()return true end}
assert(not f('check'))
print('PASS pin, career isolation, repair, trailer guard, failed save, failed exit, storage, spawn, duplicate guard')
""")
r.execute("""
career_career=nil
homeData=nil
db.cars[1].model='pickup'
current=truck
account={schema=1,balanceCents=500000,starter={slot=1,model='pickup'}}
""")
r.globals().fresh=r.execute((src/'lua/ge/extensions/btsindustrial/garage.lua').read_text())
r.execute("""
current=nil
function quatFromDir(d,u) assert(d.x<-.99 and u.z>.99) return 1 end
core_vehicles.spawnNewVehicle=function(model,o)
 assert(o.autoEnterVehicle and model=='pickup' and o.config.parts.a=='b')
 current=truck
 return truck
end
launch(fresh)
assert(homeData.startInTruck and spawn.preventPlayerSpawning)
loadPlayer(spawn)
fresh.onPlayerCameraReady()
assert(current==truck and fresh.ownsCurrent(truck))
fresh.onClientEndMission()
function getCurrentLevelIdentifier()return 'italy' end
assert(not fresh.menu('check'))
print('PASS missing HQ migration, direct starter and Italy isolation')
""")
