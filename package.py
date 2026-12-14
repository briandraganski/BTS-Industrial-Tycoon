from pathlib import Path
import zipfile
from lupa.luajit21 import LuaRuntime
base=Path(__file__).parent
src=base/'src'
out=base/'BTS_IndustrialTycoon.zip'
allow=['scripts/btsindustrial/modScript.lua','lua/ge/extensions/btsindustrial/garage.lua','lua/ge/extensions/tycoonjobs/main.lua','ui/ui-vue/mods/btsindustrial/index.js','ui/ui-vue/mods/btsindustrial/garage.css','ui/ui-vue/mods/tycoonjobs/index.js','ui/ui-vue/mods/tycoonjobs/jobs.css']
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
 account='/settings/btsIndustrialAccount.json'
 assert(btsindustrial_garage.menu('check').setup)
 assert(not tycoonjobs_main.menu('check'))
 files['/settings/btsIndustrialHome.json']={position=vec3(0,0,0),forward=vec3(0,1,0),up=vec3(0,0,1)}
 """)
 r.execute(start)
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
 r.execute("assert(files[account].xp==45 and #files[account].ledger==5)")
 print('PASS packaged startup, HQ, D15, map pins, cancellation, progression, payment retry, reload and map isolation')
