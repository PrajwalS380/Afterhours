import csv, math
g=[{k:(float(v) if k in "damage rpm mag reload range kick noise weight".split() else v) for k,v in r.items()} for r in csv.DictReader(open('guns.csv'))]
for x in g:
    s=math.ceil(100/(x['damage']*.62)); x['ttk']=(s-1)*60/x['rpm'] + max(0,math.ceil(s/x['mag'])-1)*x['reload']; x['shots']=s
    v=math.ceil(100/(x['damage']*.62*.72)); x['ttkv']=(v-1)*60/x['rpm']+max(0,math.ceil(v/x['mag'])-1)*x['reload']
print(len(g),'guns',len({x['name'] for x in g})); bad=0
better=lambda a,b:all((a[k]<=b[k]) for k in('ttk','ttkv','reload','kick','noise','weight')) and a['range']>=b['range'] and a['mag']>=b['mag']
for a in g:
    for b in g:
        if a is not b and a['class']==b['class'] and a['class']!='Special' and better(a,b): print('DOMINATES',a['name'],'>',b['name']); bad+=1
cl={}
for x in g: cl.setdefault(x['class'],[]).append(x)
for c,v in cl.items(): print(f"{c:12} n={len(v):2} time to stop {min(x['ttk'] for x in v):.2f}-{max(x['ttk'] for x in v):.2f}s  vest {min(x['ttkv'] for x in v):.2f}-{max(x['ttkv'] for x in v):.2f}")
print('dominated',bad)
f=lambda x,k:'–' if x['class']=='Special' and x['damage']<40 else f"{x[k]:.2f}"
if __name__=='__main__':
    o=["| Gun | Kind | From | Damage | Shots/min | Mag | Reload s | Good to m | Kick | Noise dB | kg | Stops in s | With vest | Its character |","|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for x in g: o.append(f"| **{x['name']}** | {x['class']} | {x['land']} | {x['damage']:.0f} | {x['rpm']:.0f} | {x['mag']:.0f} | {x['reload']} | {x['range']:.0f} | {x['kick']:.0f} | {x['noise']:.0f} | {x['weight']} | {f(x,'ttk')} | {f(x,'ttkv')} | {x['trait']} |")
    open('guns_table.md','w').write("\n".join(o)+"\n")
