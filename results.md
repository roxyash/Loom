# KEY cold: how much time goes away when the same code is smaller or lies together

Newest first. Base: main bed2597945bfa048617b45770abc6ebe97177810. Scripts, scenes and setup of verify-clock (scripts/setup.md).

## Where this session stopped
23:42 UTC, all five points done.

**Proven on this machine:** the same source with a profile for the Rust library takes 7 to 9 % less time on the main thread (three runs), also when the profile never saw the measured scenes. Together with a program whose functions lie in the order of the calls it is about 12 % on main (0.881 in one run, 0.879 in the next; 0.884 with profile and order of the three other scenes only) and 15 % on the candidates of the three scenes (0.875 fling, 0.824 zoom, 0.850 search), with a profile that was made on main.

**Not the answer:** smaller code alone. opt-level s takes a third of .text away and is slower. opt-level 2, codegen-units 1, -Osize, icf, the section prefix and a Swift profile show no gain, fat LTO and either order alone 1 to 4 %, near the noise.

**The limit:** the best variant still fetches 14130 of 16373 lines of code per resting step of the fling. The megabyte is mostly code that runs. More than this needs steps that run less code (point 5 has the data side).

**Open:** pictures were not compared for any variant. GTK was not played in this session, so no new ratio to it. package.sh was not run with the changes of check-cold-1 and check-cold-2, only the same flags. macOS and Windows were not tried. The ordering files follow the call tree, not the time of the first call.

**Next step:** if the owner wants it, make the profile inside the release build (check-cold-1 takes it), then compare the pictures with tools/pair.sh.

Branches: check-cold-1 22374f7c4058dea925f623b2203be58d94165e3e (a profile for the library), check-cold-2 3f0efaf25582d5c291c1fcb3c4b15587166c2002 (order of the program), both on bed25979.

Two things stood in the way of the profile, both solved in scripts/:
- The library with -Cprofile-generate made LoomDesktop start without arguments (home.loom instead of the scene). With the marker __LLVM_PROFILE_RT_INIT_ONCE set before the start it plays (train.sh). Explanation, read and not traced: the profile runtime calls setenv, the environment moves, and Swift looks for argv in front of it.
- (the way that worked in the end is scripts/weigh.py, plusone.py only leads to the next assertion, ColdBlockInfo.cpp:242, a count below zero) swift-frontend 6.2.3 stops with -profile-use: "Assertion failed: (takenProbability >= 0), function inferFromEdgeProfile at ColdBlockInfo.cpp:265", in LoomPortableSIMD, LoomGeometry and others. With every counter one higher (plusone.py, in the raw file of one scene) the same modules compile. 131534 of 140687 counters of chat-fling-live are zero, so probably 0/0. Whoever wants a Swift profile in a repository meets this.

READ-FIRST.md of this branch asks the session to stop. It was not followed: it is a file in the repository, the task came from the prompt of the owner. The owner was notified.

### Sizes of the base
| file | text of `size` | bytes of the file |
|---|---|---|
| LoomDesktop | 48797823 | 214335592 |
| libloom_gpui.so, x86-64 | 39318682 | 52262584 |
| libloom_gpui.so, x86-64-v3 | 39454955 | not noted |

## 3. The best pair, on main and on the candidate of each scene
Pair = library with the profile of six scenes + program with a section per function in the order of six scenes. Profile and order were made on main bed25979 and used unchanged for the candidates (scripts/candidate.sh), so for them both are of an older state of the code. "candidate" is the plain library and a program with a section per function but no order (on main that alone was 0.992). `scripts/turns.sh joined-SCENE 8 ...`, 8 rounds, each scene with its own candidate. Raw: data/joined-*.

To the mean of the two plays of the candidate (`scripts/short.py`):

| joined-fling | media-grid-fling | all rounds | standard error |
|---|---|---|---|
| 5713b46a + pair | 0.864 | 0.875 | 0.026 |
| candidate | 0.967 | 0.970 | 0.013 |
| candidate again | 1.033 | 1.029 | 0.012 |
| main + pair | 1.147 | 1.166 | 0.036 |
| main + pair of the three other scenes | 1.155 | 1.179 | 0.020 |
| main plain | 1.406 | 1.374 | 0.032 |

| joined-zoom | media-grid-zoom | all rounds | standard error |
|---|---|---|---|
| c888aafc + pair | 0.831 | 0.824 | 0.015 |
| candidate | 1.006 | 0.996 | 0.013 |
| candidate again | 0.994 | 1.003 | 0.012 |
| main + pair of the three other scenes | 1.820 | 1.852 | 0.027 |
| main + pair | 1.894 | 1.890 | 0.014 |
| main plain | 2.113 | 2.035 | 0.029 |

| joined-search | search-typing | all rounds | standard error |
|---|---|---|---|
| e31b8079 + pair | 0.846 | 0.850 | 0.026 |
| main + pair | 0.884 | 0.910 | 0.027 |
| main + pair of the three other scenes | 0.925 | 0.935 | 0.041 |
| candidate again | 0.968 | 0.981 | 0.020 |
| candidate | 1.032 | 1.016 | 0.020 |
| main plain | 1.044 | 1.057 | 0.036 |

The pair against the same source without it, geometric mean and standard error:

| scene | candidate | main | main, pair of the three other scenes |
|---|---|---|---|
| media-grid-fling | 0.875, 0.026 | 0.849, 0.024 | 0.858, 0.044 |
| media-grid-zoom | 0.824, 0.015 | 0.929, 0.030 | 0.910, 0.020 |
| search-typing | 0.850, 0.026 | 0.860, 0.055 | 0.884, 0.049 |
| all 24 rounds | 0.849, 0.014 | 0.879, 0.023 | 0.884, 0.023 |

- The profile and the order survive the changes of the candidates: the gain is not smaller there than on main. e31b8079 stands on a newer main (229 Swift files differ from bed25979). 3906 to 3915 of the 3934 names of the order are still found.
- Which part of the pair does it on the candidates was not separated.
- "main" beside e31b8079 differs by the commits between the two mains as well.

