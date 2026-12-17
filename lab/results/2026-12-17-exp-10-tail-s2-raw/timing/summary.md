### Catastrophic analogue (strict tier), seconds (median of runs) and outcome

| Family (syntax, options) | n | vm-slice-gcc13 | vm-tail-gcc13 | vm-slice-gcc15 | vm-tail-gcc15 | noopt-threaded | noopt-switch |
|---|---:|---|---|---|---|---|---|
| jq (2, 256) | 16 | 0.000202 nomatch | 0.000313 nomatch | 0.000206 nomatch | 0.000307 nomatch | 0.000229 nomatch | 0.000393 nomatch |
| jq (2, 256) | 32 | 0.061808 limit | 0.097050 limit | 0.062263 limit | 0.093027 limit | 0.069118 limit | 0.118713 limit |
| jq (2, 256) | 64 | 0.061981 limit | 0.097047 limit | 0.062114 limit | 0.092922 limit | 0.068874 limit | 0.118071 limit |
| jq (2, 256) | 128 | 0.061824 limit | 0.096629 limit | 0.062227 limit | 0.092886 limit | 0.069114 limit | 0.118461 limit |
| jq (2, 256) | 256 | 0.061511 limit | 0.096880 limit | 0.062274 limit | 0.093020 limit | 0.069210 limit | 0.118609 limit |
| jq (2, 256) | 512 | 0.061645 limit | 0.096885 limit | 0.062246 limit | 0.092881 limit | 0.069299 limit | 0.118403 limit |
| jq (2, 256) | 1024 | 0.061632 limit | 0.096916 limit | 0.062243 limit | 0.093175 limit | 0.068905 limit | 0.118364 limit |
| jq (2, 256) | 2048 | 0.061775 limit | 0.097098 limit | 0.062112 limit | 0.092874 limit | 0.069341 limit | 0.118852 limit |
| jq (2, 256) | 4096 | 0.061670 limit | 0.096924 limit | 0.062182 limit | 0.093143 limit | 0.069446 limit | 0.118859 limit |
| php (1, 12) | 16 | 0.000204 nomatch | 0.000316 nomatch | 0.000206 nomatch | 0.000307 nomatch | 0.000229 nomatch | 0.000401 nomatch |
| php (1, 12) | 32 | 0.061777 limit | 0.097094 limit | 0.062041 limit | 0.092901 limit | 0.069225 limit | 0.118779 limit |
| php (1, 12) | 64 | 0.061676 limit | 0.097185 limit | 0.062207 limit | 0.092937 limit | 0.069132 limit | 0.118643 limit |
| php (1, 12) | 128 | 0.061631 limit | 0.096727 limit | 0.062217 limit | 0.093148 limit | 0.069384 limit | 0.118574 limit |
| php (1, 12) | 256 | 0.062022 limit | 0.096930 limit | 0.062343 limit | 0.092857 limit | 0.069231 limit | 0.118730 limit |
| php (1, 12) | 512 | 0.061627 limit | 0.097037 limit | 0.062090 limit | 0.092881 limit | 0.069170 limit | 0.118412 limit |
| php (1, 12) | 1024 | 0.061800 limit | 0.096879 limit | 0.062178 limit | 0.092761 limit | 0.069312 limit | 0.118522 limit |
| php (1, 12) | 2048 | 0.061780 limit | 0.097331 limit | 0.062129 limit | 0.093041 limit | 0.069025 limit | 0.118974 limit |
| php (1, 12) | 4096 | 0.061836 limit | 0.097300 limit | 0.062217 limit | 0.092890 limit | 0.069484 limit | 0.118791 limit |
| vscode (0, 256) | 16 | 0.000203 nomatch | 0.000316 nomatch | 0.000204 nomatch | 0.000306 nomatch | 0.000231 nomatch | 0.000398 nomatch |
| vscode (0, 256) | 32 | 0.061827 limit | 0.097296 limit | 0.062162 limit | 0.093290 limit | 0.069345 limit | 0.118726 limit |
| vscode (0, 256) | 64 | 0.061670 limit | 0.096946 limit | 0.062180 limit | 0.092935 limit | 0.069085 limit | 0.118540 limit |
| vscode (0, 256) | 128 | 0.061637 limit | 0.096610 limit | 0.062221 limit | 0.092786 limit | 0.069295 limit | 0.118457 limit |
| vscode (0, 256) | 256 | 0.061885 limit | 0.096413 limit | 0.062141 limit | 0.092847 limit | 0.069313 limit | 0.118442 limit |
| vscode (0, 256) | 512 | 0.061658 limit | 0.096656 limit | 0.062131 limit | 0.092994 limit | 0.069304 limit | 0.118761 limit |
| vscode (0, 256) | 1024 | 0.061518 limit | 0.096937 limit | 0.062144 limit | 0.092982 limit | 0.069137 limit | 0.118221 limit |
| vscode (0, 256) | 2048 | 0.061830 limit | 0.097444 limit | 0.062268 limit | 0.092958 limit | 0.069226 limit | 0.118604 limit |
| vscode (0, 256) | 4096 | 0.061809 limit | 0.097004 limit | 0.062199 limit | 0.092935 limit | 0.069348 limit | 0.119124 limit |

### Speed ratio to `noopt-threaded` where both stop at the retry limit (median over families, n and runs; min-max)

| vm-slice-gcc13 | vm-tail-gcc13 | vm-slice-gcc15 | vm-tail-gcc15 |
|---:|---:|---:|---:|
| ×1.12 (1.08-1.16) | ×0.71 (0.67-0.74) | ×1.11 (1.05-1.14) | ×0.74 (0.71-0.76) |

### Speed ratio to `noopt-switch` where both stop at the retry limit (median over families, n and runs; min-max)

| vm-slice-gcc13 | vm-tail-gcc13 | vm-slice-gcc15 | vm-tail-gcc15 |
|---:|---:|---:|---:|
| ×1.92 (1.85-2.03) | ×1.22 (1.16-1.27) | ×1.91 (1.80-2.00) | ×1.28 (1.21-1.34) |

### Tail calls against `switch`, same compiler: vm.c time / vm_tail.c time (same cells and runs)

| GCC 13.3 | GCC 15.2 |
|---:|---:|
| ×0.64 (0.59-0.67) | ×0.67 (0.64-0.71) |

