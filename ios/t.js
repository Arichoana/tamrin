// فقط نسخه‌ی تست: ضبطِ فرستاده‌شده رو نگه دار، و از سومین بار به بعد به‌جای میکروفن صدای آماده بده
(()=>{ const of=window.fetch, log=t=>of('/log',{method:'POST',body:t}).catch(()=>{}); let n=0, ac=null, ab=null;
window.fetch=async(u,o)=>{ if(!/\/voice/.test(u)) return of(u,o); const t0=performance.now(); let k=n;
  try{ const b=JSON.parse(o.body); if(b.audio){ const bin=Uint8Array.from(atob(b.audio),c=>c.charCodeAt(0)); await of('/save?n=rec'+k+'.m4a',{method:'POST',body:bin}); log('voice '+k+' mime '+b.mime+' bytes '+bin.length); } }catch(e){ log('t.js '+e); }
  try{ const r=await of(u,o); const c=await r.clone().text(); log('answer '+k+' '+r.status+' '+Math.round(performance.now()-t0)+'ms '+c.replace(/\s+/g,' ').slice(0,400)); return r; }catch(e){ log('answer '+k+' failed '+e); throw e; } };
['pointerdown','pointerup','pointercancel','click','contextmenu'].forEach(e=>document.addEventListener(e,x=>{ if(x.target.id==='vfab') log(e+' '+Math.round(performance.now())); },true));
document.addEventListener('touchend',()=>{ try{ ac=ac||new AudioContext(); ac.resume(); }catch(e){} },true);
of('/a5.m4a').then(r=>r.arrayBuffer()).then(b=>ab=b);
const g=navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
navigator.mediaDevices.getUserMedia=async c=>{ n++; const t=performance.now(); if(n<3){ try{ const s=await g(c); log('gum '+n+' ok '+Math.round(performance.now()-t)+'ms '+s.getAudioTracks().map(x=>x.label+' '+x.readyState+' muted='+x.muted+' '+JSON.stringify(x.getSettings()))); return s; }catch(e){ log('gum '+n+' '+e.name+' '+e.message); throw e; } }
  ac=ac||new AudioContext(); await ac.resume(); const buf=await ac.decodeAudioData(ab.slice(0)), s=ac.createBufferSource(), d=ac.createMediaStreamDestination(); s.buffer=buf; s.connect(d); s.start(); log('gum '+n+' fake '+ac.state); return d.stream; };
window.addEventListener('error',e=>log('ERROR '+e.message)); window.addEventListener('unhandledrejection',e=>log('REJECT '+e.reason)); log('page '+navigator.standalone+' '+innerWidth+'x'+innerHeight); })();
