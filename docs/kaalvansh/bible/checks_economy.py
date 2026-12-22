"""200 people-groups, 120 nights: does in-game money keep its value? Rupees here are game money."""
import random, statistics as st
def run(seed, sinks=True):
    r=random.Random(seed); T=[dict(kind=k,m=300.0,home=1) for k in ['new']*60+['honest']*60+['thief']*50+['big']*30]; med=[]; made=[];gone=[]
    for n in range(120):
        c=d=0
        for p in T:
            inc={'new':260,'honest':520,'thief':700,'big':1050}[p['kind']]*r.uniform(.4,1.7); 
            if p['kind'] in('thief','big') and r.random()<.27: inc*=.15
            p['m']+=inc; c+=inc
            use=90+40*p['home']                       # food, ammunition, repairs, travel
            if sinks:
                use+=.035*max(0,p['m']-1500)          # storage, guards, damp: only on hoards
                up=1400*p['home']**1.75
                if p['home']<12 and p['m']>up*1.25: use+=up; p['home']+=1
                if p['m']>4000 and r.random()<.10: use+=p['m']*.18 # city works, favours, big job stake
            use=min(use,p['m']); p['m']-=use; d+=use
        for _ in range(45):                           # robbery moves money, never creates it
            a,b=r.sample(T,2); x=.5*min(b['m'],900); b['m']-=x; a['m']+=x*.92; d+=x*.08
        med.append(st.median(p['m'] for p in T)); made.append(c); gone.append(d)
    s=sorted(p['m'] for p in T); top=sum(s[-20:])/sum(s)
    return med[29],med[59],med[119],sum(gone[-30:])/sum(made[-30:]),top
for name,k in(('with sinks',True),('without',False)):
    v=[run(s,k) for s in range(12)]; print(name,'median money after 30/60/120 nights:',*[round(st.mean(x[i] for x in v)) for i in range(3)],'| removed/created',round(st.mean(x[3] for x in v),2),'| richest 10% own',round(100*st.mean(x[4] for x in v)),'%')
