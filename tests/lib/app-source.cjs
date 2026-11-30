// index.html plus the scripts it loads from ./shell/ (extracted from inline <script> blocks
// so the CSP can forbid inline scripts). Static tests that look for code read this text.
const fs=require('node:fs'),path=require('node:path');
module.exports=function appSource(root=process.cwd()){
  const html=fs.readFileSync(path.join(root,'index.html'),'utf8');
  const files=[...html.matchAll(/<script\b[^>]*\bsrc="\.\/(shell\/[^"?]+)/g)].map(m=>m[1]);
  return [html,...files.map(f=>fs.readFileSync(path.join(root,f),'utf8'))].join('\n');
};
