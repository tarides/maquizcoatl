/* Issue #46, stage 1: two handlers that tail-call each other through a
   table (plans/10-tail-call-dispatch.md, step 1).

   STEP a: acc += a, then pc + 1.  JUMP a: pc = a.  Each handler returns
   acc when fuel is 0, and otherwise spends one unit and executes its
   operation.  main runs STEP 1; JUMP 0 with fuel 100,000,000 and returns
   0 if the result is 50,000,000.

   Written in the subset VST accepts: one call or memory access per
   expression, declarations at the top.  The first dispatch, in run,
   passes the address of run's local ctx, so it is a plain call: a
   musttail call would end that local's lifetime first. */
#include "tail.h"

struct op { int opcode; int a; };
struct ctx { struct op *code; int n; };

typedef unsigned handler(struct ctx *c, int pc, unsigned acc, int fuel);

unsigned h_step(struct ctx *c, int pc, unsigned acc, int fuel);
unsigned h_jump(struct ctx *c, int pc, unsigned acc, int fuel);

/* Not const: with a const table whose contents it knows, LLVM's -O2 for
   wasm32 replaces handlers[op] with direct calls, turns h_step's self-call
   into a loop, and wasm-opt then inlines both handlers into main, so the
   stack-depth test no longer tests dispatch (step 3, first matrix run). */
handler *handlers[2] = { h_step, h_jump };

unsigned h_step(struct ctx *c, int pc, unsigned acc, int fuel)
{
  struct op *code;
  int a;
  int op;
  handler *f;
  if (fuel == 0) {
    return acc;
  }
  fuel = fuel - 1;
  code = c->code;
  a = code[pc].a;
  acc = acc + (unsigned) a;
  pc = pc + 1;
  op = code[pc].opcode;
  f = handlers[op];
  TAIL_RETURN f(c, pc, acc, fuel);
}

unsigned h_jump(struct ctx *c, int pc, unsigned acc, int fuel)
{
  struct op *code;
  int op;
  handler *f;
  if (fuel == 0) {
    return acc;
  }
  fuel = fuel - 1;
  code = c->code;
  pc = code[pc].a;
  op = code[pc].opcode;
  f = handlers[op];
  TAIL_RETURN f(c, pc, acc, fuel);
}

unsigned run(struct op *code, int n, int fuel)
{
  struct ctx c;
  int op;
  handler *f;
  unsigned r;
  c.code = code;
  c.n = n;
  op = code[0].opcode;
  f = handlers[op];
  r = f(&c, 0, 0, fuel);
  return r;
}

int main(void)
{
  struct op prog[2];
  unsigned r;
  prog[0].opcode = 0;
  prog[0].a = 1;
  prog[1].opcode = 1;
  prog[1].a = 0;
  r = run(prog, 2, 100000000);
  if (r == 50000000) {
    return 0;
  }
  return 1;
}
