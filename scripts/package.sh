# release package of tree-test as in xplat.yml, without the second AVX2 library
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; export CARGO_TARGET_DIR=$R/rust-target; unset CARGO_PROFILE_RELEASE_STRIP
nice -n 10 ./package.sh; echo rc $? $(date +%T)
