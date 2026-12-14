const fs=require('fs'),vm=require('vm'),assert=require('assert')
class E{
 constructor(){this.children=[]}
 appendChild(e){e.parent=this;this.children.push(e);e.parentNode=this}
 querySelector(){return this.children.find(e=>e.onclick)} remove(){this.parent.children=this.parent.children.filter(e=>e!==this)}
 all(){return [this,...this.children.flatMap(e=>e.all())]}
}
const body=new E(),route={name:'pause'}
let tick,key
const context={document:{body,createElement:()=>new E()},window:{vueRouter:{currentRoute:{value:route}},bngApi:{engineLua(s,cb){key=s;cb({balanceCents:500000,player:12,message:'OK',near:true,cars:[]})}}},setInterval(f){tick=f},clearInterval(){},console}
vm.runInNewContext(fs.readFileSync(__dirname+'/src/ui/ui-vue/mods/btsindustrial/index.js','utf8').replaceAll('export function','function'),context)
context.onLoad();tick()
const find=s=>body.all().find(e=>e.textContent===s)
assert(find('$5,000.00'))
find('Quick Travel to Industrial HQ').onclick()
assert(key.includes("'travel',12") && find('OK'))
find('Industrial HQ Computer  >').onclick();assert(find('Home garage'))
route.name='play';tick();assert(!body.children.length)
console.log('PASS pause display, travel click, garage, cleanup')

route.name='pause'
context.window.bngApi.engineLua=(s,cb)=>{key=s;cb({setup:true,player:42,balanceCents:500000,message:'saved',saved:s.includes('locate')})}
tick()
assert(!find('Quick Travel to Industrial HQ'))
find('Set HQ Here').onclick()
assert(!key.includes('locate'))
find('Confirm this location').onclick()
assert(key.includes("'locate',42")&&find('saved')&&!find('Confirm this location'))
console.log('PASS HQ selection and confirmation')
