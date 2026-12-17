/* Issue #46, step 7: copy of lab/10-generated-code/driver/vmtime.c (frozen,
   left unedited) for the pilot slice: built against vm/vm.h, whose
   struct vm_entry is {pc, pos}, instead of vm_full.h, and skipping any
   pattern whose code leaves the slice (opcodes 0, 1, 2, 3, 9), as
   driver/vmcheck.c does.  Linked with vm/vm.c or vm_tail.c.  Changes: this
   comment, the #include, and the opcode test of the loader. */
/* Experiment #10, milestone 4 (T4): the timed VM columns.  The VM
   counterpart of driver/cref.c's `time`, `scan` and `cata` commands,
   with vm_match (vm/vm_full.h's interface) in place of Oniguruma.  It is
   linked with one VM object per column: vm/vm_full.c built by GCC or by
   CompCert (stack A, VST), or the C that the Pulse VM extracts to
   through KaRaMeL or F*'s direct back end (stack C).

   The outer loop is driver/vmcheck_full.c's vm_search (cref.c's
   search_by_match with vm_match in place of onig_match_with_param):
   start positions advance by the encoding's character length, as
   search_in_range does.  Limits and stack capacity as vmcheck_full.c
   (decision K): retry limit 10,000,000 per vm_match call; stack capacity
   the pattern's recorded match_stack_limit when non-zero, else 2^20
   entries.  Patterns whose code vmcheck_full.c would skip (a group
   operand outside 1..ngroups, an unknown opcode) are skipped and counted.

   usage:
     vmtime time WORK CODE MINSEC            cref's `time`: whole passes over
                                             the cases, weights included
     vmtime scan SUBJ WORK CODE PID MINSEC   cref's `scan`: find-all loop,
                                             experiment #12's rule
     vmtime cata CODE PID N                  cref's `cata`: one search over
                                             "a"*N "!" with pattern PID of CODE
   Output: the same key=value line as the matching cref command.
   Build: gcc -O3 -DNDEBUG -I<upstream>/src -I../vm vmtime.c <vm object>
          <onig-threaded>/libonig.a   (libonig only for the UTF-8
          character length and previous-head functions, as vmcheck_full) */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <limits.h>
#include "oniguruma.h"
#include "vm.h"

#define RETRY_LIMIT 10000000
#define DEFAULT_CAP (1 << 20)

typedef struct { int pid, nops, ngroups, runs; long stklim;
                 struct vm_op *ops; unsigned char *pool; int npool; } Prog;
typedef struct { int sid; unsigned char *s; size_t len; } Subj;
typedef struct { int cid, kind; long start, range, sopt, weight; Prog *p; Subj *s; } Case;

static Prog *progs; static int nprogs;
static Subj *subs; static int nsubs;
static Case *cases; static int ncases;
static int *regs;
static struct vm_entry *stack;

