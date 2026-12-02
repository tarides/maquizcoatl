/* Experiment #10, step 6: the C reference columns. Same work format and
   output conventions as experiment #12's C driver
   (lab/12-ffi-vs-native/bench/cdriver.c); linked statically against each
   timing build (onig-threaded, onig-switch, onig-noopt-threaded,
   onig-noopt-switch).

   MODE selects how a search call is run:
     match   onig_match_with_param at each start position (the comparison
             point for the VMs, which have no search optimiser): forward,
             from start to range, advancing by the encoding's character
             length as search_in_range does (upstream/src/regexec.c:
             5919-5924); backward (range < start), from start down to
             range by character heads (:5984-5987). A match call
             (kind 1) is one onig_match_with_param at start.
     search  onig_search_with_param (kind 1: onig_match_with_param), as
             experiment #12's driver.
   Limits (plan step 5, decision K): every call runs with a retry limit of
   10,000,000 in match and 0 in search; the recorded limits of the work
   file (PHP) are not used; the match stack limit stays at its default.

   usage:
     cref agree WORK MODE
     cref time WORK MODE MINSEC
     cref scan SUBJ WORK PID MODE MINSEC     find-all loop, experiment #12's rule
     cref cata SYN OPT HEXPAT N MODE         one search over "a"*N "!"
     cref overhead K MINSEC                  per-call cost of onig_match_with_param
   Build: gcc -O3 -DNDEBUG -I<upstream>/src cref.c <build>/libonig.a */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "oniguruma.h"

#define RETRY_LIMIT 10000000UL

typedef struct { int pid, syntax, options; unsigned char *pat; size_t plen;
                 regex_t *reg; OnigRegion *region; OnigMatchParam *mp; int err; } Pat;
typedef struct { int sid; unsigned char *s; size_t len; } Subj;
typedef struct { int cid, pid, sid, kind; long start, range, sopt, weight; Pat *p; Subj *s; } Case;

static Pat *pats; static int npats, cpats;
static Subj *subs; static int nsubs, csubs;
static Case *cases; static int ncases, ccases;
static int MODE_MATCH;

static OnigSyntaxType *syntax_of(int s) {
  return s == 1 ? ONIG_SYNTAX_RUBY : s == 2 ? ONIG_SYNTAX_PERL_NG : ONIG_SYNTAX_ONIGURUMA;
}

static unsigned char *unhex(const char *h, size_t *len) {
  size_t n = strlen(h) / 2;
  unsigned char *r = malloc(n + 1);
  for (size_t i = 0; i < n; i++) {
    int a = h[2 * i], b = h[2 * i + 1];
    a = a <= '9' ? a - '0' : (a | 32) - 'a' + 10;
    b = b <= '9' ? b - '0' : (b | 32) - 'a' + 10;
    r[i] = (unsigned char) (a * 16 + b);
  }
  r[n] = 0; *len = n; return r;
}

static long long now_ns(void) {
  struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t);
  return (long long) t.tv_sec * 1000000000LL + t.tv_nsec;
}

static void compile_pat(Pat *p) {
  OnigErrorInfo einfo;
  p->err = onig_new(&p->reg, p->pat, p->pat + p->plen, (OnigOptionType) p->options,
                    ONIG_ENCODING_UTF8, syntax_of(p->syntax), &einfo);
  if (p->err != ONIG_NORMAL) { p->reg = NULL; return; }
  p->region = onig_region_new();
  p->mp = onig_new_match_param();
  onig_initialize_match_param(p->mp);
  onig_set_retry_limit_in_match_of_match_param(p->mp, RETRY_LIMIT);
  onig_set_retry_limit_in_search_of_match_param(p->mp, 0);
}

static Pat *find_pat(int pid) { for (int i = 0; i < npats; i++) if (pats[i].pid == pid) return &pats[i]; return NULL; }
static Subj *find_subj(int sid) { for (int i = 0; i < nsubs; i++) if (subs[i].sid == sid) return &subs[i]; return NULL; }

