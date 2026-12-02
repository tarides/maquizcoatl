### Short subjects: speed ratio to `noopt-switch` (median over runs, min-max)

| Tier | Workload | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | jq | ×5.44 (5.34-5.55) | ×5.14 (5.10-5.22) | ×5.13 (5.11-5.24) | ×5.14 (5.06-5.22) | ×5.50 (5.42-5.59) |
| strict | php | ×5.11 (5.05-5.24) | ×4.94 (4.92-5.03) | ×4.91 (4.87-4.98) | ×4.91 (4.86-4.99) | ×5.18 (5.11-5.24) |
| strict | vscode | ×1.90 (1.89-1.91) | ×1.69 (1.68-1.69) | ×1.61 (1.59-1.63) | ×1.62 (1.60-1.62) | ×1.91 (1.87-1.92) |
| strict | longphp | ×7.00 (6.91-7.13) | ×6.63 (6.54-6.74) | ×7.17 (7.00-7.26) | ×7.17 (7.02-7.26) | ×6.98 (6.83-7.07) |
| translated | jq | ×4.36 (4.31-4.45) | ×4.20 (4.14-4.24) | ×4.08 (4.04-4.12) | ×4.07 (4.01-4.12) | ×4.42 (4.35-4.47) |
| translated | php | ×0.78 (0.76-0.79) | ×0.73 (0.72-0.74) | ×0.69 (0.69-0.70) | ×0.69 (0.68-0.70) | ×0.83 (0.82-0.84) |
| translated | vscode | ×1.89 (1.87-2.05) | ×1.68 (1.67-1.82) | ×1.61 (1.61-1.74) | ×1.62 (1.60-1.74) | ×1.90 (1.89-2.06) |
| translated | longphp | ×6.97 (6.85-7.16) | ×6.61 (6.48-6.77) | ×7.13 (7.04-7.29) | ×7.14 (7.02-7.31) | ×6.95 (6.83-7.06) |

### Short subjects: speed ratio to `noopt-threaded` (median over runs, min-max)

| Tier | Workload | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | jq | ×5.42 (5.34-5.51) | ×5.14 (5.09-5.16) | ×5.15 (5.10-5.20) | ×5.13 (5.05-5.20) | ×5.49 (5.39-5.53) |
| strict | php | ×5.22 (5.14-5.29) | ×5.04 (5.03-5.07) | ×5.01 (4.98-5.03) | ×5.01 (4.99-5.04) | ×5.28 (5.23-5.33) |
| strict | vscode | ×1.70 (1.69-1.71) | ×1.51 (1.50-1.52) | ×1.44 (1.43-1.46) | ×1.45 (1.44-1.46) | ×1.70 (1.69-1.72) |
| strict | longphp | ×7.68 (7.64-8.02) | ×7.28 (7.21-7.58) | ×7.86 (7.81-8.21) | ×7.85 (7.80-8.20) | ×7.65 (7.56-7.99) |
| translated | jq | ×4.45 (4.39-4.51) | ×4.26 (4.25-4.33) | ×4.15 (4.12-4.22) | ×4.15 (4.04-4.23) | ×4.49 (4.46-4.57) |
| translated | php | ×0.44 (0.43-0.44) | ×0.41 (0.41-0.41) | ×0.39 (0.38-0.39) | ×0.39 (0.38-0.39) | ×0.47 (0.46-0.47) |
| translated | vscode | ×1.70 (1.67-1.71) | ×1.51 (1.50-1.52) | ×1.45 (1.44-1.46) | ×1.45 (1.44-1.46) | ×1.70 (1.70-1.72) |
| translated | longphp | ×7.70 (7.66-7.83) | ×7.30 (7.24-7.43) | ×7.89 (7.81-8.03) | ×7.88 (7.82-8.03) | ×7.68 (7.49-7.81) |

### Short subjects: speed ratio to `match-switch` (median over runs, min-max)

