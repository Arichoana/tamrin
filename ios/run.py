import json,sys,time,subprocess,urllib.request,base64,traceback
U=sys.argv[1]; R={}; P='http://localhost:4444'; S=None
drv=subprocess.Popen(['safaridriver','-p','4444'],stdout=open('out/driver.log','w'),stderr=subprocess.STDOUT); time.sleep(3)
def call(m,p,b=None,t=120):
    r=urllib.request.Request(P+p,data=None if b is None else json.dumps(b).encode(),method=m,headers={'Content-Type':'application/json'})
    try: return json.loads(urllib.request.urlopen(r,timeout=t).read())['value']
    except urllib.error.HTTPError as e: raise RuntimeError(e.read().decode()[:600])
def shot(n): subprocess.run(['xcrun','simctl','io',U,'screenshot','--type=jpeg','out/'+n+'.jpg'],capture_output=True,timeout=60)
def js(code,*a): return call('POST',f'/session/{S}/execute/async',{'script':'const done=arguments[arguments.length-1],A=[...arguments];(async()=>{'+code+'})().then(done).catch(e=>done({jserr:(e&&e.name)+" "+(e&&e.message||e)}));','args':list(a)})
def click(css):
    e=call('POST',f'/session/{S}/element',{'using':'css selector','value':css}); i=list(e.values())[0]; call('POST',f'/session/{S}/element/{i}/click',{})
def step(n,f):
    try: R[n]=f()
    except Exception as e: R[n]={'ERR':str(e)[:700]}
    json.dump(R,open('out/results.json','w'),ensure_ascii=False,indent=1); print(n,json.dumps(R[n],ensure_ascii=False)[:600],flush=True)
for caps in ({'safari:deviceUDID':U},{}):
    try:
        c={'browserName':'Safari','platformName':'iOS','safari:useSimulator':True}; c.update(caps)
        v=call('POST','/session',{'capabilities':{'alwaysMatch':c}},300); S=v['sessionId']; R['caps']=v['capabilities']; break
    except Exception as e: R['session_err_'+str(len(caps))]=str(e)[:700]
print(json.dumps(R)[:900],flush=True)
if not S:
    subprocess.run(['xcrun','simctl','openurl',U,'http://localhost:8125/index.html']); time.sleep(15); shot('nodriver'); json.dump(R,open('out/results.json','w'),indent=1); sys.exit(1)
call('POST',f'/session/{S}/timeouts',{'script':90000,'pageLoad':90000})
HELP='''window.W=ms=>new Promise(r=>setTimeout(r,ms)); window.RD=()=>({show:document.getElementById('vsheet').classList.contains('show'),heard:document.querySelector('.vheard').textContent,items:[...document.querySelectorAll('.vitem')].map(e=>e.textContent),msg:document.querySelector('.vmsg').textContent,btns:[...document.querySelectorAll('.vbtns button')].map(e=>e.textContent),fab:document.getElementById('vfab').className,last:window.__last&&{mime:__last.mime,kb:Math.round(__last.audio.length*3/4096)}});
window.UNTIL=async()=>{for(let i=0;i<100;i++){await W(250);const r=RD();if(i>16&&!r.show&&!r.fab)return r;if(r.show&&!/\\u23f3/.test(r.msg))return r;}return RD();};
if(!window.__of){window.__of=window.fetch;window.fetch=(u,o)=>{if(/\\/voice/.test(u)){try{const b=JSON.parse(o.body);window.__last={mime:b.mime,audio:b.audio||''};}catch(e){}}return __of(u,o);};}
window.__realGUM=window.__realGUM||navigator.mediaDevices&&navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
window.FAKE=async(f)=>{const ab=await(await __of(f)).arrayBuffer();window.__ab=ab;navigator.mediaDevices.getUserMedia=async()=>{const ac=new AudioContext();ac.resume();const b=await ac.decodeAudioData(__ab.slice(0));const s=ac.createBufferSource();s.buffer=b;const d=ac.createMediaStreamDestination();s.connect(d);s.start();window.__ac=ac;return d.stream;};};'''
def go(url):
    call('POST',f'/session/{S}/url',{'url':url}); time.sleep(4); js(HELP+'return 1;')
