import sys,glob,json,os,statistics as st
sys.argv=['x','/none'];exec(open(os.path.expanduser('~/kit/tools/times.py')).read().split('names =')[0])
for base in ('times','times-norast'):
  for d in sorted(glob.glob(os.path.expanduser(f'~/r/{base}/*/'))):
    print('\n'+base,d.split('/')[-2]);print('| run | '+' | '.join(['process ms','main ms','frame p95','frame p99','shown median','shown p95','shown p99','peak MB'])+' | n |')
    for t,n in (('wall-LOOM_FLIGHT_8-LOOM_APART_TIMES_1','off'),('wall-LOOM_FLIGHT_7-GPUI_RENDERER_cpu-LOOM_APART_TIMES_1','on'),('wall+-LOOM_FLIGHT_8-LOOM_APART_TIMES_1','off again')):
      R=[]
      for f in glob.glob(d+t+'/*.json'):
        r=json.load(open(f));L=[l.split() for l in open(f[:-4]+'log') if l.startswith('shown ')];s=[int(l[2])/1000 for l in L if len(l)==3 and 30<=int(l[1])<270]
        R.append([r['processMs']/r['frames'],flat(r['stages']['cpuMs'])/r['frames'],rank(r['frameMs'],.95),rank(r['frameMs'],.99),st.median(s),rank(s,.95),rank(s,.99),r['peakMegabytes']])
      if R: print(f'| {n} | '+' | '.join(f'{st.median(c):.2f} [{min(c):.2f} to {max(c):.2f}]' for c in zip(*R))+f' | {len(R)} |')
