import json,subprocess,re
d=json.loads(subprocess.check_output(['xcrun','simctl','list','devices','available','-j']))['devices']
best=[]
for rt,l in d.items():
    m=re.search(r'iOS-(\d+)-(\d+)',rt)
    if not m: continue
    for x in l:
        if x['name'].startswith('iPhone'): best.append(((int(m[1]),int(m[2])),bool(re.fullmatch(r'iPhone \d+',x['name'])),x['name'],x['udid']))
best.sort(); b=best[-1]; print(b[3],b[2],'iOS %d.%d'%b[0])