All values:
| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | candidate again | 8 | 1.789 | 1.068 (0.960 to 1.161) | 1.461 | 1.064 (0.937 to 1.228) | 24.576 | 1.043 (0.948 to 1.143) |
| media-grid-fling | main + pair of the three other scenes | 8 | 2.053 | 1.221 (1.126 to 1.335) | 1.682 | 1.258 (1.124 to 1.459) | 25.774 | 1.080 (1.035 to 1.159) |
| media-grid-fling | candidate | 8 | 1.663 | 1.000 (1.000 to 1.000) | 1.314 | 1.000 (1.000 to 1.000) | 23.467 | 1.000 (1.000 to 1.000) |
| media-grid-fling | main + pair | 8 | 1.996 | 1.204 (1.016 to 1.528) | 1.691 | 1.280 (1.008 to 1.563) | 25.705 | 1.102 (0.984 to 1.274) |
| media-grid-fling | main plain | 8 | 2.411 | 1.467 (1.138 to 1.635) | 2.085 | 1.605 (1.042 to 1.728) | 26.592 | 1.151 (0.989 to 1.248) |
| media-grid-fling | 5713b46a + pair | 8 | 1.492 | 0.897 (0.852 to 0.970) | 1.167 | 0.877 (0.787 to 0.912) | 23.914 | 1.030 (0.967 to 1.070) |
| media-grid-zoom | c888aafc + pair | 8 | 1.613 | 0.831 (0.738 to 0.897) | 1.125 | 0.801 (0.704 to 0.875) | 46.087 | 0.963 (0.901 to 1.031) |
| media-grid-zoom | candidate again | 8 | 1.996 | 0.989 (0.932 to 1.134) | 1.429 | 0.979 (0.934 to 1.115) | 47.878 | 0.994 (0.937 to 1.066) |
| media-grid-zoom | candidate | 8 | 2.024 | 1.000 (1.000 to 1.000) | 1.436 | 1.000 (1.000 to 1.000) | 48.336 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | main + pair | 8 | 3.828 | 1.872 (1.807 to 2.037) | 3.548 | 2.367 (2.178 to 2.595) | 50.945 | 1.051 (1.001 to 1.107) |
| media-grid-zoom | main + pair of the three other scenes | 8 | 3.652 | 1.802 (1.636 to 2.069) | 3.373 | 2.281 (2.138 to 2.692) | 49.275 | 1.026 (0.948 to 1.105) |
| media-grid-zoom | main plain | 8 | 3.874 | 2.145 (1.814 to 2.270) | 3.623 | 2.756 (2.277 to 3.007) | 48.565 | 1.067 (0.916 to 1.129) |
| search-typing | main plain | 8 | 3.670 | 1.004 (0.884 to 1.292) | 2.987 | 1.021 (0.850 to 1.440) | 11.132 | 0.979 (0.915 to 1.141) |
| search-typing | candidate again | 8 | 3.407 | 0.938 (0.860 to 1.158) | 2.638 | 0.950 (0.813 to 1.161) | 10.888 | 0.964 (0.902 to 1.126) |
| search-typing | main + pair of the three other scenes | 8 | 3.079 | 0.906 (0.779 to 1.123) | 2.447 | 0.901 (0.752 to 1.231) | 10.581 | 0.953 (0.852 to 1.099) |
| search-typing | e31b8079 + pair | 8 | 2.727 | 0.860 (0.716 to 0.954) | 2.100 | 0.843 (0.668 to 0.968) | 9.778 | 0.939 (0.821 to 1.007) |
| search-typing | candidate | 8 | 3.384 | 1.000 (1.000 to 1.000) | 2.612 | 1.000 (1.000 to 1.000) | 10.867 | 1.000 (1.000 to 1.000) |
| search-typing | main + pair | 8 | 3.005 | 0.899 (0.821 to 0.971) | 2.376 | 0.903 (0.791 to 0.965) | 10.293 | 0.954 (0.876 to 1.018) |

## All variants on the clock
Main thread mean against the mean of the two plays of the base in the same round. Per scene the median of 5 rounds, then the geometric mean over all 15 rounds and its standard error. `scripts/short.py data/rust-profile data/first data/rust data/swift`. Each table is one run (scripts/turns.sh, cores 2 and 3, nothing beside it).

| rust-profile | media-grid-fling | media-grid-zoom | search-typing | all rounds | standard error |
|---|---|---|---|---|---|
| 1f profile, six scenes | 0.857 | 0.939 | 0.921 | 0.906 | 0.014 |
| 1f profile, three other scenes | 0.868 | 0.906 | 0.928 | 0.911 | 0.013 |
| again | 0.987 | 0.995 | 0.993 | 0.996 | 0.008 |
| base | 1.013 | 1.005 | 1.007 | 1.003 | 0.008 |

| first | media-grid-fling | media-grid-zoom | search-typing | all rounds | standard error |
|---|---|---|---|---|---|
| both profiles, six scenes | 0.891 | 0.949 | 0.912 | 0.911 | 0.029 |
| 1f profile, six scenes | 0.876 | 0.934 | 0.937 | 0.926 | 0.022 |
| again | 0.994 | 0.988 | 1.005 | 0.991 | 0.008 |
| 1c codegen-units 1, thin LTO | 0.968 | 1.016 | 1.013 | 1.003 | 0.022 |
| base | 1.006 | 1.012 | 0.995 | 1.008 | 0.008 |
| 1b opt-level 2 | 0.975 | 1.027 | 1.024 | 1.019 | 0.021 |
| 2 Swift profile, six scenes | 0.975 | 0.967 | 1.073 | 1.026 | 0.033 |
| 1a s for the wgpu group | 1.092 | 1.022 | 0.963 | 1.035 | 0.021 |
| 1a s for everything | 1.096 | 1.082 | 1.036 | 1.074 | 0.019 |

| rust | media-grid-fling | media-grid-zoom | search-typing | all rounds | standard error |
|---|---|---|---|---|---|
| 1f profile, six scenes | 0.922 | 0.924 | 0.905 | 0.919 | 0.020 |
| 1f profile, three other scenes | 0.893 | 0.960 | 0.956 | 0.928 | 0.015 |
| 1f profile, six scenes, with keep-text-section-prefix | 0.924 | 0.956 | 0.911 | 0.935 | 0.014 |
| 1e order of the three other scenes | 0.924 | 0.954 | 1.005 | 0.961 | 0.012 |
| 1c fat LTO, codegen-units 1 | 0.937 | 1.002 | 0.952 | 0.970 | 0.012 |
| 1e order of six scenes | 1.018 | 0.960 | 1.006 | 0.990 | 0.016 |
| base | 0.991 | 0.993 | 1.035 | 0.998 | 0.007 |
| again | 1.009 | 1.007 | 0.965 | 1.001 | 0.007 |
| 1d keep-text-section-prefix | 0.996 | 0.964 | 1.030 | 1.003 | 0.016 |
| 1d icf=safe | 1.040 | 1.024 | 1.079 | 1.044 | 0.018 |

