/* labels-as-values (GCC computed goto): the dispatch of direct-threaded match_at */
int run(int n) {
  static void *t[] = { &&a, &&b };
  int k = 0;
  goto *t[n & 1];
 a: k += 1; return k;
 b: k += 2; return k;
}