static unsigned char *unhex(const char *h, int *len) {
  int n = (int) strlen(h) / 2;
  unsigned char *r = malloc(n + 1);
  for (int i = 0; i < n; i++) {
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

static Prog *find_prog(int pid) { for (int i = 0; i < nprogs; i++) if (progs[i].pid == pid) return &progs[i]; return NULL; }
static Subj *find_subj(int sid) { for (int i = 0; i < nsubs; i++) if (subs[i].sid == sid) return &subs[i]; return NULL; }

/* vmcheck_full.c's read_code, unchanged in effect */
static void read_code(const char *file) {
  FILE *f = fopen(file, "r");
  if (!f) { perror("code"); exit(2); }
  char *line = NULL; size_t cap = 0; ssize_t n; Prog *p = NULL; int k = 0;
  while ((n = getline(&line, &cap, f)) > 0) {
    if (line[n - 1] == '\n') line[--n] = 0;
    if (line[0] == 'K') {
      progs = realloc(progs, (nprogs + 1) * sizeof *progs);
      p = &progs[nprogs++]; memset(p, 0, sizeof *p);
      sscanf(line, "K %d %d %d", &p->pid, &p->nops, &p->ngroups);
      p->ops = calloc(p->nops + 1, sizeof *p->ops); p->runs = 1; k = 0;
    } else if (line[0] == 'O') {
      struct vm_op *o = &p->ops[k++];
      sscanf(line, "O %d %d %d", &o->opcode, &o->a, &o->b);
      if (o->opcode < 0 || o->opcode > 9 || (o->opcode >= 4 && o->opcode <= 8)) p->runs = 0;
      if (o->opcode >= 4 && o->opcode <= 6 && (o->a < 1 || o->a > p->ngroups)) p->runs = 0;
    } else if (line[0] == 'T') {
      if (strcmp(line + 2, "-") == 0) { p->pool = calloc(1, 1); p->npool = 0; }
      else p->pool = unhex(line + 2, &p->npool);
    }
  }
  free(line); fclose(f);
  int maxg = 0;
  for (int i = 0; i < nprogs; i++) {
    if (progs[i].ngroups > maxg) maxg = progs[i].ngroups;
    if (progs[i].nops >= INT_MAX) progs[i].runs = 0;
  }
  regs = malloc(sizeof *regs * (size_t) (2 * maxg + 2));
  stack = malloc(sizeof *stack * (size_t) DEFAULT_CAP);
}

/* P (recorded stack limit), S and C lines of a work file */
static void read_work(const char *file) {
  FILE *f = fopen(file, "rb");
  if (!f) { perror("work"); exit(2); }
  char *line = NULL; size_t cap = 0; ssize_t n;
  while ((n = getline(&line, &cap, f)) > 0) {
    if (line[n - 1] == '\n') line[--n] = 0;
    if (line[0] == 'P') {
      int pid, syn, opt; long lim, stk;
      sscanf(line, "P %d %d %d %ld %ld", &pid, &syn, &opt, &lim, &stk);
      Prog *p = find_prog(pid);
      if (p) p->stklim = stk;
    } else if (line[0] == 'S') {
      subs = realloc(subs, (nsubs + 1) * sizeof *subs);
      Subj *s = &subs[nsubs++]; char *hx = malloc(n + 1); int l; hx[0] = 0;
      sscanf(line, "S %d %s", &s->sid, hx);
      s->s = unhex(hx, &l); s->len = (size_t) l; free(hx);
    } else if (line[0] == 'C') {
      cases = realloc(cases, (ncases + 1) * sizeof *cases);
      Case *c = &cases[ncases++]; int pid, sid;
      sscanf(line, "C %d %d %d %d %ld %ld %ld %ld", &c->cid, &pid, &sid, &c->kind,
             &c->start, &c->range, &c->sopt, &c->weight);
      c->p = (Prog *) (long) pid; c->s = (Subj *) (long) sid;
    }
  }
  free(line); fclose(f);
  for (int i = 0; i < ncases; i++) {
    cases[i].p = find_prog((int) (long) cases[i].p);
    cases[i].s = find_subj((int) (long) cases[i].s);
  }
}

static int enclen(const UChar *s) { return ONIGENC_MBC_ENC_LEN(ONIG_ENCODING_UTF8, s); }

static int vm_at(Prog *p, const unsigned char *str, long len, long at) {
  int cap = p->stklim > 0 ? (int) p->stklim : DEFAULT_CAP;
  return vm_match(p->ops, p->nops, p->pool, p->npool, (unsigned char *) str, (int) len, (int) at,
                  regs, p->ngroups, stack, cap, RETRY_LIMIT);
}

/* vmcheck_full.c's vm_search; returns the match length (>= 0) with the
   start in *mstart, -1, or the first error */
static int vm_search(Prog *p, const unsigned char *str, long len, long start, long range, long *mstart) {
  const UChar *end = str + len, *s = str + start, *rg = str + range;
  if (s > end || s < str) return -1;
  if (rg > s) {
    while (1) {
      int r = vm_at(p, str, len, s - str);
      if (r >= 0) { *mstart = s - str; return r; }
      if (r != -1) return r;
      if (s >= rg) break;
      s += enclen(s);
    }
  } else {
    if (rg < str) return -1;
    while (1) {
      int r = vm_at(p, str, len, s - str);
      if (r >= 0) { *mstart = s - str; return r; }
      if (r != -1) return r;
      if (s <= str) break;
      s = onigenc_get_prev_char_head(ONIG_ENCODING_UTF8, str, s);
      if (s == NULL || s < rg) break;
    }
  }
  return -1;
}

static volatile long sink;

static int runnable(Case *c) { return c->p && c->s && c->p->runs; }

static int run_case(Case *c) {
  long ms = c->start;
  if (c->kind == 0) return vm_search(c->p, c->s->s, (long) c->s->len, c->start, c->range, &ms);
  return vm_at(c->p, c->s->s, (long) c->s->len, c->start);
}

static void timecmd(double minsec) {
  long calls_per_pass = 0; int ok = 0;
  for (int i = 0; i < ncases; i++) if (runnable(&cases[i])) { calls_per_pass += cases[i].weight; ok++; }
  #define PASS do { for (int i = 0; i < ncases; i++) { Case *c = &cases[i]; if (!runnable(c)) continue; \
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
  Prog *p = find_prog(pid);
  if (!p) { fprintf(stderr, "no pid\n"); exit(2); }
  if (!p->runs) { printf("pid=%d SKIPPED\n", pid); return; }
  FILE *f = fopen(subjfile, "rb"); fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
  unsigned char *s = malloc(n + 1); if (fread(s, 1, n, f) != (size_t) n) exit(3); fclose(f);
  long m = 0; int err = 0;
  /* cref.c's find-all loop: after a match [r, fin), the next start is
     fin if fin > r, else r plus one character */
  #define ONE do { long pos = 0; m = 0; err = 0; while (pos <= n) { long ms = pos; \
      int r = vm_search(p, s, n, pos, n, &ms); \
      if (r >= 0) { m++; long fin = ms + r; \
        pos = fin > ms ? fin : (ms < n ? ms + enclen(s + ms) : n + 1); } \
      else { if (r != -1) err = r; pos = n + 1; } } } while (0)
  ONE;  /* warm-up */
  long matches = m; int e0 = err;
  long long t0 = now_ns(), lim = (long long) (minsec * 1e9); long scans = 0;
  while (scans == 0 || now_ns() - t0 < lim) { ONE; scans++; }
  long long t1 = now_ns();
  double sec = (double) (t1 - t0) / 1e9 / (double) scans;
  printf("pid=%d bytes=%ld matches=%ld err=%d scans=%ld sec_per_scan=%.6f bytes_per_sec=%.1f\n",
         pid, n, matches, e0, scans, sec, (double) n / sec);
}