def info(): return js('''const T=['audio/mp4','audio/mp4;codecs=mp4a.40.2','audio/webm','audio/webm;codecs=opus','audio/ogg'];const r=id=>{const b=document.getElementById(id).getBoundingClientRect();return [b.left,b.top,b.right,b.bottom].map(Math.round)};
return {ua:navigator.userAgent,secure:isSecureContext,md:!!navigator.mediaDevices,mr:!!window.MediaRecorder,types:window.MediaRecorder?T.filter(t=>MediaRecorder.isTypeSupported(t)):null,view:[innerWidth,innerHeight],overflow:document.documentElement.scrollWidth-innerWidth,vfab:r('vfab'),rfab:r('rfab'),serial:localStorage.getItem('bf_serial'),off:!!window.OfflineAudioContext};''')
step('http',lambda:(go('http://localhost:8125/index.html'),info())[1])
if not (isinstance(R['http'],dict) and R['http'].get('secure') and R['http'].get('md')): step('https',lambda:(go('https://localhost:8443/index.html'),info())[1])
step('s1',lambda:shot('01_home'))
def rec(f,sec,name):
    js('await FAKE(A[0]);return 1;',f); click('#vfab'); time.sleep(1.5); mid=js("return {fab:document.getElementById('vfab').className,tip:document.getElementById('vtip').innerText,ac:window.__ac&&__ac.state,sheet:RD()};"); shot(name+'_rec'); time.sleep(sec-1.5); click('#vfab'); r=js('return await UNTIL();'); shot(name+'_sheet')
    a=js("return window.__last?__last.audio:'';");
    if a: open('out/'+name+'.m4a','wb').write(base64.b64decode(a))
    return {'mid':mid,'res':r}
def warm():
    o=[]
    for i in range(3):
        try: click('header h1, h1')
        except Exception as e: o.append(str(e)[:80])
        time.sleep(1.2)
        js("window.__p='';document.addEventListener('click',e=>{window.__p=e.target.id||e.target.tagName;e.stopPropagation();e.preventDefault();},{capture:true,once:true});return 1;")
        click('#vfab'); time.sleep(.6); p=js("return window.__p;"); o.append(p)
        if p=='vfab': break
    shot('01b_warm')
    if o[-1]!='vfab':
        js("const st=document.createElement('style');st.textContent='#vfab{bottom:auto!important;top:120px!important}#vsheet{align-items:flex-start!important}#vtip{bottom:auto!important;top:124px!important}';document.head.appendChild(st);return 1;"); o.append('moved up for the test')
    return o
step('warm',warm)
step('speech',lambda:rec('a5.m4a',6.5,'02_speech'))
step('apply',lambda:(click('.vb.go'),time.sleep(2),js("return {w:localStorage.getItem('bf_s104c1w'),r:localStorage.getItem('bf_s104c1r'),d:localStorage.getItem('bf_done_s104c1'),w2:localStorage.getItem('bf_s104c2w'),h:localStorage.getItem('bf_s104c1h'),msg:RD().msg};"))[2])
step('silent',lambda:(js("document.querySelector('#vsheet .rclose').click();window.__last=null;return 1;"),rec('silence.m4a',2.8,'03_silent'))[1])
step('cancel',lambda:(js("document.querySelector('#vsheet .rclose').click();await FAKE('a1.m4a');return 1;"),click('#vfab'),time.sleep(1.2),click('#vtip button'),time.sleep(.6),js('return RD();'))[5])
step('realmic',lambda:(js("navigator.mediaDevices.getUserMedia=c=>window.__realGUM(c).then(s=>{window.__tr=s.getAudioTracks().map(t=>t.label+'|'+t.readyState);return s;});window.__last=null;return 1;"),click('#vfab'),time.sleep(3),shot('04_realmic'),js("return {r:RD(),tr:window.__tr||null};"))[4])
step('realmic_stop',lambda:(click('#vfab'),js('return await UNTIL();'),js("document.querySelector('#vsheet .rclose').click();return 1;"))[1])
def typed():
    js("window.__last=null;__voice.show({heard:'\\u062a\\u0633\\u062a',actions:[{t:'days',v:'3'}],other:'y'},__voice.context());return 1;"); shot('05_confirm'); click('.vtype input'); time.sleep(2); shot('06_keyboard')
    return js("const b=document.querySelector('.vtype input').getBoundingClientRect(),v=window.visualViewport;return {input:[b.top,b.bottom].map(Math.round),vv:[Math.round(v.offsetTop),Math.round(v.height),v.scale]};")
step('typed',typed)
step('days',lambda:(js("document.activeElement.blur();return 1;"),click('.vb.go'),time.sleep(5),js("return {days:localStorage.getItem('bf_days'),legs:document.querySelector('.tab[data-day=legs]').style.display};"))[3])
for d in ('push','pull','diet','tv'):
    step('tab_'+d,lambda d=d:(js("document.querySelector('.tab[data-day='+A[0]+']').click();return 1;",d),time.sleep(2.5),shot('07_tab_'+d),js('return {over:document.documentElement.scrollWidth-innerWidth};'))[3])
try: call('DELETE',f'/session/{S}')
except Exception as e: print(e)
drv.terminate()
