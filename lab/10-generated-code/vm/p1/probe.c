/* Experiment #10, P1: the switch probe (plans/10-generated-code.md, P1).
   The dispatch shape of vm/vm.c: a switch on an int with breaking cases,
   a returning case and a default. */
int probe(int op, int x) {
  int r;
  r = 0;
  switch (op) {
  case 0:
    r = x;
    break;
  case 9:
    return 9;
  default:
    r = 2;
    break;
  }
  return r;
}