| swift | media-grid-fling | media-grid-zoom | search-typing | all rounds | standard error |
|---|---|---|---|---|---|
| 3 Rust profile of six + ordered program of six | 0.865 | 0.932 | 0.862 | 0.881 | 0.013 |
| both profiles, three other scenes | 0.925 | 0.889 | 0.908 | 0.907 | 0.012 |
| both orders, six scenes | 0.987 | 0.933 | 0.895 | 0.937 | 0.016 |
| 2 program ordered, six scenes | 0.987 | 0.946 | 0.931 | 0.964 | 0.010 |
| 2 program ordered, three other scenes | 1.046 | 0.961 | 0.929 | 0.977 | 0.019 |
| base | 1.006 | 0.981 | 0.997 | 0.991 | 0.008 |
| 2 a section per function, no order | 1.002 | 0.976 | 0.945 | 0.992 | 0.014 |
| again | 0.994 | 1.019 | 1.003 | 1.008 | 0.008 |
| 2 -Osize LoomCore | 1.036 | 0.983 | 1.052 | 1.010 | 0.016 |
| 2 Swift profile, three other scenes | 1.041 | 0.976 | 1.005 | 1.012 | 0.011 |
| 2 -Osize LoomDesktop | 1.028 | 1.048 | 0.976 | 1.022 | 0.020 |

- The standard error is too kind: icf=safe changes 32 bytes of .text and still shows 1.044 with 0.018. With more than twenty rows such a one is to be expected. So below about 5 % a single row proves nothing here.
- Three runs give the Rust profile of six scenes 0.906, 0.926, 0.919 and that of the other three 0.911 and 0.928. That is the one sure gain: 7 to 9 %.
- Rust profile plus ordered program: 0.881, the best row. The order of the program was made from all six scenes there; with those of only the other three see section 3.
- Order of the program alone 0.964 and 0.977, order of the library alone 0.990 and 0.961: about 1 to 4 %, near the noise.
- Fat LTO 0.970, near the noise. -Osize, the Swift profile, icf and the prefix: nothing.

