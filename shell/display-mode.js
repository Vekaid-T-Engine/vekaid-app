/* Extracted verbatim from an inline <script> in index.html (CSP: no inline scripts). */
(()=>{
 const standalone=matchMedia('(display-mode: standalone)').matches||navigator.standalone===true;
 document.documentElement.dataset.appMode=standalone?'standalone':'browser';
 if('serviceWorker' in navigator){navigator.serviceWorker.addEventListener('controllerchange',()=>{document.documentElement.dataset.vekaidUpdateAvailable='true'});addEventListener('load',async()=>{try{const r=await navigator.serviceWorker.register('./service-worker.js',{scope:'./',updateViaCache:'none'});await r.update();document.addEventListener('visibilitychange',()=>{if(document.visibilityState==='visible')r.update().catch(()=>{})});}catch(e){console.warn('VEKAID offline engine unavailable',e);}});}
})();
