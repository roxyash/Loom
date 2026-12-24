# run from the root of the checkout: python3 mutate-cloud.py ; every line must name failing tests, SURVIVED or BAD is a finding
import subprocess, sys, re, os
G='Sources/Loom3D/Portable/GameCommands3D.swift'; D='Sources/Loom3D/Portable/SceneDriver3D.swift'
M=[
('dead zone ignored',G,'rig.deadZone = simd_abs(d); rigged = true','rigged = true'),
('bounds ignored',G,'rig.boundsMin = simd_min(lo, hi)\n                rig.boundsMax = simd_max(lo, hi)\n                rigged = true','rigged = true'),
('look ahead ignored',G,'rig.lookAhead = F3(repeating: Float(max(0, min(n, 10))))','_ = n'),
('look ahead smoothing ignored',G,'            rig.lookAheadSmoothing = max(0, min(5, Scene3DModel.float(cr["lookAheadSmoothing"], 0.3)))\n',''),
('shake amplitude ignored',G,'            if let s = cr["shake"]?.asDouble, s.isFinite { rig.shakeAmplitude = F3(repeating: Float(max(0, min(s, 100)))) }\n',''),
('shake decay ignored',G,'            rig.shakeDecay = max(0.01, min(20, Scene3DModel.float(cr["shakeDecay"], 1.6)))\n',''),
('seed ignored',G,'        rig.seed(seed)\n',''),
('shake of a fixed camera ignored',G,'            position += shake\n            target += shake\n','            _ = shake\n'),
('shake asks for no frames',G,'        if rig.trauma > 0 { followSettled = false }\n',''),
('shake never rests',G,'        followSettled = true\n        if !camera','        if !camera'),
('setCamera never set',G,'cameraOverride = (eye, target,','_ = (eye, target,'),
('setCamera never given back',G,'                cameraOverride = nil\n','                _ = 0\n'),
('up ignored',G,'return (o.eye, o.target, o.up,','return (o.eye, o.target, F3(0, 1, 0),'),
('fov ignored',G,'o.fov ?? camera.fov','camera.fov'),
('unreachable point keeps walking',G,'                if ph.navAgents.removeValue(forKey: n.body) != nil { ph.walkCharacter(n.body, .zero) }\n',''),
('navigate does not wake',G,'            ph.world.wake(n.body)\n            ph.kicked = true\n            return (true, false)','            return (false, false)'),
('nav queries not installed',G,'["g3d.navPath", "g3d.navNearest", "g3d.path", "g3d.reachable", "g3d.nearestFree"]','["g3d.navPath"]'),
('actions not installed',G,'["g3d.cameraShake", "g3d.setCamera", "g3d.navigate"]','[]'),
('trust ignored',D,'trust: scene.trust, now:','trust: .app, now:'),
('rig keeps the old target',G,'        lastTarget = nil\n        rig = LoomCameraRig()\n',''),
]
M.append(('moved target not noticed',G,' && (dt > 0 || left.max() < 0.002)',''))
M.append(('arrived camera never rests',G,'(dt > 0 || left.max() < 0.002)','false'))
only=sys.argv[1:] 
for name,p,a,b in M:
    if only and not any(o in name for o in only): continue
    t=open(p).read()
    if t.count(a)!=1: print('BAD',name,t.count(a)); continue
    open(p,'w').write(t.replace(a,b))
    try:
        r=subprocess.run('swift test --filter "SceneDriverGameTests|SceneDriver3DTests"',shell=True,capture_output=True,text=True)
        o=r.stdout+r.stderr
        f=sorted(set(re.findall(r"error: \S*?\.?(test\w+)",o)))
        print(name,'->',f or ('COMPILE ERROR '+' '.join(re.findall(r'error: .*',o)[:2]) if 'error:' in o else 'SURVIVED'),flush=True)
    finally: open(p,'w').write(t)
