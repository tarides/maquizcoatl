/* Experiment #10, P4 Pulse route: the generated C against the design's
   interface (vm/vm_full.h).  Compiled with -Werror against each back
   end's generated header (Custard.h), so that a dropped or changed
   parameter of vm_match (FStar#4932) or a different struct layout is a
   compile error.  Nothing is run. */
#include <stddef.h>
#include <stdint.h>
#define vm_match vm_match_design
#include "vm_full.h"
#undef vm_match
#include "Custard.h"

/* the C types the generated code uses are the design's */
_Static_assert(_Generic((int32_t) 0, int: 1, default: 0), "int32_t is int");
_Static_assert(_Generic((uint8_t) 0, unsigned char: 1, default: 0), "uint8_t is unsigned char");

/* struct layouts */
_Static_assert(sizeof(struct vm_op) == sizeof(vm_op), "vm_op size");
_Static_assert(offsetof(struct vm_op, opcode) == offsetof(vm_op, opcode), "vm_op.opcode");
_Static_assert(offsetof(struct vm_op, a) == offsetof(vm_op, a), "vm_op.a");
_Static_assert(offsetof(struct vm_op, b) == offsetof(vm_op, b), "vm_op.b");
_Static_assert(sizeof(struct vm_entry) == sizeof(vm_entry), "vm_entry size");
_Static_assert(offsetof(struct vm_entry, tag) == offsetof(vm_entry, tag), "vm_entry.tag");
_Static_assert(offsetof(struct vm_entry, a) == offsetof(vm_entry, a), "vm_entry.a");
_Static_assert(offsetof(struct vm_entry, b) == offsetof(vm_entry, b), "vm_entry.b");
_Static_assert(offsetof(struct vm_entry, c) == offsetof(vm_entry, c), "vm_entry.c");

/* vm_match has vm_full.h's twelve parameters, in order */
int32_t (*const vm_match_check)(vm_op *, int32_t, uint8_t *, int32_t, uint8_t *, int32_t,
                                int32_t, int32_t *, int32_t, vm_entry *, int32_t,
                                int32_t) = vm_match;