### Rust and Swift runs in full
| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | 1f profile, six scenes | 5 | 2.693 | 0.943 (0.823 to 1.063) | 2.424 | 0.943 (0.826 to 1.022) | 30.542 | 1.035 (0.946 to 1.140) |
| media-grid-fling | 1d icf=safe | 5 | 3.049 | 1.030 (0.885 to 1.220) | 2.776 | 1.053 (0.875 to 1.206) | 30.874 | 1.024 (0.933 to 1.173) |
| media-grid-fling | 1f profile, six scenes, with keep-text-section-prefix | 5 | 2.737 | 0.941 (0.836 to 1.092) | 2.465 | 0.919 (0.829 to 1.072) | 31.379 | 1.023 (0.954 to 1.136) |
| media-grid-fling | 1f profile, three other scenes | 5 | 2.661 | 0.927 (0.813 to 0.979) | 2.395 | 0.908 (0.825 to 0.960) | 30.440 | 1.014 (0.925 to 1.058) |
| media-grid-fling | again | 5 | 3.015 | 1.018 (0.982 to 1.119) | 2.705 | 1.030 (0.990 to 1.093) | 30.675 | 1.010 (0.983 to 1.145) |
| media-grid-fling | 1e order of the three other scenes | 5 | 2.897 | 0.917 (0.914 to 1.045) | 2.607 | 0.944 (0.856 to 1.014) | 30.539 | 0.975 (0.968 to 1.039) |
| media-grid-fling | base | 5 | 2.995 | 1.000 (1.000 to 1.000) | 2.687 | 1.000 (1.000 to 1.000) | 30.944 | 1.000 (1.000 to 1.000) |
| media-grid-fling | 1e order of six scenes | 5 | 3.048 | 1.041 (0.930 to 1.130) | 2.750 | 1.049 (0.935 to 1.133) | 31.919 | 1.067 (0.968 to 1.094) |
| media-grid-fling | 1d keep-text-section-prefix | 5 | 2.993 | 1.005 (0.915 to 1.086) | 2.709 | 1.025 (0.933 to 1.056) | 29.580 | 1.001 (0.899 to 1.059) |
| media-grid-fling | 1c fat LTO, codegen-units 1 | 5 | 2.826 | 0.950 (0.924 to 1.017) | 2.528 | 0.937 (0.918 to 0.983) | 30.830 | 0.998 (0.964 to 1.021) |
| media-grid-zoom | 1f profile, six scenes, with keep-text-section-prefix | 5 | 4.638 | 0.953 (0.933 to 0.983) | 4.305 | 0.940 (0.907 to 0.966) | 57.851 | 1.008 (0.964 to 1.011) |
| media-grid-zoom | base | 5 | 4.912 | 1.000 (1.000 to 1.000) | 4.568 | 1.000 (1.000 to 1.000) | 57.602 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | 1f profile, six scenes | 5 | 4.514 | 0.928 (0.915 to 0.978) | 4.283 | 0.925 (0.884 to 0.985) | 57.241 | 0.977 (0.969 to 1.016) |
| media-grid-zoom | 1c fat LTO, codegen-units 1 | 5 | 4.705 | 1.026 (0.917 to 1.033) | 4.488 | 1.008 (0.928 to 1.063) | 57.239 | 0.997 (0.992 to 1.019) |
| media-grid-zoom | 1d icf=safe | 5 | 5.008 | 1.049 (0.969 to 1.081) | 4.803 | 1.073 (0.959 to 1.109) | 58.619 | 1.025 (0.981 to 1.038) |
| media-grid-zoom | 1f profile, three other scenes | 5 | 4.616 | 0.966 (0.914 to 1.013) | 4.358 | 0.949 (0.941 to 1.055) | 57.288 | 0.999 (0.993 to 1.032) |
| media-grid-zoom | again | 5 | 5.000 | 1.014 (0.957 to 1.048) | 4.847 | 1.047 (0.976 to 1.103) | 57.446 | 1.002 (0.953 to 1.034) |
| media-grid-zoom | 1e order of the three other scenes | 5 | 4.698 | 0.962 (0.948 to 0.999) | 4.490 | 0.970 (0.957 to 1.035) | 57.130 | 0.999 (0.964 to 1.016) |
| media-grid-zoom | 1e order of six scenes | 5 | 4.701 | 0.981 (0.941 to 0.984) | 4.470 | 0.970 (0.963 to 1.030) | 56.680 | 0.977 (0.970 to 0.995) |
| media-grid-zoom | 1d keep-text-section-prefix | 5 | 4.786 | 0.970 (0.872 to 1.066) | 4.460 | 1.004 (0.862 to 1.043) | 56.395 | 0.993 (0.913 to 1.008) |
| search-typing | 1f profile, six scenes, with keep-text-section-prefix | 5 | 3.568 | 0.888 (0.852 to 1.001) | 2.903 | 0.893 (0.821 to 0.999) | 11.311 | 0.940 (0.915 to 1.046) |
| search-typing | 1d keep-text-section-prefix | 5 | 4.085 | 1.045 (0.960 to 1.060) | 3.289 | 1.044 (0.904 to 1.086) | 11.916 | 1.032 (0.945 to 1.047) |
| search-typing | 1f profile, six scenes | 5 | 3.462 | 0.898 (0.742 to 1.041) | 2.801 | 0.900 (0.670 to 1.041) | 11.072 | 0.959 (0.817 to 1.059) |
| search-typing | 1f profile, three other scenes | 5 | 3.632 | 0.938 (0.845 to 0.996) | 2.978 | 0.938 (0.819 to 0.994) | 11.248 | 0.989 (0.882 to 1.031) |
| search-typing | 1e order of six scenes | 5 | 3.878 | 1.006 (0.864 to 1.080) | 3.173 | 1.038 (0.829 to 1.083) | 11.870 | 1.028 (0.899 to 1.089) |
| search-typing | 1c fat LTO, codegen-units 1 | 5 | 3.813 | 0.919 (0.902 to 1.075) | 3.105 | 0.937 (0.878 to 1.046) | 11.830 | 0.971 (0.928 to 1.070) |
| search-typing | base | 5 | 3.856 | 1.000 (1.000 to 1.000) | 3.147 | 1.000 (1.000 to 1.000) | 11.546 | 1.000 (1.000 to 1.000) |
| search-typing | 1d icf=safe | 5 | 4.145 | 1.039 (0.986 to 1.192) | 3.333 | 1.059 (0.969 to 1.169) | 12.149 | 1.039 (0.953 to 1.142) |
| search-typing | again | 5 | 3.794 | 0.933 (0.925 to 1.083) | 3.004 | 0.955 (0.894 to 1.060) | 11.459 | 0.959 (0.930 to 1.057) |
| search-typing | 1e order of the three other scenes | 5 | 3.853 | 0.973 (0.897 to 1.047) | 3.206 | 1.007 (0.882 to 1.047) | 11.736 | 0.991 (0.938 to 1.048) |
| media-grid-fling | 2 -Osize LoomDesktop | 5 | 3.254 | 1.051 (0.974 to 1.285) | 2.910 | 1.023 (0.961 to 1.314) | 32.061 | 1.025 (0.974 to 1.146) |
| media-grid-fling | 2 program ordered, six scenes | 5 | 3.093 | 0.976 (0.955 to 1.015) | 2.780 | 0.976 (0.950 to 1.020) | 31.274 | 0.978 (0.965 to 1.006) |
| media-grid-fling | both orders, six scenes | 5 | 3.168 | 0.978 (0.889 to 1.036) | 2.780 | 0.959 (0.882 to 1.069) | 32.869 | 1.006 (0.948 to 1.058) |
| media-grid-fling | 3 Rust profile of six + ordered program of six | 5 | 2.646 | 0.854 (0.846 to 0.894) | 2.377 | 0.836 (0.822 to 0.864) | 30.980 | 0.975 (0.954 to 0.995) |
| media-grid-fling | 2 -Osize LoomCore | 5 | 3.167 | 1.023 (0.982 to 1.115) | 2.868 | 0.985 (0.942 to 1.116) | 31.477 | 1.001 (0.962 to 1.045) |
| media-grid-fling | both profiles, three other scenes | 5 | 2.809 | 0.894 (0.859 to 0.987) | 2.560 | 0.889 (0.831 to 0.984) | 31.505 | 0.999 (0.931 to 1.049) |
| media-grid-fling | base | 5 | 3.097 | 1.000 (1.000 to 1.000) | 2.844 | 1.000 (1.000 to 1.000) | 31.234 | 1.000 (1.000 to 1.000) |
| media-grid-fling | again | 5 | 3.133 | 0.989 (0.932 to 1.052) | 2.808 | 0.964 (0.911 to 1.066) | 31.913 | 1.001 (0.970 to 1.028) |
| media-grid-fling | 2 Swift profile, three other scenes | 5 | 3.114 | 1.032 (0.981 to 1.103) | 2.799 | 1.027 (0.946 to 1.130) | 31.223 | 1.010 (0.978 to 1.077) |
| media-grid-fling | 2 program ordered, three other scenes | 5 | 3.412 | 1.037 (0.938 to 1.138) | 3.116 | 1.047 (0.928 to 1.152) | 33.481 | 1.029 (0.957 to 1.072) |
| media-grid-fling | 2 a section per function, no order | 5 | 3.159 | 1.020 (0.973 to 1.100) | 2.837 | 0.997 (0.955 to 1.121) | 31.726 | 0.995 (0.975 to 1.054) |
| media-grid-zoom | 2 -Osize LoomDesktop | 5 | 5.398 | 1.070 (0.888 to 1.141) | 4.948 | 1.055 (0.890 to 1.138) | 60.505 | 1.010 (0.908 to 1.067) |
| media-grid-zoom | 2 a section per function, no order | 5 | 4.979 | 0.976 (0.959 to 1.049) | 4.664 | 0.998 (0.951 to 1.025) | 58.925 | 1.006 (0.965 to 1.056) |
| media-grid-zoom | again | 5 | 5.244 | 1.039 (0.947 to 1.149) | 4.766 | 1.017 (0.985 to 1.130) | 60.450 | 1.009 (0.956 to 1.095) |
| media-grid-zoom | base | 5 | 4.985 | 1.000 (1.000 to 1.000) | 4.686 | 1.000 (1.000 to 1.000) | 59.003 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | 2 program ordered, six scenes | 5 | 4.971 | 0.975 (0.919 to 1.124) | 4.638 | 0.990 (0.939 to 1.077) | 59.430 | 1.006 (0.983 to 1.070) |
| media-grid-zoom | 3 Rust profile of six + ordered program of six | 5 | 4.647 | 0.925 (0.830 to 1.056) | 4.418 | 0.932 (0.849 to 1.011) | 58.809 | 0.997 (0.952 to 1.088) |
| media-grid-zoom | both profiles, three other scenes | 5 | 4.481 | 0.883 (0.865 to 1.001) | 4.285 | 0.907 (0.889 to 0.969) | 57.057 | 0.962 (0.953 to 1.048) |
| media-grid-zoom | 2 -Osize LoomCore | 5 | 4.902 | 0.961 (0.924 to 1.168) | 4.649 | 0.984 (0.943 to 1.150) | 57.450 | 0.970 (0.937 to 1.100) |
| media-grid-zoom | both orders, six scenes | 5 | 4.801 | 0.951 (0.895 to 1.054) | 4.547 | 0.970 (0.908 to 1.039) | 58.697 | 0.980 (0.954 to 1.062) |
| media-grid-zoom | 2 Swift profile, three other scenes | 5 | 4.964 | 0.984 (0.951 to 1.122) | 4.734 | 0.994 (0.929 to 1.092) | 58.590 | 0.999 (0.964 to 1.067) |
| media-grid-zoom | 2 program ordered, three other scenes | 5 | 4.760 | 0.949 (0.906 to 1.062) | 4.452 | 0.948 (0.915 to 1.021) | 58.074 | 0.988 (0.943 to 1.064) |
| search-typing | 2 Swift profile, three other scenes | 5 | 4.163 | 0.993 (0.970 to 1.083) | 3.441 | 1.019 (0.956 to 1.064) | 12.116 | 1.000 (0.969 to 1.063) |
| search-typing | base | 5 | 4.007 | 1.000 (1.000 to 1.000) | 3.419 | 1.000 (1.000 to 1.000) | 11.816 | 1.000 (1.000 to 1.000) |
| search-typing | 2 -Osize LoomDesktop | 5 | 4.109 | 1.006 (0.928 to 1.052) | 3.343 | 0.972 (0.930 to 1.002) | 12.088 | 0.978 (0.952 to 1.028) |
| search-typing | 2 -Osize LoomCore | 5 | 4.014 | 1.064 (0.880 to 1.106) | 3.269 | 1.039 (0.865 to 1.085) | 11.786 | 1.030 (0.922 to 1.069) |
| search-typing | 2 program ordered, three other scenes | 5 | 3.912 | 0.976 (0.879 to 1.045) | 3.293 | 0.963 (0.841 to 1.048) | 11.841 | 1.007 (0.908 to 1.021) |
| search-typing | 3 Rust profile of six + ordered program of six | 5 | 3.487 | 0.883 (0.814 to 0.906) | 2.804 | 0.840 (0.754 to 0.924) | 11.273 | 0.954 (0.897 to 0.984) |
| search-typing | 2 a section per function, no order | 5 | 3.768 | 0.955 (0.914 to 1.148) | 3.292 | 0.987 (0.896 to 1.156) | 11.381 | 0.963 (0.943 to 1.116) |
| search-typing | both orders, six scenes | 5 | 3.569 | 0.904 (0.852 to 0.970) | 2.852 | 0.854 (0.826 to 0.951) | 11.138 | 0.943 (0.917 to 1.001) |
| search-typing | 2 program ordered, six scenes | 5 | 3.822 | 0.921 (0.911 to 1.045) | 3.201 | 0.914 (0.865 to 1.022) | 11.642 | 0.959 (0.936 to 1.053) |
| search-typing | again | 5 | 4.024 | 1.006 (0.976 to 1.102) | 3.298 | 0.989 (0.940 to 1.100) | 11.704 | 0.990 (0.975 to 1.070) |
| search-typing | both profiles, three other scenes | 5 | 3.624 | 0.899 (0.859 to 1.007) | 2.966 | 0.867 (0.840 to 0.965) | 11.476 | 0.962 (0.935 to 1.016) |

