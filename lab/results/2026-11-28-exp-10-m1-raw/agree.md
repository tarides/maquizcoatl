| Tier | Workload | Calls | Columns equal to whole-threaded | Search result vs experiment #1 expected |
|---|---|---:|---|---|
| strict | jq | 62 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | all equal |
| strict | php | 72 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | all equal |
| strict | vscode | 91,869 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | not compared (regset scans) |
| strict | longphp | 10 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | all equal |
| translated | jq | 134 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | all equal |
| translated | php | 74 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | 1 differ: cid 420: C 0 [0,21) recorded -17 [-1,-1) |
| translated | vscode | 92,290 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | not compared (regset scans) |
| translated | longphp | 10 | match-threaded =; match-switch =; noopt-threaded =; noopt-switch =; whole-threaded =; whole-switch = | all equal |
