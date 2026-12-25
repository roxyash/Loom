# spell.sh LIBNAME TIMES : FieldSpellingTests against one library, several times
. ~/kit/env.sh; cd $R/tree-test/Devkit/desktop; for ((i=0;i<$2;i++)); do LD_LIBRARY_PATH=$R/so/$1 .build/debug/LoomDesktopPackageTests.xctest LoomDesktopTests.FieldSpellingTests 2>&1 | grep Executed | tail -1; done | sort | uniq -c | sed "s/^/$1 /"