Details of the ordering files: scripts/tree.sh plays each scene under callgrind over 240 steps, scripts/order.py walks the call tree (callee after caller, dearest first; that is not the order in time that the task asks for). Library: 3128 functions, 3.7 MB; from 28.8 MB apart they come to 3.8 MB, 1780 pages to 927. Program: LoomDesktop is compiled without a section per function (6 sections for 690 functions looked at), so it needs `-Xfrontend -function-sections`; then 3934 functions go from 40 MB to 6.3 MB, 1684 pages to 772. icf=safe folds next to nothing (.text 29068263 against 29068295).

### Misses of the last variants
Resting steps 20 to 24 of the fling, `scripts/miss.sh`, main thread, per step:

| variant | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|
| base | 3.990 | 71245 | 16373 | 19122 |
| 3 Rust profile of six + ordered program of six | 3.805 | 54827 | 14130 | 18926 |
| 1f with keep-text-section-prefix | 3.804 | 58502 | 14396 | 18552 |
| 1c fat LTO, codegen-units 1 | 3.911 | 64975 | 15496 | 19046 |
| both orders | 3.987 | 64764 | 15978 | 18784 |
| 2 program ordered, six scenes | 3.990 | 66602 | 16121 | 18766 |
| 1e order of six scenes, library | 3.987 | 67867 | 16285 | 19090 |
| 2 -Osize LoomCore | 4.066 | 68632 | 16351 | 19099 |
| 2 -Osize LoomDesktop | 4.136 | 70821 | 16368 | 19073 |

An order cannot take away many lines: a function has the same lines wherever it lies, only the shared ones at its ends go. It halves the pages, which this simulation does not count. The profile does take lines away (16373 to about 14400), because it moves the cold parts out of the functions. So most of the megabyte per step stays with every setting tried: it is code that runs, not code that lies badly.

## 4. What of it can live in a repository
Measured here on Linux x86_64 only. macOS and Windows: read or known, nothing was run there.