| Tier | Workload | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | jq | ×8.70 (8.60-8.79) | ×8.23 (8.16-8.26) | ×8.26 (8.17-8.33) | ×8.25 (8.10-8.33) | ×8.80 (8.68-8.86) |
| strict | php | ×10.93 (10.84-11.06) | ×10.53 (10.47-10.78) | ×10.46 (10.34-10.66) | ×10.46 (10.37-10.64) | ×11.03 (10.88-11.29) |
| strict | vscode | ×8.21 (8.15-8.27) | ×7.29 (7.25-7.36) | ×6.97 (6.91-7.04) | ×7.01 (6.94-7.03) | ×8.24 (8.05-8.31) |
| strict | longphp | ×7.38 (7.31-7.54) | ×6.98 (6.91-7.17) | ×7.54 (7.47-7.74) | ×7.54 (7.47-7.74) | ×7.35 (7.27-7.53) |
| translated | jq | ×7.60 (7.54-7.73) | ×7.32 (7.25-7.39) | ×7.12 (7.06-7.18) | ×7.12 (6.95-7.22) | ×7.72 (7.61-7.78) |
| translated | php | ×0.77 (0.76-0.87) | ×0.72 (0.71-0.81) | ×0.69 (0.67-0.77) | ×0.69 (0.67-0.77) | ×0.83 (0.81-0.93) |
| translated | vscode | ×8.19 (8.10-8.25) | ×7.30 (7.22-7.32) | ×7.01 (6.94-7.03) | ×6.99 (6.94-7.05) | ×8.24 (8.17-8.29) |
| translated | longphp | ×7.48 (7.37-7.54) | ×7.09 (6.99-7.12) | ×7.65 (7.54-7.74) | ×7.65 (7.56-7.72) | ×7.44 (7.30-7.51) |

### Short subjects: speed ratio to `match-threaded` (median over runs, min-max)

| Tier | Workload | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | jq | ×8.00 (7.83-8.24) | ×7.55 (7.44-7.70) | ×7.58 (7.48-7.72) | ×7.60 (7.38-7.71) | ×8.06 (8.02-8.25) |
| strict | php | ×9.89 (9.56-10.03) | ×9.58 (9.32-9.70) | ×9.52 (9.25-9.63) | ×9.51 (9.29-9.63) | ×10.03 (9.74-10.15) |
| strict | vscode | ×7.12 (6.83-7.43) | ×6.33 (6.08-6.60) | ×6.06 (5.80-6.23) | ×6.07 (5.81-6.32) | ×7.15 (6.86-7.44) |
| strict | longphp | ×7.72 (7.61-7.77) | ×7.30 (7.21-7.34) | ×7.89 (7.77-7.92) | ×7.87 (7.79-7.93) | ×7.67 (7.57-7.71) |
| translated | jq | ×7.03 (6.87-7.30) | ×6.75 (6.65-7.04) | ×6.57 (6.47-6.79) | ×6.56 (6.40-6.78) | ×7.11 (7.01-7.37) |
| translated | php | ×0.43 (0.42-0.44) | ×0.41 (0.40-0.42) | ×0.39 (0.38-0.39) | ×0.39 (0.38-0.39) | ×0.46 (0.46-0.47) |
| translated | vscode | ×7.05 (6.88-7.30) | ×6.30 (6.11-6.47) | ×6.05 (5.85-6.25) | ×6.03 (5.86-6.25) | ×7.11 (6.89-7.34) |
| translated | longphp | ×7.68 (7.62-7.74) | ×7.27 (7.21-7.32) | ×7.86 (7.79-7.91) | ×7.86 (7.80-7.91) | ×7.62 (7.54-7.70) |

### Short subjects: VM ns per call (median over runs)

| Tier | Workload | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 | noopt-switch | noopt-threaded | match-switch | match-threaded |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| strict | jq | 27.8 | 29.3 | 29.2 | 29.2 | 27.4 | 150.5 | 150.6 | 241.1 | 221.2 |
| strict | php | 28.8 | 29.9 | 30.1 | 30.0 | 28.5 | 147.6 | 150.6 | 314.5 | 286.0 |
| strict | vscode | 239.9 | 269.8 | 281.5 | 281.3 | 238.9 | 455.3 | 407.3 | 1,969.4 | 1,707.5 |
| strict | longphp | 16.6 | 17.5 | 16.2 | 16.2 | 16.6 | 116.0 | 127.2 | 122.2 | 127.7 |
| translated | jq | 34.6 | 36.0 | 36.9 | 37.0 | 34.1 | 150.7 | 153.2 | 263.0 | 242.8 |
| translated | php | 493,389.3 | 525,795.6 | 554,563.3 | 554,364.8 | 461,172.5 | 384,317.2 | 215,687.4 | 381,477.2 | 213,989.5 |
| translated | vscode | 239.6 | 269.5 | 280.7 | 280.8 | 238.7 | 453.7 | 406.3 | 1,967.5 | 1,696.2 |
| translated | longphp | 16.6 | 17.5 | 16.2 | 16.2 | 16.6 | 115.6 | 127.7 | 123.9 | 127.2 |