static void read_work(const char *file) {
  FILE *f = fopen(file, "rb");
  if (!f) { perror("work"); exit(2); }
  char *line = NULL; size_t cap = 0; ssize_t n;
  while ((n = getline(&line, &cap, f)) > 0) {
    if (line[n - 1] == '\n') line[--n] = 0;
    if (line[0] == 'P') {
      if (npats == cpats) { cpats = cpats ? 2 * cpats : 64; pats = realloc(pats, cpats * sizeof *pats); }
      Pat *p = &pats[npats++]; memset(p, 0, sizeof *p);
      long lim, stk; char *hx = malloc(n + 1); hx[0] = 0;
      sscanf(line, "P %d %d %d %ld %ld %s", &p->pid, &p->syntax, &p->options, &lim, &stk, hx);
      p->pat = unhex(hx, &p->plen); free(hx);
    } else if (line[0] == 'S') {
      if (nsubs == csubs) { csubs = csubs ? 2 * csubs : 64; subs = realloc(subs, csubs * sizeof *subs); }
      Subj *s = &subs[nsubs++];
      char *hx = malloc(n + 1); hx[0] = 0;
      sscanf(line, "S %d %s", &s->sid, hx);
      s->s = unhex(hx, &s->len); free(hx);
    } else if (line[0] == 'C') {
      if (ncases == ccases) { ccases = ccases ? 2 * ccases : 64; cases = realloc(cases, ccases * sizeof *cases); }
      Case *c = &cases[ncases++];
      sscanf(line, "C %d %d %d %d %ld %ld %ld %ld", &c->cid, &c->pid, &c->sid, &c->kind,
             &c->start, &c->range, &c->sopt, &c->weight);
    }
  }
  free(line); fclose(f);
  for (int i = 0; i < npats; i++) compile_pat(&pats[i]);
  for (int i = 0; i < ncases; i++) { cases[i].p = find_pat(cases[i].pid); cases[i].s = find_subj(cases[i].sid); }
}

static int enclen(const UChar *p) { return ONIGENC_MBC_ENC_LEN(ONIG_ENCODING_UTF8, p); }

/* onig_match_with_param at each start position; returns the match start
   (as onig_search does), ONIG_MISMATCH, or the first error. Mirrors
   search_in_range's entry check (start outside [str, end]: mismatch,
   upstream/src/regexec.c:5710) and its direction rule (forward iff
   range > start, :5729). In the backward branch upstream bounds each
   match by start plus one character (:5937-5938, MATCH_AND_RETURN_CHECK
   (orig_start)), which onig_match_with_param cannot express; the two
   agree only when start == end, the only backward case among the
   recorded calls of either tier (plan step 6 provenance). */
static int search_by_match(regex_t *reg, const UChar *str, const UChar *end,
                           const UChar *start, const UChar *range,
                           OnigRegion *region, OnigOptionType opt, OnigMatchParam *mp) {
  const UChar *s = start;
  if (start > end || start < str) return ONIG_MISMATCH;
  if (range > start) {
    while (1) {
      int r = onig_match_with_param(reg, str, end, s, region, opt, mp);
      if (r >= 0) return (int) (s - str);
      if (r != ONIG_MISMATCH) return r;
      if (s >= range) break;
      s += enclen(s);
    }
  } else {
    if (range < str) return ONIG_MISMATCH;
    while (1) {
      int r = onig_match_with_param(reg, str, end, s, region, opt, mp);
      if (r >= 0) return (int) (s - str);
      if (r != ONIG_MISMATCH) return r;
      if (s <= str) break;
      s = onigenc_get_prev_char_head(ONIG_ENCODING_UTF8, str, s);
      if (s == NULL || s < range) break;
    }
  }
  return ONIG_MISMATCH;
}

