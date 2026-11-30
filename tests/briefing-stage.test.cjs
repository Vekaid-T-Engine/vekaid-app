// Unit: the app derives the displayed stage only from real job/step statuses of the run.
const test=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const ctx={window:{},document:{addEventListener(){}},addEventListener(){},localStorage:{getItem:()=>null},sessionStorage:{getItem:()=>null}};
vm.createContext(ctx);vm.runInContext(fs.readFileSync('briefing-refresh.js','utf8'),ctx);
const stage=ctx.window.VEKAID_BRIEFING_REFRESH._stage;
const R=(s,steps)=>({name:'Recherche et vérification',status:s,conclusion:s==='completed'?'success':null,steps});
test('stages follow the real run and never run ahead',()=>{
  assert.equal(stage([]),'received');
  assert.equal(stage([R('in_progress',[{name:'research-sources',status:'in_progress'}]),{name:'Publication',status:'queued'}]),'research','a queued Publication job does not count');
  assert.equal(stage([R('in_progress',[{name:'research-sources',status:'completed'},{name:'verify-sources',status:'in_progress'}])]),'verify');
  assert.equal(stage([R('completed'),{name:'Traduction (ja)',status:'queued'},{name:'Publication',status:'queued'}]),'translate');
  assert.equal(stage([R('completed'),{name:'Traduction (ja)',status:'completed'},{name:'Publication',status:'in_progress'}]),'publish');
  assert.equal(stage([R('completed'),{name:'Publication',status:'completed'},{name:'Résultat',status:'in_progress'}]),'publish');
});
