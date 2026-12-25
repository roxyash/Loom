"""mut.py TREE : throwaway, CARRY_MUT=NAME takes one fix of check-wheel-6 out at run time"""
import sys; r=sys.argv[1]+"/Devkit/desktop/Sources/LoomDesktop/"
def edit(f, pairs):
    s=open(r+f).read()
    for a,b,n in pairs: assert s.count(a)==n,(f,a,s.count(a)); s=s.replace(a,b)
    open(r+f,"w").write(s)
edit("SceneCarry.swift",[
 ("final class SceneCarry {\n","let carryMut = ProcessInfo.processInfo.environment[\"CARRY_MUT\"] ?? \"\"\n\nfinal class SceneCarry {\n",1),
 ("            owners[piece.owner].painter?.animations.dropMotions(in: piece.element)\n","            if carryMut == \"left\" { owners[piece.owner].painter?.animations.forget(piece.element) } else { owners[piece.owner].painter?.animations.dropMotions(in: piece.element) }\n",1),
 ("        painter.carry.dropLeft()\n        guard let scroll","        if carryMut != \"left\" { painter.carry.dropLeft() }\n        guard let scroll",1),
])
edit("Painter.swift",[
 ("        if !isVisible { carry.rest() }\n","        if !isVisible, carryMut != \"outside\" { carry.rest() }\n",1),
 ("keyframeMasks(e, shown, bounds) {\n            carry.rest()\n","keyframeMasks(e, shown, bounds) {\n            if carryMut != \"outside\" { carry.rest() }\n",1),
 ("within: 60) || carry.isResuming","within: 60) || (carryMut == \"late\" ? carry.isLate : carry.isResuming)",1),
 ("within: margin) || carry.isResuming","within: margin) || (carryMut == \"late\" ? carry.isLate : carry.isResuming)",1),
 ("carry.newRows.isEmpty || !carry.isFlying(above: e) && carry","carry.newRows.isEmpty || (carryMut == \"rows\" || !carry.isFlying(above: e)) && carry",1),
 ("{ carry.keptPhotos.allSatisfy(endsOutside) }","{ carryMut == \"photos\" || carry.keptPhotos.allSatisfy(endsOutside) }",1),
])
