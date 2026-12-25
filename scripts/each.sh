for c in 7dc362c0 2975549e 48cf8ad5 81034d21 8b3cc0b5; do cd ~/r/tree-var/Devkit/desktop
 for f in Sources/LoomDesktop/{Animations,BoxLook,Look,Painter}.swift Tests/LoomDesktopTests/{AnimationTests,StopMotionTests}.swift; do git -C /home/user/Loom show $c:Devkit/desktop/$f > $f; done
 echo "== $c"; bash ~/kit/var.sh $c "LoomDesktopTests.AnimationTests LoomDesktopTests.StopMotionTests"; done
