/* Issue #48: experiment #10's full VM (lab/10-generated-code/vm/vm_full.c,
   frozen, left unedited) with tail-call dispatch, for timing only (no
   proof).  Same vm_full.h interface and results.

   Each operation is a handler; every handler ends by dispatching to the
   next through vm_full_handlers with TAIL_RETURN
   (lab/10-tail-call-dispatch/probe/tail.h), after checking pc < ncode as
   vm_full.c does (else h_fail).  Unlike issue #46's slice, the handlers
   take code and ncode as arguments, so a dispatch reads no context field:
   (ctx, code, ncode, pc, pos, sp) are the six integer-register arguments
   of x86-64.  retries, changed only on failure, lives in the context.
   The table is not const (issue #46, entry 3).  vm_match's first dispatch
   is a plain call: it passes the address of its local context. */
#include "vm_full.h"
#include "tail.h"

struct ctx {
  unsigned char *strs;
  unsigned char *subject;
  int len;
  int start;
  int *regs;
  int nregs;
  struct vm_entry *stack;
  int stack_cap;
  int retry_limit;
  int retries;
};

typedef int handler(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp);

static int h_str(struct ctx *, struct vm_op *, int, int, int, int);
static int h_push(struct ctx *, struct vm_op *, int, int, int, int);
static int h_jump(struct ctx *, struct vm_op *, int, int, int, int);
static int h_fail(struct ctx *, struct vm_op *, int, int, int, int);
static int h_mem_start(struct ctx *, struct vm_op *, int, int, int, int);
static int h_mem_start_push(struct ctx *, struct vm_op *, int, int, int, int);
static int h_mem_end(struct ctx *, struct vm_op *, int, int, int, int);
static int h_empty_start(struct ctx *, struct vm_op *, int, int, int, int);
static int h_empty_end(struct ctx *, struct vm_op *, int, int, int, int);
static int h_end(struct ctx *, struct vm_op *, int, int, int, int);

handler *vm_full_handlers[10] = {
  h_str, h_push, h_jump, h_fail, h_mem_start,
  h_mem_start_push, h_mem_end, h_empty_start, h_empty_end, h_end
};

#define DISPATCH                                                      \
  do {                                                                \
    if (pc < ncode) {                                                 \
      TAIL_RETURN vm_full_handlers[code[pc].opcode](c, code, ncode, pc, pos, sp); \
    }                                                                 \
    TAIL_RETURN h_fail(c, code, ncode, pc, pos, sp);                  \
  } while (0)

/* STR: bytes [a, a+b) of the pool */
static int h_str(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int a = code[pc].a, b = code[pc].b, i;
  if (b > c->len - pos) {
    TAIL_RETURN h_fail(c, code, ncode, pc, pos, sp);
  }
  for (i = 0; i < b; i++) {
    if (c->subject[pos + i] != c->strs[a + i]) {
      TAIL_RETURN h_fail(c, code, ncode, pc, pos, sp);
    }
  }
  pos = pos + b;
  pc = pc + 1;
  DISPATCH;
}

/* PUSH a: alternative (a, pos) */
static int h_push(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  if (sp >= c->stack_cap) {
    return -15;
  }
  c->stack[sp].tag = 0;
  c->stack[sp].a = code[pc].a;
  c->stack[sp].b = pos;
  c->stack[sp].c = 0;
  sp = sp + 1;
  pc = pc + 1;
  DISPATCH;
}

/* JUMP a */
static int h_jump(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  pc = code[pc].a;
  DISPATCH;
}

/* MEM_START a: start := pos, end kept */
static int h_mem_start(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int a = code[pc].a;
  c->regs[2 * a - 2] = pos;
  pc = pc + 1;
  DISPATCH;
}