static int do_search(regex_t *reg, const UChar *str, const UChar *end, const UChar *start,
                     const UChar *range, OnigRegion *region, OnigOptionType opt, OnigMatchParam *mp) {
  if (MODE_MATCH) return search_by_match(reg, str, end, start, range, region, opt, mp);
  return onig_search_with_param(reg, str, end, start, range, region, opt, mp);
}

static int run_case(Case *c) {
  const UChar *str = c->s->s, *end = str + c->s->len;
  if (c->kind == 0)
    return do_search(c->p->reg, str, end, str + c->start, str + c->range,
                     c->p->region, (OnigOptionType) c->sopt, c->p->mp);
  return onig_match_with_param(c->p->reg, str, end, str + c->start, c->p->region,
                               (OnigOptionType) c->sopt, c->p->mp);
}

static void agree(void) {
  for (int i = 0; i < ncases; i++) {
    Case *c = &cases[i];
    if (!c->p->reg) { printf("%d CERR %d\n", c->cid, c->p->err); continue; }
    int r = run_case(c);
    if (r >= 0) {
      OnigRegion *rg = c->p->region;
      printf("%d %d %d", c->cid, r, rg->num_regs);
      for (int k = 0; k < rg->num_regs; k++) printf(" %d %d", rg->beg[k], rg->end[k]);
      printf("\n");
    } else printf("%d %d\n", c->cid, r);
  }
}

static volatile long sink;

static void timecmd(double minsec) {
  long calls_per_pass = 0; int ok = 0;
  for (int i = 0; i < ncases; i++) if (cases[i].p->reg) { calls_per_pass += cases[i].weight; ok++; }
  #define PASS do { for (int i = 0; i < ncases; i++) { Case *c = &cases[i]; if (!c->p->reg) continue; \
      for (long w = 0; w < c->weight; w++) sink += run_case(c); } } while (0)
  PASS;  /* warm-up, untimed */
  long long t0 = now_ns(), lim = (long long) (minsec * 1e9); long passes = 0;
  while (passes == 0 || now_ns() - t0 < lim) { PASS; passes++; }
  long long t1 = now_ns();
  double ns = (double) (t1 - t0);
  printf("cases=%d skipped=%d calls_per_pass=%ld passes=%ld sec=%.6f ns_per_call=%.3f sink=%ld\n",
         ok, ncases - ok, calls_per_pass, passes, ns / 1e9, ns / (double) (passes * calls_per_pass), sink & 1);
}

static void scan(const char *subjfile, int pid, double minsec) {
  Pat *p = find_pat(pid);
  if (!p) { fprintf(stderr, "no pid\n"); exit(2); }
  if (!p->reg) { printf("pid=%d CERR %d\n", pid, p->err); return; }
  FILE *f = fopen(subjfile, "rb"); fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
  unsigned char *s = malloc(n + 1); if (fread(s, 1, n, f) != (size_t) n) exit(3); fclose(f);
  long m = 0; int err = 0;
  /* experiment #12's find-all rule (lab/12-ffi-vs-native/bench/cdriver.c:
     137-141): after a match [r, fin), the next start is fin if fin > r,
     else r plus one character */
  #define ONE do { long pos = 0; m = 0; err = 0; while (pos <= n) { \
      int r = do_search(p->reg, s, s + n, s + pos, s + n, p->region, 0, p->mp); \
      if (r >= 0) { m++; long fin = p->region->end[0]; \
        pos = fin > r ? fin : (r < n ? r + enclen(s + r) : n + 1); } \
      else { if (r != ONIG_MISMATCH) err = r; pos = n + 1; } } } while (0)
  ONE;  /* warm-up */
  long matches = m; int e0 = err;
  long long t0 = now_ns(), lim = (long long) (minsec * 1e9); long scans = 0;
  while (scans == 0 || now_ns() - t0 < lim) { ONE; scans++; }
  long long t1 = now_ns();
  double sec = (double) (t1 - t0) / 1e9 / (double) scans;
  printf("pid=%d bytes=%ld matches=%ld err=%d scans=%ld sec_per_scan=%.6f bytes_per_sec=%.1f\n",
         pid, n, matches, e0, scans, sec, (double) n / sec);
}

