"""Proof by running: (1) the keyed mix never repeats, for any size; (2) after pieces are added, new cases never equal old ones."""
import hashlib, math
from itertools import product
def mix(k, N, key, rounds=6):
    a=math.isqrt(N-1)+1                       # numbers below a*a, walked until they fall below N
    x=k
    while True:
        L,R=divmod(x,a)
        for r in range(rounds):
            f=int.from_bytes(hashlib.blake2b(f"{key}:{r}:{R}".encode(),digest_size=8).digest(),'big')
            L,R=R,(L+f)%a
        x=L*a+R
        if x<N: return x
def new_boxes(old,new):                        # every combination that uses at least one new piece, as separate boxes
    out=[]
    for i in range(len(new)):
        lo=[0]*len(new); hi=[(old[j] if j<i else new[j]) for j in range(len(new))]; lo[i]=old[i]
        if hi[i]>lo[i]: out.append((lo,hi))
    return out
def pick(x,boxes):
    for lo,hi in boxes:
        n=math.prod(h-l for l,h in zip(lo,hi))
        if x<n:
            d=[]
            for l,h in zip(lo,hi): x,r=divmod(x,h-l); d.append(l+r)
            return tuple(d)
        x-=n
    raise ValueError
for N in (1000,99_991,200_000):
    assert len({mix(k,N,'s') for k in range(N)})==N
print("mix: every number used exactly once for 1,000 / 99,991 / 200,000")
old=(5,4,6,3,4); mid=(7,4,8,5,4); new=(7,6,9,5,6); used=set()
for ep,(a,b) in enumerate([((0,)*5,old),(old,mid),(mid,new)]):
    bx=[([0]*5,list(b))] if ep==0 else new_boxes(a,b); N=sum(math.prod(h-l for l,h in zip(*x)) for x in bx)
    for k in range(N):
        c=pick(mix(k,N,f'secret{ep}'),bx); assert c not in used; used.add(c)
    print(f"release {ep+1}: {N:,} new cases, all different from every earlier one")
assert len(used)==math.prod(new); print("together they cover all",f"{len(used):,}")
