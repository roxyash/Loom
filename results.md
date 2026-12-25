# KEY clock: where the time of the main thread goes

Newest first. Times are ms per step of the main thread, 240 steps, cores 2 and 3, nothing else running, unless a line says otherwise.

## 1. Packages (step 1)
| name | commit | state |
|---|---|---|
| main | bed2597945bfa048617b45770abc6ebe97177810 | built |
| zoom | c888aafcd2a53915c0917402905dae01c510a71e (check-wheel-10) | built |
| fling | 5713b46a506ca887e3b5cb6a28ebd86658359611 (check-fling-4) | building |
| search | e31b807997e363055fd453c5134d16b720ca207e (check-search-1, on 7b555569) | building |
| GTK | program of origin/native-linux-final 2de1abd5, GTK 4.20.1 and Mesa 25.2.8 of Ubuntu 25.10 | built, plays |

The search package stands on a newer main than bed25979, its difference to main also holds the commits between the two.
Changes to the setup of verify-gtk: the frame meter also writes getrusage(RUSAGE_THREAD) at every mark (scripts/meter.cpp), for every side. There are no hardware counters on this machine (`perf stat`: cycles, instructions, cache-misses not supported), so perf uses cpu-clock.