### Large subjects (1 MiB, find-all): speed ratio to `noopt-switch`, median over the patterns of each pattern's median ratio (range of the per-pattern medians)

| Tier | Source | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | log | ×1.59 (1.24-1.79) | ×1.49 (1.13-1.68) | ×1.68 (0.62-1.88) | ×1.68 (0.62-1.88) | ×1.57 (1.25-1.77) |
| strict | src | ×1.59 (1.29-1.75) | ×1.50 (1.16-1.64) | ×1.68 (0.66-1.84) | ×1.69 (0.66-1.83) | ×1.57 (1.30-1.72) |
| translated | log | ×1.59 (1.24-1.79) | ×1.49 (1.13-1.68) | ×1.68 (0.62-1.89) | ×1.68 (0.62-1.89) | ×1.57 (1.25-1.77) |
| translated | src | ×1.59 (1.29-1.74) | ×1.50 (1.17-1.62) | ×1.69 (0.66-1.82) | ×1.68 (0.66-1.82) | ×1.57 (1.29-1.72) |

### Large subjects (1 MiB, find-all): speed ratio to `noopt-threaded`, median over the patterns of each pattern's median ratio (range of the per-pattern medians)

| Tier | Source | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | log | ×1.47 (0.95-1.66) | ×1.38 (0.87-1.55) | ×1.56 (0.48-1.74) | ×1.56 (0.48-1.74) | ×1.45 (0.96-1.64) |
| strict | src | ×1.48 (0.99-1.62) | ×1.39 (0.89-1.51) | ×1.56 (0.50-1.70) | ×1.57 (0.50-1.70) | ×1.46 (0.99-1.59) |
| translated | log | ×1.47 (0.95-1.66) | ×1.38 (0.87-1.55) | ×1.55 (0.48-1.75) | ×1.55 (0.48-1.75) | ×1.45 (0.96-1.64) |
| translated | src | ×1.48 (0.99-1.62) | ×1.39 (0.90-1.51) | ×1.56 (0.50-1.70) | ×1.56 (0.50-1.70) | ×1.46 (1.00-1.60) |

### Large subjects (1 MiB, find-all): speed ratio to `match-switch`, median over the patterns of each pattern's median ratio (range of the per-pattern medians)

| Tier | Source | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | log | ×13.78 (4.77-13.95) | ×12.88 (4.34-13.06) | ×14.50 (2.39-14.71) | ×14.51 (2.39-14.70) | ×13.56 (4.81-13.75) |
| strict | src | ×13.72 (4.76-13.88) | ×12.88 (4.33-12.99) | ×14.50 (2.40-14.62) | ×14.49 (2.40-14.65) | ×13.52 (4.80-13.68) |
| translated | log | ×13.76 (4.79-13.95) | ×12.90 (4.37-13.08) | ×14.53 (2.40-14.72) | ×14.52 (2.41-14.72) | ×13.59 (4.82-13.76) |
| translated | src | ×13.74 (4.77-13.86) | ×12.91 (4.33-13.00) | ×14.51 (2.41-14.65) | ×14.53 (2.41-14.62) | ×13.59 (4.80-13.66) |

### Large subjects (1 MiB, find-all): speed ratio to `match-threaded`, median over the patterns of each pattern's median ratio (range of the per-pattern medians)

| Tier | Source | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---|---:|---:|---:|---:|---:|
| strict | log | ×11.93 (4.14-12.25) | ×11.11 (3.78-11.36) | ×12.61 (2.05-12.89) | ×12.55 (2.07-12.84) | ×11.74 (4.17-11.98) |
| strict | src | ×11.91 (4.14-12.16) | ×11.19 (3.76-11.39) | ×12.59 (2.11-12.83) | ×12.58 (2.12-12.81) | ×11.68 (4.17-11.98) |
| translated | log | ×11.91 (4.22-12.30) | ×11.13 (3.85-11.52) | ×12.53 (2.10-12.98) | ×12.57 (2.12-12.97) | ×11.72 (4.23-12.13) |
| translated | src | ×11.95 (4.13-12.16) | ×11.19 (3.80-11.41) | ×12.56 (2.13-12.87) | ×12.56 (2.13-12.87) | ×11.78 (4.19-12.01) |

### Large subjects: MB/s, median over the patterns of each pattern's median (range)

