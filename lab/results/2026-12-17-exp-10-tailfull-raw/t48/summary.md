### Short subjects, ns per call (median of runs; min-max; IQR as % of median)

| Tier | Workload | Calls per pass | noopt-threaded | noopt-switch | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| strict | jq | 62 | 163.7 (158.9-164.2; 0.3%) n=10 | 149.6 (149.0-151.0; 0.6%) n=10 | 27.8 (27.4-28.2; 1.5%) n=10 | 28.7 (28.6-29.4; 0.4%) n=10 | 26.6 (26.5-26.8; 0.3%) n=10 | 27.9 (27.9-28.2; 0.4%) n=10 |
| strict | php | 72 | 161.8 (160.9-165.7; 0.5%) n=10 | 149.9 (148.8-152.0; 0.6%) n=10 | 28.8 (28.6-29.1; 0.8%) n=10 | 33.5 (33.3-33.8; 0.6%) n=10 | 27.6 (27.5-27.9; 0.5%) n=10 | 32.7 (32.6-32.8; 0.6%) n=10 |
| strict | vscode | 148,556 | 411.9 (409.8-414.7; 0.3%) n=10 | 457.2 (455.1-462.8; 0.9%) n=10 | 240.0 (239.5-283.0; 0.1%) n=10 | 278.0 (277.7-278.4; 0.0%) n=10 | 249.8 (249.4-252.3; 0.6%) n=10 | 273.0 (272.6-319.9; 0.1%) n=10 |
| strict | longphp | 10 | 146.7 (146.1-155.6; 0.5%) n=10 | 117.0 (114.9-119.8; 1.7%) n=10 | 16.5 (16.3-16.5; 0.2%) n=10 | 17.7 (17.5-17.8; 0.6%) n=10 | 16.3 (16.2-16.4; 0.8%) n=10 | 17.5 (17.4-17.6; 0.6%) n=10 |
| translated | jq | 128 | 168.4 (167.7-169.5; 0.2%) n=10 | 151.4 (150.7-154.7; 1.1%) n=10 | 34.6 (34.3-34.8; 0.6%) n=10 | 35.0 (34.9-35.1; 0.3%) n=10 | 33.2 (33.0-33.4; 0.5%) n=10 | 34.2 (34.0-34.3; 0.2%) n=10 |
| translated | php | 74 | 216,347.2 (214,902.8-219,089.9; 0.5%) n=10 | 385,647.7 (384,039.6-400,713.2; 0.5%) n=10 | 493,794.8 (492,369.6-504,320.4; 0.7%) n=10 | 417,250.0 (416,398.1-418,237.8; 0.1%) n=10 | 489,464.6 (485,601.6-493,859.3; 0.9%) n=10 | 410,749.1 (410,413.7-412,226.3; 0.2%) n=10 |
| translated | vscode | 148,985 | 411.2 (408.5-412.5; 0.3%) n=10 | 454.1 (451.3-475.1; 1.0%) n=10 | 239.8 (239.3-283.6; 0.1%) n=10 | 277.8 (277.3-281.6; 0.1%) n=10 | 250.4 (249.2-254.0; 0.5%) n=10 | 272.4 (272.3-273.2; 0.1%) n=10 |
| translated | longphp | 10 | 146.5 (141.2-146.9; 0.4%) n=10 | 116.5 (115.1-119.4; 1.5%) n=10 | 16.5 (16.5-16.5; 0.2%) n=10 | 17.7 (17.6-17.9; 0.3%) n=10 | 16.3 (16.1-16.4; 0.3%) n=10 | 17.6 (17.4-17.7; 0.4%) n=10 |

### Catastrophic analogues (strict tier), seconds (median of runs) and outcome