static void cata(int syntax, int options, const char *hexpat, int len) {
  Pat p; memset(&p, 0, sizeof p);
  p.syntax = syntax; p.options = options; p.pat = unhex(hexpat, &p.plen);
  compile_pat(&p);
  if (!p.reg) { printf("n=%d CERR %d\n", len, p.err); return; }
  unsigned char *s = malloc(len + 2); memset(s, 'a', len); s[len] = '!'; s[len + 1] = 0;
  long long t0 = now_ns();
  int r = do_search(p.reg, s, s + len + 1, s, s + len + 1, p.region, 0, p.mp);
  long long t1 = now_ns();
  const char *o = r >= 0 ? "match" : r == ONIG_MISMATCH ? "nomatch" : r == -17 ? "limit" : "other";
  printf("n=%d result=%d outcome=%s sec=%.6f\n", len, r, o, (double) (t1 - t0) / 1e9);
}

/* per-call overhead of onig_match_with_param (plan step 6): an empty
   pattern (matches at once) and K empty groups followed by a literal
   that fails at the first byte, on the subject "a" at position 0 */
static void overhead(int k, double minsec) {
  for (int which = 0; which < 2; which++) {
    Pat p; memset(&p, 0, sizeof p);
    char buf[4096]; buf[0] = 0;
    if (which == 1) { for (int i = 0; i < k && strlen(buf) < sizeof buf - 4; i++) strcat(buf, "()"); strcat(buf, "b"); }
    p.syntax = 0; p.options = 0; p.pat = (unsigned char *) strdup(buf); p.plen = strlen(buf);
    compile_pat(&p);
    if (!p.reg) { printf("overhead which=%d CERR %d\n", which, p.err); continue; }
    const UChar *s = (const UChar *) "a";
    long iters = 1000;
    for (long i = 0; i < iters; i++) sink += onig_match_with_param(p.reg, s, s + 1, s, p.region, 0, p.mp);
    long long t0 = now_ns(), lim = (long long) (minsec * 1e9); long calls = 0;
    while (calls == 0 || now_ns() - t0 < lim) {
      for (long i = 0; i < iters; i++) sink += onig_match_with_param(p.reg, s, s + 1, s, p.region, 0, p.mp);
      calls += iters;
    }
    long long t1 = now_ns();
    printf("overhead pattern=%s groups=%d calls=%ld ns_per_call=%.3f\n",
           which ? "groups-fail" : "empty", which ? k : 0, calls, (double) (t1 - t0) / (double) calls);
  }
}

int main(int argc, char **argv) {
  OnigEncoding enc[1] = { ONIG_ENCODING_UTF8 };
  onig_initialize(enc, 1);
  if (argc == 4 && !strcmp(argv[1], "agree")) { MODE_MATCH = !strcmp(argv[3], "match"); read_work(argv[2]); agree(); }
  else if (argc == 5 && !strcmp(argv[1], "time")) { MODE_MATCH = !strcmp(argv[3], "match"); read_work(argv[2]); timecmd(atof(argv[4])); }
  else if (argc == 7 && !strcmp(argv[1], "scan")) { MODE_MATCH = !strcmp(argv[5], "match"); read_work(argv[3]); scan(argv[2], atoi(argv[4]), atof(argv[6])); }
  else if (argc == 7 && !strcmp(argv[1], "cata")) { MODE_MATCH = !strcmp(argv[6], "match"); cata(atoi(argv[2]), atoi(argv[3]), argv[4], atoi(argv[5])); }
  else if (argc == 4 && !strcmp(argv[1], "overhead")) overhead(atoi(argv[2]), atof(argv[3]));
  else { fprintf(stderr, "usage: see header\n"); return 2; }
  return 0;
}
