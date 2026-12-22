from itertools import combinations
W=[2,4,6,8,10,12,13,14,15,16]; assert sum(W)==100
# no duplicates: each turn removes the item. probability that the top item is still inside after k turns
from functools import lru_cache
@lru_cache(None)
def P(rest,k):
    s=sum(W[i] for i in rest)
    return {0:1.0}.get(k) if k==0 else sum(W[i]/s*P(tuple(j for j in rest if j!=i),k-1) for i in rest if i!=0)
R=tuple(range(10)); price=149; e=0; prev=0
for n in range(1,11):
    c=1-(P(R,n) if n<10 else 0); e+=n*(c-prev); print(f"after {n:2} turns ({n*price:5} coins): {c*100:5.1f}% have it"); prev=c
print("average turns",round(e,2),"average cost",round(e*price),"highest cost",10*price)
