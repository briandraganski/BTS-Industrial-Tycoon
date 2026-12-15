for _,name in ipairs({'btsindustrial_garage','tycoonjobs_main'}) do
  setExtensionUnloadMode(name,'manual')
  extensions.load(name)
end
