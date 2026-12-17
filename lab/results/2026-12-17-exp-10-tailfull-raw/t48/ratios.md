### Short subjects: speed ratio to `noopt-switch` (median over runs, min-max)

| Tier | Workload | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---|---:|---:|---:|---:|
| strict | jq | ×5.40 (5.32-5.46) | ×5.21 (5.13-5.26) | ×5.64 (5.57-5.66) | ×5.35 (5.29-5.41) |
| strict | php | ×5.21 (5.14-5.27) | ×4.47 (4.44-4.55) | ×5.44 (5.38-5.49) | ×4.59 (4.55-4.64) |
| strict | vscode | ×1.91 (1.61-1.93) | ×1.64 (1.64-1.66) | ×1.83 (1.81-1.86) | ×1.67 (1.43-1.70) |
| strict | longphp | ×7.09 (6.96-7.32) | ×6.59 (6.50-6.78) | ×7.21 (7.08-7.32) | ×6.68 (6.59-6.83) |
| translated | jq | ×4.39 (4.34-4.49) | ×4.32 (4.29-4.43) | ×4.58 (4.52-4.68) | ×4.43 (4.40-4.53) |
| translated | php | ×0.78 (0.76-0.81) | ×0.92 (0.92-0.96) | ×0.79 (0.78-0.81) | ×0.94 (0.93-0.97) |
| translated | vscode | ×1.89 (1.59-1.98) | ×1.63 (1.62-1.71) | ×1.81 (1.79-1.91) | ×1.67 (1.66-1.74) |
| translated | longphp | ×7.07 (6.98-7.23) | ×6.59 (6.42-6.73) | ×7.15 (7.04-7.33) | ×6.61 (6.55-6.80) |

### Short subjects: speed ratio to `noopt-threaded` (median over runs, min-max)

| Tier | Workload | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---|---:|---:|---:|---:|
| strict | jq | ×5.88 (5.79-5.99) | ×5.69 (5.54-5.74) | ×6.15 (5.97-6.18) | ×5.85 (5.68-5.88) |
| strict | php | ×5.62 (5.55-5.78) | ×4.84 (4.80-4.92) | ×5.87 (5.82-5.97) | ×4.95 (4.91-5.08) |
| strict | vscode | ×1.72 (1.46-1.73) | ×1.48 (1.47-1.49) | ×1.65 (1.63-1.65) | ×1.51 (1.29-1.52) |
| strict | longphp | ×8.90 (8.85-9.53) | ×8.28 (8.20-8.77) | ×9.04 (8.93-9.52) | ×8.39 (8.33-8.87) |
| translated | jq | ×4.87 (4.82-4.91) | ×4.81 (4.77-4.84) | ×5.08 (5.05-5.11) | ×4.94 (4.90-4.96) |
| translated | php | ×0.44 (0.43-0.44) | ×0.52 (0.52-0.53) | ×0.44 (0.44-0.45) | ×0.53 (0.52-0.53) |
| translated | vscode | ×1.71 (1.45-1.72) | ×1.48 (1.45-1.48) | ×1.64 (1.62-1.65) | ×1.51 (1.50-1.51) |
| translated | longphp | ×8.90 (8.54-8.92) | ×8.26 (7.99-8.35) | ×8.99 (8.68-9.13) | ×8.34 (8.06-8.43) |

### Short subjects: speed ratio to `match-switch` (median over runs, min-max)

| Tier | Workload | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---|---:|---:|---:|---:|
| strict | jq | - | - | - | - |
| strict | php | - | - | - | - |
| strict | vscode | - | - | - | - |
| strict | longphp | - | - | - | - |
| translated | jq | - | - | - | - |
| translated | php | - | - | - | - |
| translated | vscode | - | - | - | - |
| translated | longphp | - | - | - | - |

### Short subjects: speed ratio to `match-threaded` (median over runs, min-max)

| Tier | Workload | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---|---:|---:|---:|---:|
| strict | jq | - | - | - | - |
| strict | php | - | - | - | - |
| strict | vscode | - | - | - | - |
| strict | longphp | - | - | - | - |
| translated | jq | - | - | - | - |
| translated | php | - | - | - | - |
| translated | vscode | - | - | - | - |
| translated | longphp | - | - | - | - |

### Short subjects: VM ns per call (median over runs)

