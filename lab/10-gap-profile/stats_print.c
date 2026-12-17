/* Issue #50: print Oniguruma's ONIG_DEBUG_STATISTICS opcode counts on
   stderr at exit (linked with experiment #10's driver/cref.c, unedited,
   and a libonig built with -DONIG_DONT_OPTIMIZE -DONIG_DEBUG_STATISTICS). */
#include <stdio.h>
extern void onig_statistics_init(void);
extern int onig_print_statistics(FILE *f);
__attribute__((constructor)) static void stats_init(void) { onig_statistics_init(); }
__attribute__((destructor)) static void stats_print(void) { onig_print_statistics(stderr); }