| Family syntax | Pattern | n | noopt-threaded | noopt-switch | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---|---:|---|---|---|---|---|---|
| jq (2, 256) | `(a\|aa)+(b\|c)` | 16 | 0.000235 nomatch | 0.000416 nomatch | 0.000412 nomatch | 0.000338 nomatch | 0.000419 nomatch | 0.000326 nomatch |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 32 | 0.071118 limit | 0.123550 limit | 0.124217 limit | 0.102651 limit | 0.125882 limit | 0.099054 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 64 | 0.071061 limit | 0.123620 limit | 0.123047 limit | 0.102529 limit | 0.125177 limit | 0.099089 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 128 | 0.070520 limit | 0.124144 limit | 0.123284 limit | 0.102689 limit | 0.125707 limit | 0.099169 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 256 | 0.071581 limit | 0.123696 limit | 0.123491 limit | 0.102517 limit | 0.124711 limit | 0.099110 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 512 | 0.071102 limit | 0.123667 limit | 0.123656 limit | 0.102776 limit | 0.125238 limit | 0.099130 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 1024 | 0.071417 limit | 0.124056 limit | 0.123483 limit | 0.102655 limit | 0.125454 limit | 0.099228 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 2048 | 0.071586 limit | 0.123941 limit | 0.123451 limit | 0.102668 limit | 0.125319 limit | 0.099241 limit |
| jq (2, 256) | `(a\|aa)+(b\|c)` | 4096 | 0.071775 limit | 0.123769 limit | 0.123284 limit | 0.102795 limit | 0.124997 limit | 0.099235 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 16 | 0.000229 nomatch | 0.000398 nomatch | 0.000353 nomatch | 0.000317 nomatch | 0.000357 nomatch | 0.000307 nomatch |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 32 | 0.069298 limit | 0.118763 limit | 0.104708 limit | 0.098407 limit | 0.107464 limit | 0.093865 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 64 | 0.069401 limit | 0.118231 limit | 0.104173 limit | 0.097756 limit | 0.107398 limit | 0.093720 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 128 | 0.068903 limit | 0.118659 limit | 0.104719 limit | 0.098363 limit | 0.107543 limit | 0.094086 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 256 | 0.069294 limit | 0.118471 limit | 0.105058 limit | 0.097917 limit | 0.107671 limit | 0.094168 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 512 | 0.069137 limit | 0.118458 limit | 0.105629 limit | 0.097948 limit | 0.107486 limit | 0.093810 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 1024 | 0.069344 limit | 0.118448 limit | 0.104322 limit | 0.098265 limit | 0.107592 limit | 0.094069 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 2048 | 0.069424 limit | 0.118509 limit | 0.104470 limit | 0.097638 limit | 0.107599 limit | 0.094096 limit |
| jq (2, 256) | `(?:a\|aa)+(?:b\|c)` | 4096 | 0.069291 limit | 0.118792 limit | 0.105541 limit | 0.098106 limit | 0.107559 limit | 0.094183 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 16 | 0.000234 nomatch | 0.000415 nomatch | 0.000415 nomatch | 0.000344 nomatch | 0.000420 nomatch | 0.000329 nomatch |
| php (1, 12) | `(a\|aa)+(b\|c)` | 32 | 0.071069 limit | 0.123409 limit | 0.123845 limit | 0.102642 limit | 0.125686 limit | 0.099260 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 64 | 0.071481 limit | 0.124147 limit | 0.125157 limit | 0.102609 limit | 0.125941 limit | 0.099304 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 128 | 0.071651 limit | 0.124045 limit | 0.124670 limit | 0.102584 limit | 0.125580 limit | 0.099028 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 256 | 0.071235 limit | 0.123946 limit | 0.123890 limit | 0.102460 limit | 0.125380 limit | 0.099170 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 512 | 0.070833 limit | 0.123597 limit | 0.124114 limit | 0.102562 limit | 0.125632 limit | 0.099249 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 1024 | 0.071837 limit | 0.123652 limit | 0.122774 limit | 0.102907 limit | 0.125096 limit | 0.099244 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 2048 | 0.071831 limit | 0.123547 limit | 0.123513 limit | 0.102664 limit | 0.125039 limit | 0.099312 limit |
| php (1, 12) | `(a\|aa)+(b\|c)` | 4096 | 0.071447 limit | 0.124098 limit | 0.123754 limit | 0.102729 limit | 0.124269 limit | 0.099392 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 16 | 0.000229 nomatch | 0.000396 nomatch | 0.000349 nomatch | 0.000325 nomatch | 0.000358 nomatch | 0.000308 nomatch |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 32 | 0.069176 limit | 0.118993 limit | 0.104843 limit | 0.097837 limit | 0.107301 limit | 0.094077 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 64 | 0.068913 limit | 0.118219 limit | 0.104416 limit | 0.098498 limit | 0.107497 limit | 0.094144 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 128 | 0.068954 limit | 0.118774 limit | 0.106077 limit | 0.097526 limit | 0.107516 limit | 0.094114 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 256 | 0.069172 limit | 0.118221 limit | 0.104705 limit | 0.098089 limit | 0.107410 limit | 0.093819 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 512 | 0.069082 limit | 0.118508 limit | 0.104624 limit | 0.098389 limit | 0.107647 limit | 0.093966 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 1024 | 0.069233 limit | 0.118269 limit | 0.104809 limit | 0.097408 limit | 0.107409 limit | 0.094127 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 2048 | 0.069095 limit | 0.118613 limit | 0.104151 limit | 0.098008 limit | 0.107219 limit | 0.094087 limit |
| php (1, 12) | `(?:a\|aa)+(?:b\|c)` | 4096 | 0.069373 limit | 0.118745 limit | 0.105134 limit | 0.098207 limit | 0.107478 limit | 0.093735 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 16 | 0.000237 nomatch | 0.000419 nomatch | 0.000414 nomatch | 0.000339 nomatch | 0.000420 nomatch | 0.000326 nomatch |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 32 | 0.071857 limit | 0.123232 limit | 0.123705 limit | 0.102695 limit | 0.125160 limit | 0.099138 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 64 | 0.071522 limit | 0.123555 limit | 0.123186 limit | 0.102561 limit | 0.125174 limit | 0.099208 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 128 | 0.071726 limit | 0.124254 limit | 0.123586 limit | 0.102586 limit | 0.125810 limit | 0.099181 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 256 | 0.071435 limit | 0.123555 limit | 0.123605 limit | 0.102594 limit | 0.125190 limit | 0.099118 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 512 | 0.071791 limit | 0.123815 limit | 0.124380 limit | 0.102661 limit | 0.125526 limit | 0.099163 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 1024 | 0.071308 limit | 0.123769 limit | 0.123814 limit | 0.102624 limit | 0.125177 limit | 0.099260 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 2048 | 0.071227 limit | 0.124325 limit | 0.123289 limit | 0.102675 limit | 0.125682 limit | 0.099292 limit |
| vscode (0, 256) | `(a\|aa)+(b\|c)` | 4096 | 0.071208 limit | 0.124044 limit | 0.123609 limit | 0.102719 limit | 0.125259 limit | 0.099237 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 16 | 0.000229 nomatch | 0.000395 nomatch | 0.000347 nomatch | 0.000322 nomatch | 0.000357 nomatch | 0.000313 nomatch |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 32 | 0.069403 limit | 0.118918 limit | 0.104364 limit | 0.097861 limit | 0.107438 limit | 0.094095 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 64 | 0.068829 limit | 0.118394 limit | 0.105234 limit | 0.098021 limit | 0.107452 limit | 0.093894 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 128 | 0.069248 limit | 0.118476 limit | 0.104244 limit | 0.098242 limit | 0.107456 limit | 0.093977 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 256 | 0.069433 limit | 0.118606 limit | 0.104859 limit | 0.098177 limit | 0.107611 limit | 0.093955 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 512 | 0.069140 limit | 0.118456 limit | 0.104225 limit | 0.098279 limit | 0.107599 limit | 0.093658 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 1024 | 0.069154 limit | 0.118459 limit | 0.104292 limit | 0.097812 limit | 0.107447 limit | 0.093960 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 2048 | 0.069552 limit | 0.118699 limit | 0.104988 limit | 0.098152 limit | 0.107517 limit | 0.093845 limit |
| vscode (0, 256) | `(?:a\|aa)+(?:b\|c)` | 4096 | 0.069304 limit | 0.118921 limit | 0.104605 limit | 0.098220 limit | 0.107557 limit | 0.094054 limit |

