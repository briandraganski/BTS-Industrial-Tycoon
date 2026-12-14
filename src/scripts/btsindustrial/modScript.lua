-- Profiles live in user settings. Never replace an existing save.
local function seed(name,value)
  local path='/settings/btsIndustrial'..name..'.json'
  if not FS:fileExists(path) then
    if not jsonWriteFile(path,value,true) then log('E','BTSIndustrial','Could not initialize '..name) end
  end
end
seed('Account',{schema=1,xp=0,deliveries=0,currency='USD',balanceCents=500000,starter={slot=1,model='pickup'},
  ledger={{label='Starting funds',amountCents=500000}}})
seed('Garage',{schema=1,cars={{model='pickup',config='vehicles/pickup/d15_A.pc',updated='Starter'}}})
for _,name in ipairs({'btsindustrial_garage','tycoonjobs_main'}) do
  setExtensionUnloadMode(name,'manual')
  extensions.load(name)
end
