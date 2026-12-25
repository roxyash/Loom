export GIT_AUTHOR_NAME=roxyash GIT_COMMITTER_NAME=roxyash GIT_AUTHOR_EMAIL=47809943+roxyash@users.noreply.github.com GIT_COMMITTER_EMAIL=47809943+roxyash@users.noreply.github.com
set -e; cd ~/r; git -C /home/user/Loom worktree add -q -b check-cheap-6 ~/r/tree-six ce0d1e34; cd tree-six
A=Devkit/desktop/Sources/LoomDesktop/Animations.swift; m() { git log -1 --format=%s $1; }
git cherry-pick -n c7b984c0; sed -i 's/func moves(_ e: Element) -> Bool { found(e).map/func moves(_ e: Element) -> Bool { motions[ObjectIdentifier(e)].map/' $A; git commit -qam "$(m c7b984c0)"
git cherry-pick -n c2798858; git commit -qam "$(m c2798858)"
git cherry-pick -n d369741e; git commit -qam "$(m d369741e)"
git checkout 3a2c01c0 -- Devkit/desktop/Sources; git commit -qam "$(m 06d98061)"
git checkout 3a2c01c0 -- Devkit/desktop/Tests; git commit -qam "$(m cc942911)"
git log --format='%h %an %cn %s' --stat ce0d1e34..; echo "tree equal to 3a2c01c0: $(git diff 3a2c01c0 HEAD | wc -c) bytes differ"