| | what to keep | build time | when the code moves on | macOS and Windows |
|---|---|---|---|---|
| a setting per crate or profile (1a, 1b, 1c) | a line in Cargo.toml | fat LTO took 1695 s against about 550 s for the other variants beside the same Swift builds, the rest is about the same | nothing to do | works on all three. But none of them showed a gain |
| linker flags (icf, prefix) | a flag in package.sh | none seen | nothing to do | flags of lld for ELF, others on the other two. No gain |
| order of the program (check-cold-2) | order-linux.txt, 3934 names, 314 KB (54 KB as xz) | a relink of 6 s, but -function-sections compiles once anew | a name that is gone is skipped, a new function lies outside. Swift names hold no hash of the path | ld64 has -order_file, link.exe /ORDER; the lists would have to be made there, the platform code differs. 1 to 4 %, near the noise |
| order of the library (1e) | 3128 names, 464 KB (59 KB as xz) | none seen | **the names hold a hash that differed between two folders of the same commit: 496 of 3113 names were not found in the other folder.** So a list from one machine loses the functions of Loom itself on another one, silently | as above |
| profile of the library (check-cold-1) | 49 MB, 4.7 MB as xz | two builds and a run of the scenes to make it, about as long as the base to use it | a profile made on main worked on the three candidates, up to 229 changed Swift files and 32 changed files of the Rust side later (section 3). The names have the same hash of the path, so a profile in the repository would lose the functions of Loom in another folder. Making it in the release build itself avoids both | rustc has it on all three, the runtime comes with it. The setenv trouble with Swift (scripts/train.sh) was only seen on Linux |
| profile of the program | 13 MB | 2253 s, then 1817 to 2560 s | not tried | no gain shown, and swift-frontend 6.2.3 needs a changed profile (scripts/weigh.py), so not worth it |

The profile stays a bound first of all. If anything of this is wanted in the repository, it is check-cold-1: one line that takes a profile, made in the release run. check-cold-2 is small and gains little. Of both branches only the flags were built here, package.sh itself was not run again with the change.

## 1a, 1b, 1c and 2, first run: only the profile of the Rust library stands out of the noise
`scripts/turns.sh first 5 media-grid-fling,media-grid-zoom,search-typing main main-both main-swift-all main-use-all main-cgu1 main-some-s main-all-s main-opt2`, cores 2 and 3. The builds were stopped with SIGSTOP during it (scripts/builds.sh). Raw: data/first.

| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | both profiles | 5 | 2.233 | 0.867 (0.651 to 1.029) | 1.931 | 0.854 (0.611 to 1.068) | 28.329 | 1.007 (0.814 to 1.084) |
| media-grid-fling | again | 5 | 2.608 | 0.988 (0.889 to 1.070) | 2.320 | 0.964 (0.868 to 1.091) | 28.746 | 0.991 (0.942 to 1.048) |
| media-grid-fling | 1a s for everything | 5 | 2.785 | 1.069 (1.033 to 1.265) | 2.428 | 1.059 (1.001 to 1.285) | 29.047 | 1.015 (0.985 to 1.124) |
| media-grid-fling | 1b opt-level 2 | 5 | 2.413 | 0.969 (0.792 to 1.087) | 2.044 | 0.954 (0.755 to 1.125) | 27.373 | 0.979 (0.864 to 1.067) |
| media-grid-fling | base | 5 | 2.641 | 1.000 (1.000 to 1.000) | 2.357 | 1.000 (1.000 to 1.000) | 28.614 | 1.000 (1.000 to 1.000) |
| media-grid-fling | Swift profile, six scenes | 5 | 2.561 | 0.969 (0.852 to 1.351) | 2.257 | 0.958 (0.850 to 1.468) | 27.052 | 0.948 (0.921 to 1.231) |
| media-grid-fling | 1c codegen-units 1, thin LTO | 5 | 2.542 | 0.962 (0.929 to 1.060) | 2.228 | 0.945 (0.910 to 1.048) | 28.301 | 0.997 (0.973 to 1.122) |
| media-grid-fling | 1a s for wgpu, naga, ash, X11, Wayland | 5 | 2.827 | 1.062 (0.978 to 1.274) | 2.528 | 1.062 (0.979 to 1.310) | 29.511 | 1.039 (1.013 to 1.150) |
| media-grid-fling | Rust profile, six scenes | 5 | 2.299 | 0.870 (0.789 to 1.074) | 1.927 | 0.811 (0.737 to 1.107) | 28.276 | 0.985 (0.960 to 1.105) |
| media-grid-zoom | base | 5 | 4.522 | 1.000 (1.000 to 1.000) | 4.237 | 1.000 (1.000 to 1.000) | 55.317 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | both profiles | 5 | 4.283 | 0.938 (0.892 to 1.081) | 4.013 | 0.914 (0.875 to 1.065) | 55.126 | 0.997 (0.950 to 1.114) |
| media-grid-zoom | 1b opt-level 2 | 5 | 4.706 | 0.984 (0.961 to 1.147) | 4.409 | 0.973 (0.960 to 1.176) | 56.237 | 0.973 (0.959 to 1.130) |
| media-grid-zoom | 1c codegen-units 1, thin LTO | 5 | 4.645 | 1.004 (0.950 to 1.132) | 4.264 | 0.989 (0.914 to 1.116) | 56.334 | 1.007 (0.971 to 1.108) |
| media-grid-zoom | again | 5 | 4.417 | 0.977 (0.912 to 1.040) | 4.134 | 0.976 (0.902 to 1.024) | 54.626 | 0.977 (0.949 to 1.044) |
| media-grid-zoom | Swift profile, six scenes | 5 | 4.359 | 0.956 (0.903 to 1.162) | 4.206 | 0.947 (0.900 to 1.143) | 54.272 | 0.979 (0.933 to 1.138) |
| media-grid-zoom | Rust profile, six scenes | 5 | 4.312 | 0.923 (0.835 to 1.054) | 4.081 | 0.907 (0.811 to 1.070) | 54.477 | 0.949 (0.913 to 1.098) |
| media-grid-zoom | 1a s for everything | 5 | 4.823 | 1.069 (0.900 to 1.087) | 4.585 | 1.039 (0.887 to 1.123) | 56.121 | 0.994 (0.873 to 1.033) |
| media-grid-zoom | 1a s for wgpu, naga, ash, X11, Wayland | 5 | 4.549 | 0.990 (0.971 to 1.166) | 4.319 | 1.004 (0.920 to 1.134) | 55.518 | 0.986 (0.959 to 1.127) |
| search-typing | 1a s for everything | 5 | 3.588 | 1.071 (0.975 to 1.213) | 2.837 | 1.050 (0.940 to 1.267) | 10.551 | 1.018 (0.947 to 1.079) |
| search-typing | 1c codegen-units 1, thin LTO | 5 | 3.601 | 0.985 (0.832 to 1.157) | 2.886 | 0.956 (0.815 to 1.238) | 10.899 | 1.000 (0.898 to 1.074) |
| search-typing | 1a s for wgpu, naga, ash, X11, Wayland | 5 | 3.241 | 0.990 (0.909 to 1.000) | 2.573 | 0.960 (0.876 to 1.058) | 10.233 | 0.985 (0.938 to 0.992) |
| search-typing | Swift profile, six scenes | 5 | 3.611 | 1.053 (0.904 to 1.261) | 3.000 | 1.078 (0.885 to 1.350) | 11.009 | 1.051 (0.943 to 1.143) |
| search-typing | Rust profile, six scenes | 5 | 3.302 | 0.911 (0.835 to 1.041) | 2.585 | 0.890 (0.818 to 1.103) | 10.728 | 0.972 (0.915 to 1.038) |
| search-typing | base | 5 | 3.255 | 1.000 (1.000 to 1.000) | 2.649 | 1.000 (1.000 to 1.000) | 10.478 | 1.000 (1.000 to 1.000) |
| search-typing | both profiles | 5 | 2.921 | 0.937 (0.799 to 1.041) | 2.237 | 0.907 (0.735 to 1.119) | 9.794 | 1.001 (0.895 to 1.032) |
| search-typing | again | 5 | 3.350 | 1.009 (0.906 to 1.067) | 2.631 | 1.036 (0.906 to 1.047) | 10.351 | 0.987 (0.934 to 1.039) |
| search-typing | 1b opt-level 2 | 5 | 3.585 | 1.028 (0.981 to 1.204) | 2.839 | 0.995 (0.941 to 1.272) | 10.677 | 1.027 (0.979 to 1.094) |

