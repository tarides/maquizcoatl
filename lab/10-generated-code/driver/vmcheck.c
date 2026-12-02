/* Experiment #10, P0: check vm/vm.c against onig-threaded on the pilot
   slice's cases (plans/10-generated-code.md, P0 "One C source").
   Reads a tier's work file (experiment #12's format, P S C lines) and
   its VM bytecode (classify/classify.py: K O T blocks), keeps the
   patterns whose operations are all in the slice (opcodes 0 1 2 3 9),
   and prints, for each of their calls, a line in driver/cref.c's
   `agree` format:  cid r nregs beg0 end0 ...  or  cid r  (r < 0).
   Search calls (kind 0) run vm_match at each start position, advancing
   by the encoding's character length as cref's match mode does (P0's
   trusted outer loop); match calls (kind 1) run it once.  Groups are
   reported unset (-1 -1): the slice has no capture operation.
   Limits (decision K): retry limit 10,000,000; stack capacity the
   recorded match_stack_limit when non-zero, else 2^20 entries.
   usage: vmcheck WORK CODE > out
   Build: gcc -O3 -DNDEBUG -I<upstream>/src -I../vm vmcheck.c ../vm/vm.c <onig-threaded>/libonig.a */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "oniguruma.h"
#include "vm.h"

#define RETRY_LIMIT 10000000
#define DEFAULT_CAP (1 << 20)

typedef struct { int pid, nops, ngroups, slice; long stklim;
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
      p->ops = calloc(p->nops + 1, sizeof *p->ops); p->slice = 1; k = 0;
    } else if (line[0] == 'O') {
      struct vm_op *o = &p->ops[k++];
      sscanf(line, "O %d %d %d", &o->opcode, &o->a, &o->b);
      if (!(o->opcode == 0 || o->opcode == 1 || o->opcode == 2 || o->opcode == 3 || o->opcode == 9))
        p->slice = 0;
    } else if (line[0] == 'T') {
      if (strcmp(line + 2, "-") == 0) { p->pool = calloc(1, 1); p->npool = 0; }
      else p->pool = unhex(line + 2, &p->npool);
    }
  }
  free(line); fclose(f);
}

static int enclen(const UChar *s) { return ONIGENC_MBC_ENC_LEN(ONIG_ENCODING_UTF8, s); }

static int vm_at(Prog *p, Subj *s, long at, struct vm_entry *stack) {
  int cap = p->stklim > 0 ? (int) p->stklim : DEFAULT_CAP;
  return vm_match(p->ops, p->nops, p->pool, p->npool, s->s, (int) s->len, (int) at,
                  NULL, 0, stack, cap, RETRY_LIMIT);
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
  if (argc != 3) { fprintf(stderr, "usage: vmcheck WORK CODE\n"); return 2; }
  read_code(argv[2]);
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
  int ncases = 0, nslice = 0;
  for (int i = 0; i < ncl; i++) {
    int cid, pid, sid, kind; long start, range, sopt, weight;
    sscanf(cl[i], "C %d %d %d %d %ld %ld %ld %ld", &cid, &pid, &sid, &kind, &start, &range, &sopt, &weight);
    ncases++;
    Prog *p = find_prog(pid); Subj *s = find_subj(sid);
    if (!p || !s || !p->slice) continue;
    nslice++;
    long ms = start; int r;
    if (kind == 0) r = vm_search(p, s, start, range, stack, &ms);
    else r = vm_at(p, s, start, stack);
    if (r >= 0) {
      printf("%d %ld %d %ld %ld", cid, kind == 0 ? ms : (long) r, p->ngroups + 1, ms, ms + r);
      for (int k = 0; k < p->ngroups; k++) printf(" -1 -1");
      printf("\n");
    } else printf("%d %d\n", cid, r);
  }
  fprintf(stderr, "cases=%d slice_cases=%d slice_patterns=", ncases, nslice);
  int np = 0; for (int i = 0; i < nprogs; i++) np += progs[i].slice;
  fprintf(stderr, "%d of %d\n", np, nprogs);
  return 0;
}
