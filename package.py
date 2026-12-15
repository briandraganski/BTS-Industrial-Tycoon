from pathlib import Path
import zipfile
from lupa.luajit21 import LuaRuntime
base=Path(__file__).parent
src=base/'src'
out=base/'BTS_IndustrialTycoon.zip'
allow=['scripts/btsindustrial/modScript.lua','lua/ge/extensions/btsindustrial/garage.lua','lua/ge/extensions/tycoonjobs/main.lua','ui/ui-vue/mods/btsindustrial/index.js','ui/ui-vue/mods/btsindustrial/garage.css','ui/ui-vue/mods/tycoonjobs/index.js','ui/ui-vue/mods/tycoonjobs/jobs.css','ui/ui-vue/mods/tycoonlauncher/index.js','ui/ui-vue/mods/tycoonlauncher/launcher.css']
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
 for f in allow:z.write(src/f,f)
with zipfile.ZipFile(out) as z:
 assert z.testzip() is None and z.namelist()==allow
 r=LuaRuntime()
 r.globals().mods=r.table_from({'btsindustrial_garage':z.read(allow[1]).decode(),'tycoonjobs_main':z.read(allow[2]).decode()})
 r.execute("""
 files={}
 function copy(t)
   if type(t)~='table' then return t end
   local out={} for k,v in pairs(t) do out[k]=copy(v) end return out
 end
 FS={fileExists=function(_,p)return files[p]~=nil end,renameFile=function(_,p,q)
   if fail then return -1 end
   files[q]=files[p] files[p]=nil return 0
 end}
 function jsonReadFile(p)return copy(files[p])end
 function jsonWriteFile(p,d)files[p]=copy(d) return true end
 function log(a,b,c)if a=='E' then error(c) end end
 function setExtensionUnloadMode()end
 local mt={}
 mt.__index=mt
 function vec3(x,y,z)return setmetatable({x=x,y=y,z=z},mt)end
 function mt:distance(p)return math.abs(p.x-self.x)end
 function mt.__add(a,b)return vec3(a.x+b.x,a.y+b.y,a.z+b.z)end
 mapName='industrial'
 function getCurrentLevelIdentifier()return mapName end
 speed=0
 pos=vec3(8,0,0)
 player={getPosition=function()return pos end,getID=function()return 1 end,
   getJBeamFilename=function()return walking and 'unicycle' or 'pickup' end,
   getVelocity=function()return {length=function()return speed end}end}
 function getPlayerVehicle()return player end
 function getObjectByID()return player end
 function getAllVehiclesByType()return {} end
 function ui_message()end
 function quatFromDir()return 1 end
 deepcopy=copy
 walking=true
 gameplay_walk={isWalking=function()return walking end}
 core_vehicles={spawnNewVehicle=function(model,opt)
   assert(model=='pickup' and opt.config=='vehicles/pickup/d15_A.pc')
   walking=false return player
 end}
 core_groundMarkers={setPath=function(p)gps=p and p[1] end}
 local x={spawn_industrial2=100,spawn_port=200,spawn_docks=300,spawn_tankfarm=400,spawn_containerland=500}
 scenetree={findObject=function(id)return {getPosition=function()return vec3(x[id],0,0)end}end}
 extensions={load=function(k)_G[k]=assert(loadstring(mods[k]))() if _G[k].onExtensionLoaded then _G[k].onExtensionLoaded() end end}
 """)
 start=z.read(allow[0]).decode()
 r.execute(start)
 r.execute("""
 spawn={}
 freeroam_freeroam={state={freeroamActive=true},startFreeroamByName=function(name)return name=='industrial' end}
 function launchCompany(cmd,i)
   local g=btsindustrial_garage
   assert(g.launcher(cmd or 'continue',i or 1).started)
   assert(not g.launcher('continue',1).started)
   g.onClientPreStartMission('/levels/industrial/main.level.json')
   spawn.preventPlayerSpawning=nil
 end
 local g=btsindustrial_garage
 g.onClientPreStartMission('/levels/industrial/main.level.json')
 assert(not g.menu('check') and not tycoonjobs_main.menu('check') and g.launcher('list').free==1)
 launchCompany('new',1)
 """)
 r.execute("""
 account='/settings/btsIndustrialAccount.json'
 local g=btsindustrial_garage
 local h=files[g.profilePath('Home')]
 assert(h.startInTruck and math.abs(h.position.y-172.82614)<0.001 and h.forward.x<-.99)
 assert(g.enabled() and tycoonjobs_main.menu('check'))
 local originalSpawn=core_vehicles.spawnNewVehicle
 local count=0
 core_vehicles.spawnNewVehicle=function(model,opt)
   assert(opt.autoEnterVehicle and math.abs(opt.pos.x-21.58394)<0.001)
   count=count+1
   return originalSpawn(model,opt)
 end
 g.onPlayerCameraReady()
 g.onWorldReadyState(2)
 assert(count==1 and not walking and g.ownsCurrent(player))
 core_vehicles.spawnNewVehicle=originalSpawn
 walking=true
 print('PASS direct first launch in owned D15 at default HQ')
 files['/settings/btsIndustrialHome.json']={position=vec3(0,0,0),forward=vec3(0,1,0),up=vec3(0,0,1)}
 """)
 r.execute(start)
 r.execute("launchCompany()")
 r.execute("""
 local g=btsindustrial_garage
 local m=tycoonjobs_main
 local f=m.menu
 assert(f('open').cash==500000 and #f('open').rows==0)
 assert(g.menu('spawn',1).managed)
 local pins={}
 m.onGetRawPoiListForLevel('industrial',pins)
 assert(#pins==5)
 assert(not f('take',1202).run)
 local expected=500000
 local rows=f('open').rows
 assert(#rows==5)
 f('take',rows[1].key)
 assert(f('cancel').cash==expected and not m.busy())
 for n=1,4 do
   local d=f('open')
   assert(d.level==(n<4 and 1 or 2))
   local row=d.rows[n==4 and 6 or 1]
   assert(row.kind==(n==4 and 'Pickup' or 'Parcel'))
   assert(f('take',row.key).run and gps)
   assert(g.menu('travel',1).message:find('cancel'))
   pos=gps speed=4 m.onUpdate(1) assert(m.busy())
   speed=0
   if n==2 then
     fail=true m.onUpdate(1)
     assert(f('open').failed and files[account].balanceCents==expected)
     fail=false f('retry')
   end
   m.onUpdate(1) m.onUpdate(1)
   expected=expected+row.pay*100
   assert(not m.busy() and files[account].balanceCents==expected)
 end
 assert(files[account].xp==45 and files[account].deliveries==4)
 mapName='east_coast_usa'
 assert(not m.menu('check') and not g.menu('check'))
 """)
 r.execute(start)
 r.execute("mapName='industrial' launchCompany()")
 r.execute("assert(files[account].xp==45 and #files[account].ledger==5)")
 print('PASS packaged startup, HQ, D15, map pins, cancellation, progression, payment retry, reload and map isolation')

 r.execute("""
 mapName='industrial'
 local f=btsindustrial_garage.menu
 local exists=FS.fileExists
 FS.fileExists=function(self,path)return path:find('^/vehicles/') or exists(self,path) end
 pos=vec3(0,0,0)
 local start=files[account].balanceCents
 assert(f('buy',3).message:find('Insufficient'))
 assert(f('sell',1).balanceCents==start)
 speed=2 assert(f('buy',2).balanceCents==start) speed=0
 fail=true assert(f('buy',2).balanceCents==start) fail=false
 assert(#f('buy',2).cars==2)
 assert(f('buy',2).balanceCents==start-450000)
 files[account].testStart=start
 """)
 r.execute(start)
 r.execute("launchCompany()")
 r.execute("""
 local g=btsindustrial_garage
 local f=g.menu
 local start=files[account].testStart
 assert(f('dealer').catalog[1].offer==315000)
 core_vehicles.spawnNewVehicle=function(model,opt)
   assert(model=='pickup' and opt.config=='vehicles/pickup/d15_4wd_A.pc')
   return player
 end
 assert(f('spawn',2).managed and g.ownsCurrent(player))
 assert(f('sell',2).message:find('Store'))
 core_trailerRespawn={getVehicleTrain=function()return {} end}
 core_vehicle_manager={getVehicleData=function()return {config={parts={engine='test'}}} end}
 gameplay_walk.setWalkingMode=function()walking=true return true end
 player.delete=function()end
 local old=getPlayerVehicle
 getPlayerVehicle=function()if walking then return nil end return old() end
 assert(f('store',1).message:find('Stored'))
 walking=false
 """)
 r.execute(start)
 r.execute("launchCompany()")
 r.execute("""
 local f=btsindustrial_garage.menu
 assert(files[account].fleet.slot2.config.parts.engine=='test')
 local start=files[account].testStart
 fail=true assert(#f('sell',2).cars==2) fail=false
 assert(#f('sell',2).cars==1 and f('sell',2).balanceCents==start-135000)
 assert(#files[account].ledger==7 and files[account].xp==45)
 assert(f('spawn',2).message:find('owned'))
 """)
 print('PASS dealership transactions, save failure, reload, stored build, resale and duplicate guards')

 r.execute("""
 local g=btsindustrial_garage
 g.onClientEndMission()
 local data=g.launcher('list')
 assert(data.free==2 and data.companies[1].deliveries==4)
 assert(g.launcher('new',1).error)
 local original=files[account].balanceCents
 launchCompany('new',2)
 assert(g.enabled() and g.menu('check').balanceCents==500000)
 assert(g.profilePath('Account')~=account)
 local second=g.profilePath('Account')
 files[g.profilePath('Home')]=copy(files['/settings/btsIndustrialHome.json'])
 g.onClientEndMission()
 launchCompany('continue',2)
 assert(g.menu('buy',2).balanceCents==50000)
 assert(tycoonjobs_main.menu('open').cash==50000 and files[account].balanceCents==original)
 assert(files[second].fleet.slot2)
 g.onClientEndMission()
 assert(g.launcher('list').free==3)
 launchCompany()
 assert(g.menu('check').balanceCents==original)
 print('PASS isolated companies, protected saves, freight and garage accounts')
 """)