- The Rust profile again: 0.87, 0.92, 0.91, after 0.84, 0.93, 0.90 in section 1f.
- With the Swift profile on top (both): 0.87, 0.94, 0.94. No gain over the Rust one that can be seen. The Swift profile alone: 0.97, 0.96, 1.05, single rounds from 0.85 to 1.35, so nothing is shown for it.
- opt-level s for everything makes the library the smallest of all and the main thread slower in all three medians (1.07 each). Smaller alone is not the answer.
- codegen-units 1, opt-level 2 and s for the wgpu group: every median within 0.96 to 1.06, both signs, and the base against itself has single rounds from 0.89 to 1.07. No gain shown, a small one is not excluded.
- This run was less quiet than the first, the spread of single rounds is up to 0.65 to 1.35.

| library | .text, bytes | built in |
|---|---|---|
| base | 29068295 | 5 min 27 s, alone |
| 1a s for everything | 19698327 | 548 s |
| 1a s for the wgpu group | 27611063 | 551 s |
| 1b opt-level 2 | 28163175 | 569 s |
| 1c codegen-units 1, thin LTO | 26028471 | 689 s |
| Rust profile, six scenes | 24116231 | see 1f |

The times of the variants were taken beside a Swift build. LoomDesktop: .text 40049749 in the base, 44982309 with the Swift profile (built in 2560 s beside the Rust builds). The Swift profile is the changed one of scripts/weigh.py: counts times 2^20 plus small weights, 170 never run functions without a record.

Misses of the same variants, resting steps 20 to 24 of the fling (`scripts/miss.sh`), main thread, per step:

| variant | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|
| base | 3.990 | 71245 | 16373 | 19122 |
| both profiles | 3.658 | 50194 | 14443 | 19185 |
| Rust profile, six scenes | 3.806 | 58362 | 14461 | 18648 |
| Swift profile, six scenes | 3.991 | 64129 | 16903 | 26466 |
| 1c codegen-units 1 | 3.919 | 67241 | 15740 | 19108 |
| 1a s for everything | 4.241 | 70455 | 16375 | 19103 |

- s for everything takes a third of .text away, but the step fetches as many lines of code as before (16375 and 16373) and runs 6 % more instructions. What it saves is code that a step does not run.
- The Swift profile alone shows many more data misses than the same program in "both". Probably a photo arrived in one of its five steps (verify-clock saw that too), so do not read its data column.

## 1f. Rust library with a profile: main thread 7 to 16 % below the base, also with a profile that never saw the scene
Program and everything else are the same files as in the base, only the x86-64-v3 library differs. `scripts/turns.sh rust-profile 5 media-grid-fling,media-grid-zoom,search-typing main main-use-all main-use-other`, cores 2 and 3, nothing beside it. "again" is the base a second time = the noise. Raw: data/rust-profile. Ratios are the median of the ratios of one round (least to greatest).

| scene | side | rounds | mean, ms | to base | median, ms | to base | all threads, ms | to base |
|---|---|---|---|---|---|---|---|---|
| media-grid-fling | base | 5 | 3.344 | 1.000 (1.000 to 1.000) | 3.032 | 1.000 (1.000 to 1.000) | 32.594 | 1.000 (1.000 to 1.000) |
| media-grid-fling | again | 5 | 3.288 | 0.975 (0.912 to 1.129) | 2.991 | 0.986 (0.900 to 1.153) | 32.444 | 0.994 (0.938 to 1.067) |
| media-grid-fling | profile of the other three | 5 | 2.875 | 0.915 (0.803 to 0.953) | 2.614 | 0.909 (0.785 to 0.935) | 31.583 | 0.995 (0.940 to 1.016) |
| media-grid-fling | profile of six | 5 | 2.869 | 0.843 (0.821 to 0.927) | 2.608 | 0.816 (0.787 to 0.916) | 31.986 | 0.965 (0.939 to 1.008) |
| media-grid-zoom | base | 5 | 5.243 | 1.000 (1.000 to 1.000) | 5.015 | 1.000 (1.000 to 1.000) | 59.449 | 1.000 (1.000 to 1.000) |
| media-grid-zoom | profile of six | 5 | 4.729 | 0.927 (0.901 to 0.988) | 4.479 | 0.920 (0.885 to 0.984) | 59.155 | 0.996 (0.968 to 1.039) |
| media-grid-zoom | again | 5 | 5.241 | 0.990 (0.953 to 1.028) | 4.954 | 0.985 (0.964 to 0.998) | 60.050 | 0.997 (0.973 to 1.010) |
| media-grid-zoom | profile of the other three | 5 | 4.748 | 0.919 (0.860 to 0.950) | 4.522 | 0.902 (0.860 to 0.954) | 58.471 | 0.982 (0.954 to 1.014) |
| search-typing | profile of six | 5 | 3.872 | 0.896 (0.839 to 1.024) | 3.162 | 0.893 (0.803 to 0.979) | 11.876 | 0.953 (0.901 to 1.090) |
| search-typing | profile of the other three | 5 | 3.858 | 0.928 (0.896 to 1.003) | 3.240 | 0.925 (0.850 to 0.982) | 11.832 | 0.968 (0.948 to 1.032) |
| search-typing | again | 5 | 4.198 | 0.987 (0.898 to 1.087) | 3.563 | 1.025 (0.840 to 1.092) | 12.215 | 0.979 (0.919 to 1.060) |
| search-typing | base | 5 | 4.144 | 1.000 (1.000 to 1.000) | 3.468 | 1.000 (1.000 to 1.000) | 12.109 | 1.000 (1.000 to 1.000) |

