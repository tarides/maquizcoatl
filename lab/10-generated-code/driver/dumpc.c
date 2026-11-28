/* Experiment #10, step 3: compile every pattern of a work file (experiment
   #12's format) on the onig-dump build (Debug, -DONIG_DEBUG_COMPILE) and
   write the bytecode dump that onig_compile prints on stderr
   (upstream/src/regint.h:55, DBGFP) to its own file, OUTDIR/<pid>.dump.
   Only the public API is used (DEV-005).

   usage: dumpc WORK OUTDIR    -> OUTDIR/<pid>.dump, OUTDIR/status.tsv
   status.tsv: pid syntax options err ncaptures
     err = onig_new's return (0 = ONIG_NORMAL); syntax 8 (non-UTF-8) and
     9 (other syntax) are not compiled and get err = "unsupported".
   Build: gcc -O2 -I<upstream>/src dumpc.c <onig-dump>/libonig.a */
#define _POSIX_C_SOURCE 200809L
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "oniguruma.h"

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

static OnigSyntaxType *syntax_of(int s) {
  return s == 1 ? ONIG_SYNTAX_RUBY : s == 2 ? ONIG_SYNTAX_PERL_NG : ONIG_SYNTAX_ONIGURUMA;
}

int main(int argc, char **argv) {
  if (argc != 3) { fprintf(stderr, "usage: dumpc WORK OUTDIR\n"); return 2; }
  OnigEncoding enc[1] = { ONIG_ENCODING_UTF8 };
  onig_initialize(enc, 1);
  FILE *w = fopen(argv[1], "rb");
  if (!w) { perror("work"); return 2; }
  char path[4096];
  snprintf(path, sizeof path, "%s/status.tsv", argv[2]);
  FILE *st = fopen(path, "w");
  if (!st) { perror("status"); return 2; }
  int saved = dup(2);
  char *line = NULL; size_t cap = 0; ssize_t n;
  while ((n = getline(&line, &cap, w)) > 0) {
    if (line[0] != 'P') continue;
    if (line[n - 1] == '\n') line[--n] = 0;
    int pid, syn, opt; long lim, stk;
    char *hx = malloc(n + 1); hx[0] = 0;
    sscanf(line, "P %d %d %d %ld %ld %s", &pid, &syn, &opt, &lim, &stk, hx);
    if (syn == 8 || syn == 9) {
      fprintf(st, "%d %d %d unsupported 0\n", pid, syn, opt);
      free(hx); continue;
    }
    size_t plen; unsigned char *pat = unhex(hx, &plen); free(hx);
    snprintf(path, sizeof path, "%s/%d.dump", argv[2], pid);
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
    if (fd < 0) { perror("dump"); return 2; }
    fflush(stderr); dup2(fd, 2); close(fd);
    regex_t *reg; OnigErrorInfo einfo;
    int r = onig_new(&reg, pat, pat + plen, (OnigOptionType) opt, ONIG_ENCODING_UTF8,
                     syntax_of(syn), &einfo);
    fflush(stderr); dup2(saved, 2);
    int ncap = 0;
    if (r == ONIG_NORMAL) { ncap = onig_number_of_captures(reg); onig_free(reg); }
    fprintf(st, "%d %d %d %d %d\n", pid, syn, opt, r == ONIG_NORMAL ? 0 : r, ncap);
    free(pat);
  }
  free(line); fclose(w); fclose(st);
  onig_end();
  return 0;
}
