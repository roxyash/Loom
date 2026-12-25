export R=~/r PATH=/opt/swift/usr/bin:$PATH CARGO_PROFILE_RELEASE_STRIP=none; cd /home/user/Loom
while [ $# -gt 1 ]; do ln -sfn ~/r/tree-main ~/r/tree-$1; ~/kit/tools/prepare.sh $2 $1 > ~/r/prepare-$1.out 2>&1; (~/r/go.sh $1 - &) ; shift 2; done
