// Lightweight JS state test; DOM facade, not a browser or iOS test.
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const html=fs.readFileSync(__dirname+'/prototype.html','utf8');
const nodes=new Map();
const el=()=>({innerHTML:'',hidden:true,value:'',open:false,classList:{remove(){},add(){},toggle(){}},showModal(){this.open=true},close(){this.open=false},focus(){},scrollTop:0});
const document={querySelector(q){if(!nodes.has(q))nodes.set(q,el());return nodes.get(q)},addEventListener(){},body:el()};
const code=html.match(/<script>([\s\S]*?)<\/script>/)[1];
const c=vm.createContext({document});vm.runInContext(code,c);
const run=s=>vm.runInContext(s,c);
const screen=document.querySelector('#screen'), title=document.querySelector('#title');
run("action('new')");title.value='Do not save';document.querySelector('#cancel').onclick();
assert.equal(run('missions.length'),2);
run("action('new')");assert.equal(title.value,'');
title.value='Mission test';document.querySelector('#form').onsubmit({preventDefault(){}});
assert.equal(run('missions.length'),3);
run("action('tab:Work')");assert.match(screen.innerHTML,/Mission test/);
run("action('toggle:3')");assert.equal(run('missions[2].done'),true);
run("action('undo')");assert.equal(run('missions[2].done'),false);
run("action('tab:Academy');action('detail:lesson');action('answer:DNS');action('grade')");assert.match(screen.innerHTML,/Bonne réponse/);
run("action('tab:Intel');action('detail:brief')");assert.match(screen.innerHTML,/Exemple fictif/);
run("action('tab:Profile');action('reduce')");assert.equal(run('reduced'),true);
for(const tab of ['Home','Work','Academy','Intel','Profile']){run("action('tab:"+tab+"')");assert.match(screen.innerHTML,/<h1>/)}
console.log('PASS: JS syntax, save/cancel/reopen, completion/undo, lesson feedback, Intel demo provenance, reduced motion state, 5 tab renders. DOM facade only.');
