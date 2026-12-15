const fs=require('fs'),vm=require('vm'),assert=require('assert')
class E{
 focus(){}
 constructor(){this.children=[]}
 appendChild(e){e.parent=this;this.children.push(e);e.parentNode=this}
 querySelector(){return this.children.find(e=>e.onclick)} remove(){this.parent.children=this.parent.children.filter(e=>e!==this)}
 all(){return [this,...this.children.flatMap(e=>e.all())]}
}
const body=new E(),route={name:'menu'}
let tick,key
const data={free:2,companies:[{slot:1,balance:92300,xp:20,deliveries:2,hq:true,cars:['D15','D15 4WD']}]}
const context={document:{body,createElement:()=>new E()},window:{vueRouter:{currentRoute:{value:route}},bngApi:{engineLua(s,cb){key=s;cb(s.includes("'list'")?data:{started:true})}}},setInterval(f){tick=f},clearInterval(){},console}
vm.runInNewContext(fs.readFileSync(__dirname+'/src/ui/ui-vue/mods/tycoonlauncher/index.js','utf8').replaceAll('export function','function'),context)
const find=s=>body.all().find(e=>e.textContent===s)
const click=s=>find(s).onclick()
context.onLoad();tick();tick()
assert(body.children.length===1)
click('Industrial Tycoon');click('Company Statistics')
assert(find('D15 4WD')&&find('$923.00'))
click('Back');click('New Business');assert(key.includes("'list'"))
click('Back');click('Back to Main Menu');assert(!find('Continue Business'))
click('Industrial Tycoon');click('Continue Business')
assert(key.includes("'continue',1"))
route.name='play';tick();assert(!body.children.length)
route.name='menu';tick();click('Industrial Tycoon');click('New Business');click('Start Business')
assert(key.includes("'new',2"))
context.onUnload();assert(!body.children.length)
console.log('PASS main menu, company stats, confirmation, profile selection and cleanup')
