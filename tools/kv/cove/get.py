import json,sys,os,urllib.request,hashlib
from concurrent.futures import ThreadPoolExecutor
R=sys.argv[1]; res=sys.argv[2]; names=sys.argv[3:]
def g(u): 
    q=urllib.request.Request(u,headers={'User-Agent':'kv-assets/1.0'})
    for i in range(4):
        try: return urllib.request.urlopen(q,timeout=120).read()
        except Exception as e: err=e
    raise err
def save(f,p):
    if os.path.exists(p) and os.path.getsize(p)==f['size']: return
    d=g(f['url']); assert hashlib.md5(d).hexdigest()==f['md5'],p
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(d)
jobs=[]
for n in names:
    d=json.loads(g('https://api.polyhaven.com/files/'+n)); base=R+'/'+n
    if 'hdri' in d: jobs.append((d['hdri'][res]['hdr'],base+'/'+n+'.hdr')); continue
    b=d['blend'].get(res) or list(d['blend'].values())[-1]; b=b['blend']; jobs.append((b,base+'/'+n+'.blend'))
    for k,v in b['include'].items():
        assert '..' not in k and not k.startswith('/'); jobs.append((v,base+'/'+k))
with ThreadPoolExecutor(12) as e: list(e.map(lambda j: save(*j),jobs))
print(len(jobs),'files',sum(j[0]['size'] for j in jobs)>>20,'MB')
