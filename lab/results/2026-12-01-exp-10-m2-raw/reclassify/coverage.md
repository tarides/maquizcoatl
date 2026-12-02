| Workload | Tier | Triples | Calls | Calls weighted by frequency | Most frequent first offending opcodes (by calls) |
|---|---|---:|---:|---:|---|
| jq | strict | 10 / 44 (22.7%) | 62 / 217 (28.6%) | - | `push-or-jump-e1` 66, `cclass` 30, `anychar` 20, `begin-buf` 10, `ONIG_OPTION_FIND_NOT_EMPTY (decision M)` 6, `cclass-not` 6 |
| jq | translated | 14 / 44 (31.8%) | 128 / 217 (59.0%) | - | `cclass` 30, `anychar` 20, `begin-buf` 10, `ONIG_OPTION_FIND_NOT_EMPTY (decision M)` 6, `cclass-not` 6, `word-boundary` 4 |
| php | strict | 24 / 186 (12.9%) | 72 / 421 (17.1%) | - | `unsupported syntax or encoding` 152, `cclass-mix` 60, `cclass` 29, `word` 18, `str_mb3n` 14, `anychar-ml*-peek-next` 12 |
| php | translated | 25 / 186 (13.4%) | 74 / 421 (17.6%) | - | `unsupported syntax or encoding` 152, `cclass-mix` 60, `cclass` 29, `word` 18, `str_mb3n` 14, `anychar-ml*-peek-next` 12 |
| vscode | strict | 374 / 4,221 (8.9%) | 91,869 / 429,020 (21.4%) | 148,556 / 759,850 (19.6%) | `mark` 136438, `word-boundary` 75243, `cclass-mix` 50566, `begin-line` 34434, `cclass` 25494, `str_mb3n` 1485 |
| vscode | translated | 381 / 4,221 (9.0%) | 92,290 / 429,020 (21.5%) | 148,985 / 759,850 (19.6%) | `mark` 136476, `word-boundary` 75243, `cclass-mix` 51174, `begin-line` 34434, `cclass` 25695, `str_mb3n` 1485 |
| longphp | strict | 1 / 3 (33.3%) | 10 / 18 (55.6%) | - | `cclass` 5, `cclass-mix` 3 |
| longphp | translated | 1 / 3 (33.3%) | 10 / 18 (55.6%) | - | `cclass` 5, `cclass-mix` 3 |