static void cata(int pid, int len) {
  Prog *p = find_prog(pid);
  if (!p) { fprintf(stderr, "no pid\n"); exit(2); }
  if (!p->runs) { printf("n=%d SKIPPED\n", len); return; }
  unsigned char *s = malloc(len + 2); memset(s, 'a', len); s[len] = '!'; s[len + 1] = 0;
  long ms = 0;
  long long t0 = now_ns();
  int r = vm_search(p, s, len + 1, 0, len + 1, &ms);
  long long t1 = now_ns();
  /* cref reports the match start for a match */
  int res = r >= 0 ? (int) ms : r;
  const char *o = r >= 0 ? "match" : r == -1 ? "nomatch" : r == -17 ? "limit" : "other";
  printf("n=%d result=%d outcome=%s sec=%.6f\n", len, res, o, (double) (t1 - t0) / 1e9);
}

int main(int argc, char **argv) {
  if (argc == 5 && !strcmp(argv[1], "time")) { read_code(argv[3]); read_work(argv[2]); timecmd(atof(argv[4])); }
  else if (argc == 7 && !strcmp(argv[1], "scan")) { read_code(argv[4]); read_work(argv[3]); scan(argv[2], atoi(argv[5]), atof(argv[6])); }
  else if (argc == 5 && !strcmp(argv[1], "cata")) { read_code(argv[2]); cata(atoi(argv[3]), atoi(argv[4])); }
  else { fprintf(stderr, "usage: see header\n"); return 2; }
  return 0;
}
