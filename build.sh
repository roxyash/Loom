export PATH=/opt/swift/usr/bin:$PATH; cd /home/user/Loom
for p in "$@"; do nice -n 5 ~/kit/tools/prepare.sh $p > /tmp/prep-${p#* }.log 2>&1; echo "$p $? $(date)"; done