| Tier | Workload | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 | noopt-switch | noopt-threaded | match-switch | match-threaded |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| strict | jq | 27.8 | 28.7 | 26.6 | 27.9 | 149.6 | 163.7 | - | - |
| strict | php | 28.8 | 33.5 | 27.6 | 32.7 | 149.9 | 161.8 | - | - |
| strict | vscode | 240.0 | 278.0 | 249.8 | 273.0 | 457.2 | 411.9 | - | - |
| strict | longphp | 16.5 | 17.7 | 16.3 | 17.5 | 117.0 | 146.7 | - | - |
| translated | jq | 34.6 | 35.0 | 33.2 | 34.2 | 151.4 | 168.4 | - | - |
| translated | php | 493,794.8 | 417,250.0 | 489,464.6 | 410,749.1 | 385,647.7 | 216,347.2 | - | - |
| translated | vscode | 239.8 | 277.8 | 250.4 | 272.4 | 454.1 | 411.2 | - | - |
| translated | longphp | 16.5 | 17.7 | 16.3 | 17.6 | 116.5 | 146.5 | - | - |

### Catastrophic analogues (strict tier): outcomes per column (all families and runs)

| Pattern | n | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 | noopt-switch | noopt-threaded | match-switch | match-threaded |
|---|---:|---|---|---|---|---|---|---|---|
| `(?:a\|aa)+(?:b\|c)` | 16 | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | - | - |
| `(?:a\|aa)+(?:b\|c)` | 32 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 64 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 128 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 256 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 512 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 1024 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 2048 | limit | limit | limit | limit | limit | limit | - | - |
| `(?:a\|aa)+(?:b\|c)` | 4096 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 16 | nomatch | nomatch | nomatch | nomatch | nomatch | nomatch | - | - |
| `(a\|aa)+(b\|c)` | 32 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 64 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 128 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 256 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 512 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 1024 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 2048 | limit | limit | limit | limit | limit | limit | - | - |
| `(a\|aa)+(b\|c)` | 4096 | limit | limit | limit | limit | limit | limit | - | - |

### Catastrophic analogues: speed ratio to `noopt-switch` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×1.13 (1.10-1.19) | ×1.21 (1.18-1.29) | ×1.10 (1.08-1.16) | ×1.26 (1.24-1.33) |
| `(a\|aa)+(b\|c)` | ×1.00 (0.96-1.08) | ×1.21 (1.18-1.29) | ×0.99 (0.93-1.07) | ×1.25 (1.22-1.34) |

### Catastrophic analogues: speed ratio to `noopt-threaded` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | ×0.66 (0.63-0.69) | ×0.71 (0.69-0.75) | ×0.64 (0.63-0.67) | ×0.74 (0.72-0.78) |
| `(a\|aa)+(b\|c)` | ×0.58 (0.56-0.61) | ×0.70 (0.68-0.73) | ×0.57 (0.54-0.61) | ×0.72 (0.70-0.76) |

### Catastrophic analogues: speed ratio to `match-switch` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | - | - | - | - |
| `(a\|aa)+(b\|c)` | - | - | - | - |

### Catastrophic analogues: speed ratio to `match-threaded` on the cells where both stop at the retry limit (median over families, n and runs; min-max)

| Pattern | full-gcc13 | full-tail-gcc13 | full-gcc15 | full-tail-gcc15 |
|---|---:|---:|---:|---:|
| `(?:a\|aa)+(?:b\|c)` | - | - | - | - |
| `(a\|aa)+(b\|c)` | - | - | - | - |

### Tail calls against `switch` on the full VM, same compiler: vm_full.c time / vm_full_tail.c time (> 1: tail calls faster)

| Series | Cells | GCC 13.3 | GCC 15.2 |
|---|---|---:|---:|
| short | strict jq | ×0.96 (0.95-0.99) | ×0.95 (0.94-0.96) |
| short | strict php | ×0.86 (0.85-0.86) | ×0.84 (0.84-0.86) |
| short | strict vscode | ×0.86 (0.86-1.02) | ×0.92 (0.78-0.92) |
| short | strict longphp | ×0.93 (0.92-0.94) | ×0.93 (0.92-0.94) |
| short | translated jq | ×0.99 (0.98-0.99) | ×0.97 (0.96-0.98) |
| short | translated php | ×1.18 (1.18-1.21) | ×1.19 (1.18-1.20) |
| short | translated vscode | ×0.86 (0.85-1.02) | ×0.92 (0.91-0.93) |
| short | translated longphp | ×0.93 (0.92-0.94) | ×0.93 (0.91-0.93) |
| cata | `(?:a\|aa)+(?:b\|c)` (limit cells) | ×1.07 (1.04-1.11) | ×1.14 (1.13-1.17) |
| cata | `(a\|aa)+(b\|c)` (limit cells) | ×1.20 (1.17-1.24) | ×1.26 (1.23-1.34) |

