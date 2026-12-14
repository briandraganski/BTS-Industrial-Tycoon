const fs=require('fs'),vm=require('vm'),assert=require('assert')
class E{
 constructor(){this.children=[]}
 appendChild(e){this.children.push(e);e.parent=this}
 remove(){this.parent.children=this.parent.children.filter(x=>x!==this)}
 all(){return [this,...this.children.flatMap(e=>e.all())]}
}
const body=new E(),route={name:'pause'}
let tick,key
const reply={cash:500000,rows:[{key:7,kind:'Parcel',cargo:'Laptop',pay:120,xp:10,to:'Port'}],location:'Factory'}
const context={document:{body,createElement:()=>new E()},window:{vueRouter:{currentRoute:{value:route}},bngApi:{engineLua(s,cb){key=s;cb(s.includes("'take'")?{run:'Laptop',step:'Drive'}:reply)}}},setInterval(f){tick=f},clearInterval(){},console}
vm.runInNewContext(fs.readFileSync(__dirname+'/src/ui/ui-vue/mods/tycoonjobs/index.js','utf8').replaceAll('export function','function'),context)
context.onLoad();tick()
const find=s=>body.all().find(e=>e.textContent===s)
find('Freight Jobs  >').onclick()
assert(find('Factory'))
find('Refresh').onclick()
assert(key.includes('open'))
find('$120  /  10 XP').parent.onclick()
assert(key.includes("'take',7")&&find('Active delivery'))
find('Cancel job').onclick();find('Confirm cancellation').onclick()
assert(key.includes('cancel'))
route.name='play';tick();assert(!body.children.length)
console.log('PASS board, refresh, take, confirm cancel, cleanup')