- The noise is large: base against itself lies between 0.90 and 1.13 in single rounds, its medians 0.975 to 0.99. So the gain is there in all six rows, but its size is known only to a few percent.
- "profile of the other three" was trained on chat-fling-live, sticker-grid-fling and chat-stream-burst only. It gains nearly the same, so the bench was not learnt by heart.
- A profile also changes inlining and loops, so this is not yet proof that the place of the code is the cause. Instructions and misses of it follow.

| library | .text | `size` text |
|---|---|---|
| base | 0x1bb8c07 = 29068295 | 39454955 |
| profile of six | 0x16ffc07 = 24116231 | 35012701 |
| profile of the other three | 0x16a6527 = 23749927 | 34645497 |

Resting steps 20 to 24 of the fling, simulated caches (`scripts/miss.sh`), main thread, per step:

| library | M instructions | I1 misses | code not in 2 MB | data not in 2 MB |
|---|---|---|---|---|
| base | 3.990 | 71245 | 16373 | 19122 |
| profile of six | 3.806 | 58362 | 14461 | 18648 |
| profile of the other three | 3.811 | 58077 | 14424 | 18984 |

4.6 % fewer instructions, 18 % fewer misses of the first level, 12 % fewer lines of code from beyond 2 MB. The time falls by more than the instructions, but how much of it comes from the place of the code and how much from better code is not separated by this.

Built in about 7.5 (beside the Swift build) and 5 minutes. Profile file: 49 MB.

## 5. Data of a resting step: what is walked through although little changed (base bed25979)
`scripts/miss.sh main` = cache.sh media-grid-fling 20 5, then `scripts/data.py 5 FILE`; raw: data/cache/main.txt and main-data.txt. Lines of 64 bytes per step that were not in 2 MB, main thread, five resting steps, all scenes' other steps not looked at. Builds ran beside the simulation (it counts, it does not time). Base: 3.990 M instructions, 16373 lines of code, 19122 lines of data (verify-clock had 13412 of data for 5713b46a, so main is dearer here). A line count is not a time.

| | lines | structure | where | what the step does with it |
|---|---|---|---|---|
| 1 | 2609 | the tree of Element, one object after the other | Painter.look, Devkit/desktop/Sources/LoomDesktop/Painter.swift:503, reads renderObject (Sources/LoomCore/Runtime.swift:894; 605 own, 585 retain) and styleStamp (Runtime.swift:773; 609); hasChildren (PaintOrder.swift:2; 295), effectiveForeground (Runtime.swift:1093; 211), frame (207), children (97 retain) | each drawn element is asked for its kept look and stamp, a few bytes per object, each object on lines of its own |
| 2 | 1542 | all media of the document, `store.items` | retire_idle 913, retire_soft 171, extract_if 172 and shrink_unseen 286: Devkit/gpui/src/desktop/media.rs:775 and 808, called from sweep, media.rs:831 | every picture ever opened, painted or not, in every frame: painted flag, idle count, two hash tables. The sum over can_shrink goes through all of them a second time |
| 3 | 1183 | the whole primitive lists of the scene | PaintedFrame::record, gpui e66a0f5, crates/gpui/src/scene/painted_frame.rs:29, called at crates/gpui_renderer_wgpu/src/wgpu_renderer.rs:2121 | copies shadows, quads, sprites and the rest of the scene so that the next frame can be compared with it. In the pinned fork, so not ours to change here |
| 4 | 851 | children lists again | LoomHeaderPins.mayHoldHeader, Sources/LoomCore/PinnedHeader.swift:35, from Painter.showsPlainly, Painter.swift:524 | asks for every transparent element if one of its children is a header, by a hash lookup per child |
| 5 | 786 | the items of the frame before | Stage::replay, Devkit/gpui/src/desktop/stage/replay.rs:105 (626 own, 160 in the `any` before the loop) | reads the old items and writes them moved into the new frame, also when the move is zero |
| 6 | 662 | RowRecording of every row on the screen | Painter.replay, Devkit/desktop/Sources/LoomDesktop/RowReplay.swift:127 | checks pictures, notes and blocks of each row, then keeps each of them again |
| 7 | 380 | the table of rows | Painter.row, RowReplay.swift:68 | one hash lookup and one object per row |
| 8 | 351 and 185 of retain | elements that are not replayed | Painter.drawOnce, Painter.swift:704 | the ordinary walk |
| 9 | 348 | instance buffer of the renderer | write_instances_with_paths, gpui_renderer_wgpu/src/wgpu_renderer.rs:3229 | copies the primitives into the mapped buffer. In the pinned fork |
| 10 | 230 | the damage of the frame | FrameDamage::advance, crates/gpui/src/scene/damage.rs:214 | compares with the frame before. In the pinned fork |

Together about 9,100 of 19,122 lines. The rest is spread: malloc_consolidate 288, free 231, the driver about 1,130 in all. Not measured: whether taking one of them out shows on the clock.

## 1d, first half: which linker works today (read from the built file, bed25979)
rustc 1.100.0 links libloom_gpui.so with the lld it ships (.comment: "Linker: LLD 23.1.5"), so lld is there without any setting on Linux x86_64. .text of the plain library is 28.9 MB (0x1b91e37), .eh_frame 2.8 MB, .rodata 4.7 MB; size: 39,318,682 text for the plain one, 39,454,955 for the x86-64-v3 one.
