import sys,os
p=os.path.expanduser('~/v/results.md');s=open(p).read();new=sys.stdin.read().strip()+"\n\n"
i=s.index("\n## ")+1;open(p,'w').write(s[:i]+new+s[i:])
