import sys,os,collections
sys.path.insert(0,os.path.expanduser('~/kit/tools'));import cg
p=cg.Profile(sys.argv[1]);print(p.total/1e6)
o=collections.Counter()
for f,c in p.self_cost.items():o[os.path.basename(f[1] or '?')]+=c
print([(k,round(v/1e6,2)) for k,v in o.most_common(6)])
for r in (r'WgpuRenderer>?::draw$',r'create_render_pipeline',r'create_shader_module',r'CreateGraphicsPipelines',r'LLVM'): print(r,round(p.inclusive(r)/1e6,2))
