/* group operand 0 (outside DESIGN.md 6.3's 1..nregs): MEM_START 0, END */
#include <stdio.h>
#include <stdint.h>
#ifdef DESIGN
#include "vm_full.h"
typedef struct vm_op OP; typedef struct vm_entry EN;
#else
#include "Custard.h"
typedef vm_op OP; typedef vm_entry EN;
#endif
int main(void) {
  OP code[2] = {{4, 0, 0}, {9, 0, 0}};
  int buf[6] = {111, 222, 0, 0, 333, 444};
  EN stack[4]; unsigned char s[1] = {'x'};
  int r = vm_match(code, 2, s, 0, s, 1, 0, buf + 2, 1, stack, 4, 100);
  printf("r=%d buf=%d %d %d %d %d %d\n", r, buf[0], buf[1], buf[2], buf[3], buf[4], buf[5]);
  return 0;
}