| Tier | Source | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 | noopt-switch | noopt-threaded | match-switch | match-threaded |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| strict | log | 115.67 (34.10-116.38) | 108.40 (31.15-109.05) | 122.13 (17.14-122.88) | 121.97 (17.13-122.81) | 114.06 (34.36-114.71) | 72.06 (26.61-73.53) | 78.22 (35.48-78.96) | 8.36 (7.14-8.45) | 9.64 (8.00-9.78) |
| strict | src | 115.19 (34.01-116.23) | 108.09 (30.99-109.00) | 121.77 (17.17-122.80) | 121.59 (17.17-122.82) | 113.64 (34.24-114.59) | 70.20 (24.45-73.47) | 76.21 (31.17-78.80) | 8.38 (7.15-8.44) | 9.60 (8.12-9.80) |
| translated | log | 115.66 (34.14-116.45) | 108.47 (31.05-109.04) | 122.11 (17.13-122.93) | 122.02 (17.15-122.79) | 114.15 (34.38-114.71) | 72.15 (26.65-73.52) | 78.15 (35.83-79.02) | 8.37 (7.08-8.44) | 9.56 (7.99-9.81) |
| translated | src | 115.21 (34.03-116.31) | 108.15 (31.05-109.00) | 121.69 (17.17-122.70) | 121.60 (17.17-122.76) | 113.65 (34.30-114.51) | 70.16 (24.48-73.45) | 75.90 (31.03-78.71) | 8.38 (7.13-8.45) | 9.57 (8.05-9.77) |

Match counts and errors equal across every column and run for 64 of 64 (tier, source, pattern) rows.

### Catastrophic analogues (strict tier): outcomes per column (all families and runs)

| Pattern | n | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 | noopt-switch | noopt-threaded | match-switch | match-threaded |
|---|---:|---|---|---|---|---|---|---|---|---|
| `(?:a\|aa)+(?:b\|c)` | 16 | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch |
| `(?:a\|aa)+(?:b\|c)` | 32 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 64 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 128 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 256 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 512 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 1024 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 2048 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(?:a\|aa)+(?:b\|c)` | 4096 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 16 | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch |
| `(a\|aa)+(b\|c)` | 32 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 64 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 128 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 256 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 512 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 1024 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 2048 | limit | limit | limit | limit | limit | limit | limit | limit | limit |
| `(a\|aa)+(b\|c)` | 4096 | limit | limit | limit | limit | limit | limit | limit | limit | limit |

### Catastrophic analogues: speed ratio to `noopt-switch` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---:|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×1.13 (1.07-1.19) | ×0.97 (0.93-1.01) | ×0.94 (0.91-0.98) | ×0.94 (0.91-0.97) | ×1.14 (1.11-1.19) |
| `(a\|aa)+(b\|c)` | ×1.00 (0.95-1.08) | ×0.93 (0.89-1.00) | ×0.85 (0.83-0.92) | ×0.85 (0.83-0.92) | ×1.04 (1.01-1.13) |

### Catastrophic analogues: speed ratio to `noopt-threaded` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---:|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×0.66 (0.63-0.70) | ×0.56 (0.54-0.59) | ×0.55 (0.53-0.58) | ×0.55 (0.53-0.58) | ×0.67 (0.64-0.70) |
| `(a\|aa)+(b\|c)` | ×0.58 (0.55-0.60) | ×0.54 (0.51-0.56) | ×0.49 (0.47-0.51) | ×0.49 (0.47-0.51) | ×0.60 (0.58-0.63) |

### Catastrophic analogues: speed ratio to `match-switch` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---:|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×1.01 (0.96-1.13) | ×0.86 (0.82-0.98) | ×0.84 (0.81-0.96) | ×0.84 (0.81-0.96) | ×1.02 (0.98-1.17) |
| `(a\|aa)+(b\|c)` | ×0.94 (0.89-1.06) | ×0.87 (0.84-0.98) | ×0.80 (0.77-0.90) | ×0.80 (0.78-0.90) | ×0.98 (0.95-1.10) |

### Catastrophic analogues: speed ratio to `match-threaded` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | vst-gcc | vst-ccomp | pulse-krml | pulse-direct | vst-gcc-O2 |
|---|---:|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×0.66 (0.63-0.72) | ×0.57 (0.54-0.62) | ×0.55 (0.53-0.59) | ×0.55 (0.53-0.60) | ×0.67 (0.65-0.72) |
| `(a\|aa)+(b\|c)` | ×0.58 (0.55-0.64) | ×0.53 (0.51-0.60) | ×0.49 (0.47-0.55) | ×0.49 (0.47-0.55) | ×0.60 (0.58-0.67) |

