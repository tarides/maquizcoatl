/* Issue #46, stage 2: experiment #10's pilot slice (lab/10-generated-code/
   vm/vm.c) with tail-call dispatch (plans/10-tail-call-dispatch.md, step 5).

   Same vm_match signature and results as vm.c, on the slice's opcodes STR,
   PUSH, JUMP, FAIL and END.  Each handler is a function that ends by
   dispatching to the next one through vm_handlers, with TAIL_RETURN
   (probe/tail.h).  Every dispatch checks pc < ncode first, as vm.c does,
   and goes to h_fail otherwise.  h_fail does vm.c's failure handling in
   vm.c's order (vm.c:82-90).  Opcodes 4-8 map to h_fail, as vm.c's default
   does; the proof's precondition excludes them and any opcode outside 0-9.

   vm_match owns the context and passes its address, so its first dispatch
   is a plain call: a musttail call would end the context's lifetime first.
   The table is not const, so that the compiler cannot devirtualise the
   dispatch (stage 1, entry 3).  Written in the subset VST accepts: one
   call or memory access per expression, declarations at the top. */
#include "vm.h"
#include "tail.h"

struct vm_ctx {
  struct vm_op *code;
  int ncode;
  unsigned char *strs;
  unsigned char *subject;
  int len;
  int start;
  struct vm_entry *stack;
  int stack_cap;
  int retry_limit;
};

typedef int handler(struct vm_ctx *c, int pc, int pos, int sp, int retries);

int h_str(struct vm_ctx *c, int pc, int pos, int sp, int retries);
int h_push(struct vm_ctx *c, int pc, int pos, int sp, int retries);
int h_jump(struct vm_ctx *c, int pc, int pos, int sp, int retries);
int h_fail(struct vm_ctx *c, int pc, int pos, int sp, int retries);
int h_end(struct vm_ctx *c, int pc, int pos, int sp, int retries);

handler *vm_handlers[10] = {
  h_str, h_push, h_jump, h_fail, h_fail,
  h_fail, h_fail, h_fail, h_fail, h_end
};

/* STR a b: bytes [a, a+b) of the pool must be at pos */
int h_str(struct vm_ctx *c, int pc, int pos, int sp, int retries)
{
  struct vm_op *code;
  unsigned char *subject;
  unsigned char *strs;
  int a;
  int b;
  int i;
  int c1;
  int c2;
  int len;
  int n;
  int op;
  handler *f;
  code = c->code;
  a = code[pc].a;
  b = code[pc].b;
  len = c->len;
  if (b > len - pos) {
    TAIL_RETURN h_fail(c, pc, pos, sp, retries);
  }
  subject = c->subject;
  strs = c->strs;
  i = 0;
  while (i < b) {
    c1 = subject[pos + i];
    c2 = strs[a + i];
    if (c1 != c2) {
      TAIL_RETURN h_fail(c, pc, pos, sp, retries);
    }
    i = i + 1;
  }
  pos = pos + b;
  pc = pc + 1;
  n = c->ncode;
  if (pc < n) {
    op = code[pc].opcode;
    f = vm_handlers[op];
    TAIL_RETURN f(c, pc, pos, sp, retries);
  }
  TAIL_RETURN h_fail(c, pc, pos, sp, retries);
}

/* PUSH a: alternative (a, pos) */
int h_push(struct vm_ctx *c, int pc, int pos, int sp, int retries)
{
  struct vm_op *code;
  struct vm_entry *stack;
  int cap;
  int a;
  int n;
  int op;
  handler *f;
  cap = c->stack_cap;
  if (sp >= cap) {
    return -15;
  }
  code = c->code;
  a = code[pc].a;
  stack = c->stack;
  stack[sp].pc = a;
  stack[sp].pos = pos;
  sp = sp + 1;
  pc = pc + 1;
  n = c->ncode;
  if (pc < n) {
    op = code[pc].opcode;
    f = vm_handlers[op];
    TAIL_RETURN f(c, pc, pos, sp, retries);
  }
  TAIL_RETURN h_fail(c, pc, pos, sp, retries);
}

/* JUMP a */
int h_jump(struct vm_ctx *c, int pc, int pos, int sp, int retries)
{
  struct vm_op *code;
  int n;
  int op;
  handler *f;
  code = c->code;
  pc = code[pc].a;
  n = c->ncode;
  if (pc < n) {
    op = code[pc].opcode;
    f = vm_handlers[op];
    TAIL_RETURN f(c, pc, pos, sp, retries);
  }
  TAIL_RETURN h_fail(c, pc, pos, sp, retries);
}

/* FAIL, a failed STR, and a pc outside the code: STACK_POP, then
   CHECK_RETRY_LIMIT_IN_MATCH (regexec.c:4674-4677), in vm.c's order */
int h_fail(struct vm_ctx *c, int pc, int pos, int sp, int retries)
{
  struct vm_op *code;
  struct vm_entry *stack;
  int lim;
  int n;
  int op;
  handler *f;
  retries = retries + 1;
  lim = c->retry_limit;
  if (retries >= lim) {
    return -17;
  }
  if (sp == 0) {
    return -1;                  /* popped the OP_FINISH sentinel */
  }
  sp = sp - 1;
  stack = c->stack;
  pc = stack[sp].pc;
  pos = stack[sp].pos;
  n = c->ncode;
  if (pc < n) {
    code = c->code;
    op = code[pc].opcode;
    f = vm_handlers[op];
    TAIL_RETURN f(c, pc, pos, sp, retries);
  }
  TAIL_RETURN h_fail(c, pc, pos, sp, retries);
}

/* END: the match length */
int h_end(struct vm_ctx *c, int pc, int pos, int sp, int retries)
{
  int start;
  start = c->start;
  return pos - start;
}

int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit)
{
  struct vm_ctx c;
  int op;
  handler *f;
  int r;
  c.code = code;
  c.ncode = ncode;
  c.strs = strs;
  c.subject = subject;
  c.len = len;
  c.start = start;
  c.stack = stack;
  c.stack_cap = stack_cap;
  c.retry_limit = retry_limit;
  if (0 < ncode) {
    op = code[0].opcode;
    f = vm_handlers[op];
    r = f(&c, 0, start, 0, 0);
    return r;
  }
  r = h_fail(&c, 0, start, 0, 0);
  return r;
}
