"""cross.py SCENE RUN... : equal pictures of 240 between all runs"""
import sys,os
f=os.path.expanduser('~/r/shots/'+sys.argv[1]); R={r:{int(l.split()[0]):l.split()[1] for l in open(f'{f}/{r}.sums')} for r in sys.argv[2:]}
for i,a in enumerate(R):
    for b in list(R)[i+1:]: print(sys.argv[1],a,b,sum(R[a].get(t)==R[b].get(t) for t in range(240)))
