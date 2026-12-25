"""split6.py BASE TREE BRANCH : the finished tree as six readable commits, the last one is the tree itself"""
import subprocess, sys, os
base, tree, branch = sys.argv[1:4]
W = os.path.expanduser('~/r/split'); R = 'Devkit/gpui/src/desktop/'; D = 'Devkit/desktop/Sources/LoomDesktop/'
def git(*a, cwd=W):
    r = subprocess.run(['git', *a], cwd=cwd, capture_output=True, text=True)
    if r.returncode: raise SystemExit((a, r.stdout, r.stderr))
    return r.stdout
if not os.path.exists(W): git('worktree', 'add', '--detach', W, base, cwd='/home/user/Loom')
git('checkout', '-q', '-f', '-B', branch, base); git('clean', '-fdq', 'Devkit')
def final(f): return git('show', f'{tree}:{f}')
def now(f): return open(f'{W}/{f}').read()
def put(f, s): open(f'{W}/{f}', 'w').write(s)
def take(*fs):
    for f in fs: put(f, final(f))
def cut(s, *pairs):
    for a, b in pairs:
        assert s.count(a) == 1, (a, s.count(a)); s = s.replace(a, b)
    return s
def between(s, a, b): 
    assert s.count(a) == 1 and s.count(b) == 1, (a, b); i, j = s.index(a), s.index(b); assert i < j; return s[:i] + s[j:]
def commit(text): git('add', '-A'); git('commit', '-q', '-m', text); print(git('log', '-1', '--format=%h %s').strip())

take(R + 'stage/hidden.rs'); f = R + 'stage/replay.rs'; put(f, cut(now(f), ('\nfn is_within(', '\npub(super) fn is_within(')))
f = R + 'stage.rs'
put(f, cut(now(f), ('''                    match items.get(at + 1).and_then(|next| item.hidden_by(next, window.scale_factor())) {''', '''                    let next = items.get(at + 1);
                    if next.is_some_and(|next| item.is_under(next, window.scale_factor())) {
                        continue;
                    }
                    match next.and_then(|next| item.hidden_by(next, window.scale_factor())) {''')))
commit('A quad under an opaque picture of the same size is not drawn')

take(R + 'media.rs', R + 'media/pattern.rs', R + 'media/soft.rs')
commit('A kept picture is marked without its variants, one that is put away is only counted')

take('Devkit/desktop/Sources/CLoomHost/include/loom_host.h', R + 'stage/soft.rs')
f = R + 'stage/replay.rs'
s = between(final(f), '    #[test]\n    fn the_start_that_is_the_same_ends_at_the_first_change', '    #[test]\n    fn a_group_is_not_moved_across_the_edge')
put(f, cut(s, ('''    pub(super) fn number(&self) -> u32 {
        self.number
    }

''', ''), ('        let mut is_same = from == start;\n', ''), ('                is_same &= *scale == 1.;\n', ''), ('            is_same &= clip == item.clip;\n', ''),
('''        let end = self.frame.items.len();
        if is_same && end > from {
            self.frame.known.push((from as u32, end as u32));
        }
        Some(LoomStretch { start: from as u32, end: end as u32,''', '''        Some(LoomStretch { start: from as u32, end: self.frame.items.len() as u32,''')))
f = R + 'stage.rs'
put(f, cut(now(f), ('    cycles: Vec<cycle::Cycling>,\n    specks', '    cycles: Vec<cycle::Cycling>,\n    cuts: Vec<(u32, Bounds<Pixels>)>,\n    specks'), ('        self.cycles.clear();\n        self.specks', '        self.cycles.clear();\n        self.cuts.clear();\n        self.specks')))
commit('A row can be recorded whole and replayed across the edge of the window')

git('checkout', tree, '--', 'Devkit/gpui')
commit('The start of a scene that is as it was is kept as a view and not painted again')

take(D + 'PinnedHeaders.swift', D + 'PointerReach.swift')
f = D + 'Screen.swift'
put(f, cut(final(f), ('if let emitted, RenderWindows.quietly(false, { emitted(name, args) }) { return }', 'if let emitted, emitted(name, args) { return }'),
('        RenderWindows.quietly(false) { needsFlush?() }\n        RenderWindows.quietly { redraw() }\n', '        needsFlush?()\n        redraw()\n'),
('''        RenderWindows.quietly { scrollQuietly(p, dx: dx, dy: dy, precise: precise, isHeldBack: isHeldBack, modifiers: modifiers) }
    }

    private var hasSliders: Bool { document.memoized("hasSliders") { document.nodes.contains { $0.kind == .slider } } }

    private func scrollQuietly(_ p: CGPoint, dx: Double, dy: Double, precise: Bool, isHeldBack: Bool, modifiers: UInt32) -> Bool {
''', ''), ('    @discardableResult\n    func scroll(_ p: CGPoint, dx: Double, dy: Double, precise: Bool, isHeldBack', '''    private var hasSliders: Bool { document.memoized("hasSliders") { document.nodes.contains { $0.kind == .slider } } }

    @discardableResult
    func scroll(_ p: CGPoint, dx: Double, dy: Double, precise: Bool, isHeldBack''')))
f = D + 'Painter.swift'
put(f, cut(now(f), ('    var recording: RowRecording?\n', '    var recording: RowRecording?\n    var framePins: [ObjectIdentifier: PinnedRow?]?\n'),
('        startRows()\n        turnedSparks', '        framePins = [:]\n        defer { framePins = nil }\n        startRows()\n        turnedSparks'),
('    private func raises(_ e: Element) -> Bool {', '    func showsInOrder(_ e: Element) -> Bool { !raises(e) && !rowMoves.hasLifts }\n\n    private func raises(_ e: Element) -> Bool {')))
commit('The pinned header of a loop is worked out once per frame, a wheel passes over rows out of its reach')

git('checkout', tree, '--', '.')
commit('Rows of a loop that are as they were are replayed as one stretch')
assert not git('diff', tree, '--stat'), 'not the tree'
print('the same tree as', tree)
