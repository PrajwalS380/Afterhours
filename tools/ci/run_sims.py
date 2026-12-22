#!/usr/bin/env python3
"""Runs CI's own bot-match simulations on this machine: the exact commands from .github/workflows/ci.yml.

Usage: python3 tools/ci/run_sims.py . [small|timed|all] [how many at once]     needs PyYAML
  small  everything that is not timed, a few at once (~5 min)
  timed  the match sims with a frame budget: run these with NOTHING else running, or they fail for no reason (~11 min)
"""
import yaml,re,subprocess,sys,time
from concurrent.futures import ThreadPoolExecutor
d=sys.argv[1]; part=sys.argv[2] if len(sys.argv)>2 else 'all'; n=int(sys.argv[3]) if len(sys.argv)>3 else 3
steps=[s for s in yaml.safe_load(open(d+'/.github/workflows/ci.yml'))['jobs']['build']['steps'] if re.search(r'_sim\.tscn',s.get('run',''))]
timed=[s for s in steps if 'budget' in s['run'] or re.search('last_call_sim|clue_hunt_sim|case_file_sim', s['run'])]
def go(s):
    t=time.time(); r=subprocess.run(['bash','-eo','pipefail','-c',s['run']],cwd=d,capture_output=True,text=True)
    print('PASS' if r.returncode==0 else 'FAIL', '%3d s'%(time.time()-t), s['name'][:90],flush=True)
    if r.returncode: print('   ','\n    '.join((r.stdout+r.stderr).splitlines()[-6:]),flush=True)
if part!='timed':
  with ThreadPoolExecutor(n) as e: list(e.map(go,[s for s in steps if s not in timed]))
if part!='small':
  for s in timed: go(s)
  print('CI SIMS DONE')
