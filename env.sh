export R=$HOME/r PATH=/opt/swift/usr/bin:$HOME/.cargo/bin:$PATH LOOM_HOST_AVX2=0 CARGO_PROFILE_RELEASE_STRIP=none
prep () 
{ 
    cd $R/tree-$1;
    git checkout -q -f --detach $2;
    git clean -fdq Devkit/gpui/src;
    d=Devkit/gpui/src/desktop;
    patch -s -p1 < ~/kit/tools/mark.patch;
    python3 -I ~/kit/tools/shots.py $d/window.rs $d/mod.rs && cp ~/kit/tools/shots.rs $d/shots.rs;
    rm -f $d/window.rs.orig;
    git status --short
}
