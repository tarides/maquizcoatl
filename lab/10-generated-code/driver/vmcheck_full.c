/* Experiment #10, P4: check vm/vm_full.c (the full design) against
   onig-threaded on every case of a tier (plans/10-generated-code.md,
   P4; vm/DESIGN.md section 6).  The sibling of driver/vmcheck.c, which
   checked the pilot slice: same inputs, same outer loop, same limits,
   same output (driver/cref.c's `agree` format:  cid r nregs beg0 end0
   ...  or  cid r  (r < 0)), but every pattern of the tier runs, and the
   groups come from vm_match's `regs`.
   A pattern whose code breaks a precondition of vm_match that decode
   does not check (a group operand outside 1..ngroups, or ncode at
   INT_MAX) is skipped and counted on stderr.
   Limits (decision K): retry limit 10,000,000; stack capacity the
   recorded match_stack_limit when non-zero, else 2^20 entries; the
   environment variable VM_STACK_CAP, when set, replaces it for every
   call (the stack-limit probe of vm/p4a.sh).
   usage: vmcheck_full WORK CODE > out
   Build: gcc -O3 -DNDEBUG -I<upstream>/src -I../vm vmcheck_full.c ../vm/vm_full.c <onig-threaded>/libonig.a */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "oniguruma.h"
#include <limits.h>
#include "vm_full.h"

#define RETRY_LIMIT 10000000
#define DEFAULT_CAP (1 << 20)

typedef struct { int pid, nops, ngroups, runs; long stklim;
                 struct vm_op *ops; unsigned char *pool; int npool; } Prog;
typedef struct { int sid; unsigned char *s; size_t len; } Subj;

static Prog *progs; static int nprogs;
static Subj *subs; static int nsubs;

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

static Prog *find_prog(int pid) { for (int i = 0; i < nprogs; i++) if (progs[i].pid == pid) return &progs[i]; return NULL; }
static Subj *find_subj(int sid) { for (int i = 0; i < nsubs; i++) if (subs[i].sid == sid) return &subs[i]; return NULL; }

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
      if (o->opcode < 0 || o->opcode > 9) p->runs = 0;
      if (o->opcode >= 4 && o->opcode <= 6 && (o->a < 1 || o->a > p->ngroups)) p->runs = 0;
    } else if (line[0] == 'T') {
      if (strcmp(line + 2, "-") == 0) { p->pool = calloc(1, 1); p->npool = 0; }
      else p->pool = unhex(line + 2, &p->npool);
    }
  }
  free(line); fclose(f);
}

static int enclen(const UChar *s) { return ONIGENC_MBC_ENC_LEN(ONIG_ENCODING_UTF8, s); }

static int *regs;
static int cap_override;

static int vm_at(Prog *p, Subj *s, long at, struct vm_entry *stack) {
  int cap = p->stklim > 0 ? (int) p->stklim : DEFAULT_CAP;
  if (cap_override > 0) cap = cap_override;
  return vm_match(p->ops, p->nops, p->pool, p->npool, s->s, (int) s->len, (int) at,
                  regs, p->ngroups, stack, cap, RETRY_LIMIT);
}

/* cref.c's search_by_match with vm_match in place of
   onig_match_with_param; *mstart receives the match start */
static int vm_search(Prog *p, Subj *sj, long start, long range, struct vm_entry *stack, long *mstart) {
  const UChar *str = sj->s, *end = str + sj->len, *s = str + start, *rg = str + range;
  if (s > end || s < str) return -1;
  if (rg > s) {
    while (1) {
      int r = vm_at(p, sj, s - str, stack);
      if (r >= 0) { *mstart = s - str; return r; }
      if (r != -1) return r;
      if (s >= rg) break;
      s += enclen(s);
    }
  } else {
    if (rg < str) return -1;
    while (1) {
      int r = vm_at(p, sj, s - str, stack);
      if (r >= 0) { *mstart = s - str; return r; }
      if (r != -1) return r;
      if (s <= str) break;
      s = onigenc_get_prev_char_head(ONIG_ENCODING_UTF8, str, s);
      if (s == NULL || s < rg) break;
    }
  }
  return -1;
}

int main(int argc, char **argv) {
  if (argc != 3) { fprintf(stderr, "usage: vmcheck_full WORK CODE\n"); return 2; }
  read_code(argv[2]);
  if (getenv("VM_STACK_CAP")) cap_override = atoi(getenv("VM_STACK_CAP"));
  FILE *f = fopen(argv[1], "rb");
  if (!f) { perror("work"); return 2; }
  char *line = NULL; size_t cap = 0; ssize_t n;
  struct vm_entry *stack = malloc(sizeof *stack * (size_t) DEFAULT_CAP);
  /* first pass: P (limits) and S lines; C lines are kept in order */
  char **cl = NULL; int ncl = 0;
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
      cl = realloc(cl, (ncl + 1) * sizeof *cl); cl[ncl++] = strdup(line);
    }
  }
  free(line); fclose(f);
  int maxg = 0;
  for (int i = 0; i < nprogs; i++) {
    if (progs[i].ngroups > maxg) maxg = progs[i].ngroups;
    if (progs[i].nops >= INT_MAX) progs[i].runs = 0;
  }
  regs = malloc(sizeof *regs * (size_t) (2 * maxg + 2));
  int ncases = 0, nrun = 0;
  for (int i = 0; i < ncl; i++) {
    int cid, pid, sid, kind; long start, range, sopt, weight;
    sscanf(cl[i], "C %d %d %d %d %ld %ld %ld %ld", &cid, &pid, &sid, &kind, &start, &range, &sopt, &weight);
    ncases++;
    Prog *p = find_prog(pid); Subj *s = find_subj(sid);
    if (!p || !s || !p->runs) continue;
    nrun++;
    long ms = start; int r;
    if (kind == 0) r = vm_search(p, s, start, range, stack, &ms);
    else r = vm_at(p, s, start, stack);
    if (r >= 0) {
      printf("%d %ld %d %ld %ld", cid, kind == 0 ? ms : (long) r, p->ngroups + 1, ms, ms + r);
      for (int k = 0; k < p->ngroups; k++) printf(" %d %d", regs[2 * k], regs[2 * k + 1]);
      printf("\n");
    } else printf("%d %d\n", cid, r);
  }
  fprintf(stderr, "cases=%d run_cases=%d run_patterns=", ncases, nrun);
  int np = 0; for (int i = 0; i < nprogs; i++) np += progs[i].runs;
  fprintf(stderr, "%d of %d\n", np, nprogs);
  return 0;
}
