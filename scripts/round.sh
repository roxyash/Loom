# round.sh : library once, then Release of c and u and the tests of b side by side
bash ~/kit/ns.sh c bash ~/kit/lib.sh six; for t in b u; do mkdir -p ~/r/alt/$t/Devkit/gpui/target/release; cp ~/r/alt/c/Devkit/gpui/target/release/libloom_gpui.so ~/r/alt/$t/Devkit/gpui/target/release/; done
TAG=c bash ~/kit/ns.sh c bash ~/kit/app.sh six & TAG=u bash ~/kit/ns.sh u bash ~/kit/app.sh six & bash ~/kit/ns.sh b bash ~/kit/tests.sh Devkit/desktop tests-3 & wait; grep -h "error:" -A3 ~/r/log/app-[cu].log | head
