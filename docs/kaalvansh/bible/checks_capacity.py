"""Rough monthly need. Assumptions are named so they can be replaced by measurements."""
CORE=1000      # rupees a month for one good server core at a low-cost host (assumption)
KB=25; AVG=.35; SEC=30*86400; FILL=.8
print("| At once (peak) | Islands | Cores for islands | Data out, TB a month | Brain and database | Rough servers a month | Traffic at ₹0.8/GB (big cloud, assumed ₹8/GB) |\n|---|---|---|---|---|---|---|")
for p,b in((50,1500),(200,2500),(1000,12000),(10000,90000),(100000,700000)):
    isl=-(-p//int(50*FILL)); cores=round(isl*1.15+.5); tb=p*AVG*KB*SEC/1e9
    f=lambda v: f"₹{v/1e7:.1f} crore" if v>=1e7 else f"₹{v/1e5:.1f} lakh" if v>=1e5 else f"₹{v:,.0f}"
    print(f"| {p:,} | {isl:,} | {cores:,} | {tb:,.1f} | {f(b)} | {f(cores*CORE+b)} | {f(tb*1000*.8)} ({f(tb*1000*8)}) |")
