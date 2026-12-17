/* Issue #46, stage 1: the guaranteed tail call, spelled so that the same
   file goes through clightgen (plans/10-tail-call-dispatch.md, step 2).

   Tested in this order:
   1. __COMPCERT__ (clightgen, ccomp) or TAIL_PLAIN (the control builds of
      step 3): a plain return.  __COMPCERT__ comes first because CompCert
      preprocesses with the host's gcc -E, where __has_attribute(musttail)
      may hold.
   2. __has_attribute(musttail): GCC 15 and later, Clang.
   3. Otherwise a plain return, with no guarantee.
   TAIL_GUARANTEED is 1 only in case 2. */
#ifndef TAIL_H
#define TAIL_H

#if defined(__COMPCERT__) || defined(TAIL_PLAIN)
#define TAIL_RETURN return
#define TAIL_GUARANTEED 0
#elif defined(__has_attribute)
#if __has_attribute(musttail)
#define TAIL_RETURN __attribute__((musttail)) return
#define TAIL_GUARANTEED 1
#endif
#endif

#ifndef TAIL_RETURN
#define TAIL_RETURN return
#define TAIL_GUARANTEED 0
#endif

#endif