/* MEM_START_PUSH a: save (start, end), then start := pos, end := None */
static int h_mem_start_push(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int a;
  if (sp >= c->stack_cap) {
    return -15;
  }
  a = code[pc].a;
  c->stack[sp].tag = 1;
  c->stack[sp].a = a;
  c->stack[sp].b = c->regs[2 * a - 2];
  c->stack[sp].c = c->regs[2 * a - 1];
  sp = sp + 1;
  c->regs[2 * a - 2] = pos;
  c->regs[2 * a - 1] = -1;
  pc = pc + 1;
  DISPATCH;
}

/* MEM_END a: end := pos, start kept */
static int h_mem_end(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int a = code[pc].a;
  c->regs[2 * a - 1] = pos;
  pc = pc + 1;
  DISPATCH;
}

/* EMPTY_START a: iteration start (a, pos) */
static int h_empty_start(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  if (sp >= c->stack_cap) {
    return -15;
  }
  c->stack[sp].tag = 2;
  c->stack[sp].a = code[pc].a;
  c->stack[sp].b = pos;
  c->stack[sp].c = 0;
  sp = sp + 1;
  pc = pc + 1;
  DISPATCH;
}

/* EMPTY_END a: the innermost EMPTY_START with id a; at the same position,
   the iteration was empty: skip the next operation (the loop's JUMP) */
static int h_empty_end(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int a = code[pc].a, i = sp, found = 0, p0 = 0;
  while (i > 0) {
    i = i - 1;
    if (c->stack[i].tag == 2 && c->stack[i].a == a) {
      p0 = c->stack[i].b;
      found = 1;
      break;
    }
  }
  if (found != 0 && p0 == pos) {
    pc = pc + 2;
  } else {
    pc = pc + 1;
  }
  DISPATCH;
}

/* END: report groups whose start and end are both set; the match length */
static int h_end(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int i, s0, e0;
  (void) code; (void) ncode; (void) pc; (void) sp;
  for (i = 0; i < c->nregs; i++) {
    s0 = c->regs[2 * i];
    e0 = c->regs[2 * i + 1];
    if (s0 < 0) {
      c->regs[2 * i + 1] = -1;
    }
    if (e0 < 0) {
      c->regs[2 * i] = -1;
    }
  }
  return pos - c->start;
}

/* FAIL, a failed STR, and a pc outside the code: STACK_POP, then
   CHECK_RETRY_LIMIT_IN_MATCH (regexec.c:4674-4677), in vm_full.c's order */
static int h_fail(struct ctx *c, struct vm_op *code, int ncode, int pc, int pos, int sp)
{
  int tag, a;
  c->retries = c->retries + 1;
  if (c->retries >= c->retry_limit) {
    return -17;
  }
  /* pop to the first alternative, restoring saved captures and dropping
     iteration starts (#9's Vm.pop) */
  for (;;) {
    if (sp == 0) {
      return -1;                /* popped the OP_FINISH sentinel */
    }
    sp = sp - 1;
    tag = c->stack[sp].tag;
    if (tag == 0) {
      pc = c->stack[sp].a;
      pos = c->stack[sp].b;
      break;
    }
    if (tag == 1) {
      a = c->stack[sp].a;
      c->regs[2 * a - 2] = c->stack[sp].b;
      c->regs[2 * a - 1] = c->stack[sp].c;
    }
  }
  DISPATCH;
}

int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit)
{
  struct ctx c;
  int i, r;
  (void) nstrs;
  /* no capture set: (None, None) for every group (#9's empty mcaps) */
  for (i = 0; i < nregs; i++) {
    regs[2 * i] = -1;
    regs[2 * i + 1] = -1;
  }
  c.strs = strs;
  c.subject = subject;
  c.len = len;
  c.start = start;
  c.regs = regs;
  c.nregs = nregs;
  c.stack = stack;
  c.stack_cap = stack_cap;
  c.retry_limit = retry_limit;
  c.retries = 0;
  if (0 < ncode) {
    r = vm_full_handlers[code[0].opcode](&c, code, ncode, 0, start, 0);
  } else {
    r = h_fail(&c, code, ncode, 0, start, 0);
  }
  return r;
}
