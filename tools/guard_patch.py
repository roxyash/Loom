"""guard_patch.py TREE : puts a switch around every guard of the finished tree, LOOM_GUARD=number takes that one out"""
import sys, os
os.chdir(sys.argv[1])
D='Devkit/desktop/Sources/LoomDesktop/'; R='Devkit/gpui/src/desktop/'
def edit(f, pairs):
    s=open(f).read()
    for a,c in pairs:
        assert s.count(a)==1,(f,a,s.count(a)); s=s.replace(a,c)
    open(f,'w').write(s)
open(D+'Guards.swift','w').write('''import Foundation

enum Guards {
    static let all = Set((ProcessInfo.processInfo.environment["LOOM_GUARD"] ?? "").split(separator: ",").compactMap { Int($0) })
    static func off(_ number: Int) -> Bool { all.contains(number) }
}

func on(_ number: Int, _ holds: Bool) -> Bool { holds || Guards.off(number) }
''')
edit(D+'RowBand.swift',[
("guard takesRows, canvas.t.isEven, !drawsAsideOfBand, let setting","guard on(1, takesRows), on(3, canvas.t.isEven), on(9, !drawsAsideOfBand), let setting"),
("let isKept = band.base == base && before &+ 1 == number && abs(dx - px) < 0.001 && abs(dy - py) < 0.001",
 "let isKept = band.base != nil && on(12, band.base?.setting == base.setting) && on(13, band.base?.visible == base.visible) && on(14, before &+ 1 == number) && on(16, abs(dx - px) < 0.001 && abs(dy - py) < 0.001)"),
("if isKept, !loop.isRevised {","if isKept, on(17, !loop.isRevised) {"),
("guard band.rowsSeen == 1, let row = band.row, row.animated.isEmpty, child !== pinned, isAlone(row.element, in: child) else","guard on(18, band.rowsSeen == 1), let row = band.row, on(20, row.animated.isEmpty), on(21, child !== pinned), on(22, isAlone(row.element, in: child)) else"),
("guard row.number == number, row.emoji.isEmpty, !row.pictures.contains(where: \\.next) else","guard on(25, row.number == number), on(79, row.emoji.isEmpty), on(26, !row.pictures.contains(where: \\.next)) else"),
("guard !entries[index].child.isRevised, entries[index].child !== pinned else","guard on(27, !entries[index].child.isRevised), on(28, entries[index].child !== pinned) else"),
("return !(isChanging && animations.displaces(e)) && transitions.leaving(before: e).isEmpty && transitions.leaving(lastIn: entries[index].child).isEmpty && !transitions.changes(e)",
 "return on(29, !(isChanging && animations.displaces(e))) && on(30, transitions.leaving(before: e).isEmpty) && on(31, transitions.leaving(lastIn: entries[index].child).isEmpty) && on(32, !transitions.changes(e))"),
("if hasNews, !entries[index].pictures.allSatisfy(isAnsweredAsBefore) { return false }","if hasNews, !on(33, entries[index].pictures.allSatisfy(isAnsweredAsBefore)) { return false }"),
("guard entries[index].picture == 0 || loom_image_keep(entries[index].picture) == entries[index].stamp else","guard on(34, entries[index].picture == 0 || loom_image_keep(entries[index].picture) == entries[index].stamp) else"),
("return entries[index].others.allSatisfy { loom_image_keep($0.id) == $0.stamp }","return on(35, entries[index].others.allSatisfy { loom_image_keep($0.id) == $0.stamp })"),
("guard isShown, entries[index].until >= turn, isStill || !entries[index].isCut && !entries[index].stays, !entries[index].keeps || keepsRow(entries[index].row!) else",
 "guard isShown, on(36, entries[index].until >= turn), isStill || on(37, !entries[index].isCut) && on(38, !entries[index].stays), on(39, !entries[index].keeps || keepsRow(entries[index].row!)) else"),
("if first >= 0, entries[last].end != entries[index].start { flush() }","if first >= 0, !on(40, entries[last].end == entries[index].start) { flush() }"),
("if isHeld, !entries[index].area.touches(visible, within: 60) {","if isHeld, !entries[index].area.touches(visible, within: Guards.off(41) ? -60 : 60) {"),
("            guard !replays(from, through: to) else { return }\n","            guard !replays(from, through: to), !Guards.off(42) else { return }\n"),
("        if picture.id == 0, picture.isPending != images.hostHandles(hosted.name) { return false }\n","        if picture.id == 0, !on(43, picture.isPending == images.hostHandles(hosted.name)) { return false }\n"),
("return shown?.next == nil && (picture.isHeld || shown?.id ?? 0 == picture.id)","return on(44, shown?.next == nil) && (on(45, shown?.id ?? 0 == picture.id) || picture.isHeld && !Guards.off(46))"),
("        guard row.notes.allSatisfy(\\.isHeld) else { return false }\n        row.notes","        guard on(47, row.notes.allSatisfy(\\.isHeld)) else { return false }\n        row.notes"),
("            if !row.isRenewed { row.setting = nil }\n","            if !row.isRenewed || Guards.off(48) { row.setting = nil }\n"),
("            while let e = node, e !== loop {\n","            while !Guards.off(49), let e = node, e !== loop {\n"),
("        loop.acceptRevision()\n","        if !Guards.off(50) { loop.acceptRevision() }\n"),
])
edit(D+'Painter.swift',[
("if openBand != nil, row.resumes <= turn, row.isSimple, !area.isInside(visible), !area.shared(visible).isEmpty, area.height < visible.height / 2, area.width <= visible.width {",
 "if on(51, openBand != nil), on(52, row.resumes <= turn), on(53, row.isSimple), !area.isInside(visible), on(54, !area.shared(visible).isEmpty), on(55, area.height < visible.height / 2 && area.width <= visible.width) {"),
("visible.wider(60 + area.width + area.height)","Guards.off(56) ? visible : visible.wider(60 + area.width + area.height)"),
("        defer { framePins = nil }\n","        defer { if !Guards.off(57) { framePins = nil } }\n"),
("guard e.kind == .forEach, e.layoutParentKind != .fits, showsInOrder(e) else { return false }","guard e.kind == .forEach, on(59, e.layoutParentKind != .fits), on(60, showsInOrder(e)) else { return false }"),
("if pinned?.moves(child) != true, look.isShown(cutting: false) { draw(child, look, canvas, visible) }","if on(61, pinned?.moves(child) != true), on(62, look.isShown(cutting: false)) { draw(child, look, canvas, visible) }"),
])
edit(D+'RowReplay.swift',[
("$0.value.turn == turn - 1 || held.contains(","$0.value.turn == turn - 1 || !Guards.off(63) && held.contains("),
("        rows.removeAll()\n        bands.removeAll()\n","        rows.removeAll()\n        if !Guards.off(64) { bands.removeAll() }\n"),
])
edit(D+'PointerReach.swift',[
("guard e.kind.isTransparent, !e.touched, let look","guard e.kind.isTransparent, on(65, !e.touched), let look"),
("return look.stamp == e.styleStamp && look.palette == type.generation && look","return on(66, look.stamp == e.styleStamp) && on(67, look.palette == type.generation) && look"),
])
edit(D+'Screen.swift',[
("let skipsRows = painter.swipes.isEmpty && painter.rowPins?.isFollowing != true","let skipsRows = on(68, painter.swipes.isEmpty) && on(69, painter.rowPins?.isFollowing != true)"),
("if pinned?.moves(child) != true, look.isShown(cutting: false), let found","if on(70, pinned?.moves(child) != true), on(71, look.isShown(cutting: false)), let found"),
("if e.kind == .forEach, painter.showsInOrder(e), e.layoutParentKind != .fits {","if e.kind == .forEach, on(72, painter.showsInOrder(e)), on(73, e.layoutParentKind != .fits) {"),
("RenderWindows.quietly(false, { emitted(name, args) })","RenderWindows.quietly(Guards.off(74), { emitted(name, args) })"),
("RenderWindows.quietly(false) { needsFlush?() }","RenderWindows.quietly(Guards.off(75)) { needsFlush?() }"),
("        if hasSliders, let e = hit(p,","        if on(77, hasSliders) && !Guards.off(78), let e = hit(p,"),
])
edit(D+'Glide.swift',[("RenderWindows.quietly(false) { runtime.perform","RenderWindows.quietly(Guards.off(76)) { runtime.perform")])
open(R+'guards.rs','w').write('''use std::sync::LazyLock;

static OFF: LazyLock<u32> = LazyLock::new(|| std::env::var("LOOM_GUARD").ok().and_then(|number| number.parse().ok()).unwrap_or(0));

pub fn is_off(number: u32) -> bool {
    *OFF == number
}

pub fn on(number: u32, holds: bool) -> bool {
    holds || is_off(number)
}
''')
s=open(R+'mod.rs').read(); s=s.replace("mod access;\n","mod access;\nmod guards;\n",1); open(R+'mod.rs','w').write(s)
edit(R+'stage/hidden.rs',[
("        if self.clip != next.clip || draw.opacity < 1. || draw.radii != Corners::default() || *bounds != draw.bounds {","        if !(on(101, self.clip == next.clip) && on(102, draw.opacity >= 1.) && on(103, draw.radii == Corners::default()) && on(104, *bounds == draw.bounds)) {"),
("        is_within(&as_painted(draw.bounds, scale), &as_painted(draw.image, scale)) && media::is_opaque(&draw.data)","        on(105, is_within(&as_painted(draw.bounds, scale), &as_painted(draw.image, scale))) && on(106, media::is_opaque(&draw.data))"),
("use crate::desktop::{blur::REACH, media};","use crate::desktop::{blur::REACH, guards::on, media};"),
])
edit(R+'stage/replay.rs',[
("use crate::desktop::{media::Draw,","use crate::desktop::{guards::{is_off, on}, media::Draw,"),
("if is_cut && !(crosses && !matches!(item.shape, Shape::Group(..))) {","if is_cut && !(on(107, crosses) && on(108, !matches!(item.shape, Shape::Group(..)))) {"),
("            if is_cut {\n                self.frame.cuts.push(","            if is_cut && !is_off(109) {\n                self.frame.cuts.push("),
("let mut is_same = from == start;","let mut is_same = on(111, from == start);"),
("is_same &= *scale == 1.;","is_same &= on(112, *scale == 1.);"),
("is_same &= clip == item.clip;","is_same &= on(113, clip == item.clip);"),
("whole &= !matches!(item.shape, Shape::Group(..));","whole &= on(115, !matches!(item.shape, Shape::Group(..)));"),
])
edit(R+'stage/ground.rs',[
("use gpui::","use crate::desktop::guards::{is_off, on};\nuse gpui::"),
("same >= now.count && same < now.count + LEAST","on(120, same >= now.count) && on(137, same < now.count + LEAST)"),
(".take_while(|item| is_plain(&item.shape))",".take_while(|item| is_off(119) || is_plain(&item.shape))"),
("        if count < start + LEAST {","        if count < start + if is_off(134) { 1 } else { LEAST } {"),
("        group::begin_frame();\n","        if !is_off(135) {\n            group::begin_frame();\n        }\n"),
("if a.stops != b.stops || !a.cycles.is_empty() || !b.cycles.is_empty() {","if !on(118, a.stops == b.stops) || !on(133, a.cycles.is_empty() && b.cycles.is_empty()) {"),
("if a.number == b.number.wrapping_add(1) { a.known","if on(116, a.number == b.number.wrapping_add(1)) { a.known"),
("*start as usize == at && a.items.get(*end as usize - 1) == b.items.get(*end as usize - 1)","*start as usize == at && on(117, a.items.get(*end as usize - 1) == b.items.get(*end as usize - 1))"),
("{ self.cursor == other.cursor }","{ on(121, self.cursor == other.cursor) }"),
])
edit(R+'window.rs',[("let ground = if window.is_a11y_active() { None }","let ground = if !super::guards::on(123, !window.is_a11y_active()) { None }")])
edit(R+'media.rs',[
("!self.painted && self.prepared.is_empty() && self.used.is_empty() && self.soft.is_empty() && self.texture.is_none() && (self.handle == 0 || self.pixels.is_some())",
 "super::guards::on(127, !self.painted) && super::guards::on(128, self.prepared.is_empty()) && super::guards::on(136, self.used.is_empty()) && super::guards::on(129, self.soft.is_empty()) && super::guards::on(130, self.texture.is_none()) && super::guards::on(131, self.handle == 0 || self.pixels.is_some())"),
("            if !std::mem::take(&mut media.keeps_all) {","            if super::guards::on(132, !std::mem::take(&mut media.keeps_all)) {"),
])
