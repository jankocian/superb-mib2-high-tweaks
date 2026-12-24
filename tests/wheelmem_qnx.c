/* Runs on QNX 6.5: this process stands in for the radio program, with the button table at its real address.
 * It starts wheelmem and looks at its own table afterwards. Built with -DWRONG the table differs in one entry. */
#include <errno.h>
#include <process.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "keytable.h"

__attribute__((section(".text.unlikely.keytab"), used)) const unsigned live[241] = {
#include "keytable_values.h"
};
static volatile const unsigned *t = live;
static int bad;

static void check(int ok, const char *what) { printf("%s %s\n", ok ? "ok  " : "FAIL", what); bad += !ok; }
static int run(const char *what) {
    int r = spawnl(P_WAIT, "/proc/boot/wheelmem", "wheelmem", what, NULL);
    if (r == -1) { printf("not started: %s\n", strerror(errno)); exit(3); }
    return r;
}
#ifndef WRONG
static int same(void) { int i; for (i = 0; i < 241; i++) if (t[i] != factory[i]) return 0; return 1; }
#endif

int main(void) {
    check((unsigned)live == TABLE_AT, "table at the real address");
#ifdef WRONG
    check(run("on") != 0 && t[0x0c] == 34 && t[0x25] == 34, "a program with another table is left alone");
#else
    int i, n = 0;
    check(same(), "factory table");
    check(run("check") == 0 && same(), "check changes nothing");
    check(run("on") == 0, "on");
    check(t[0x0c] == 268 && t[0x25] == 293 && t[0x74] == 372, "assist, heating, travel assist pass");
    for (i = 0; i < 241; i++) n += factory[i] != 34 && t[i] != factory[i];
    check(n == 0 && t[0] == factory[0], "every factory button unchanged");
    check(run("on") == 0 && t[0x0c] == 268, "on twice");
    check(run("off") == 0 && same(), "off = factory table again");
    check(run("nonsense") != 0 && same(), "unknown word refused");
#endif
    printf("WHEELMEM %s\n", bad ? "FAILED" : "PASS");
    return bad != 0;
}
