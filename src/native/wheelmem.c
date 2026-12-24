/* wheelmem on|off|check      runs on the radio board
 * Steering wheel codes the radio program drops as "no key" (34) are passed on as 256 + code. RAM only: every restart of
 * the unit brings the factory table back. A process is touched only if all 964 bytes at the table's address are exactly
 * the factory table or exactly ours, so any other firmware or program is left alone.
 * The program runs in place from a boot image in RAM. QNX keeps such code pages read-only even through /proc/PID/as, so
 * the table is changed in that RAM itself: only where QNX's own memory map says "ram", only if the bytes there are the
 * table, and the process must show the first changed word before the others follow.
 */
#include <devctl.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/procfs.h>
#include <sys/syspage.h>
#include <unistd.h>
#include "keytable.h"

#define N 241
#define SIZE (N * sizeof(unsigned))
static unsigned ours[N], now[N];

static int get(int fd) {
    return lseek(fd, TABLE_AT, SEEK_SET) == (off_t)TABLE_AT && read(fd, now, SIZE) == (int)SIZE;
}

/* every byte of at .. at + len belongs to memory QNX calls "ram" */
static int is_ram(off64_t at, size_t len) {
    const struct asinfo_entry *a = SYSPAGE_ENTRY(asinfo);
    const char *names = SYSPAGE_ENTRY(strings)->data;
    unsigned i, n = _syspage_ptr->asinfo.entry_size / sizeof *a;
    for (i = 0; i < n; i++)
        if (!strcmp(names + a[i].name, "ram") && (off64_t)a[i].start <= at && at + len - 1 <= (off64_t)a[i].end) return 1;
    return 0;
}

/* the table in the RAM the process of fd runs from, writable; 0 = not found */
static volatile unsigned *map(int fd) {
    union { procfs_debuginfo i; char room[sizeof(procfs_debuginfo) + 1024]; } d;
    char path[1040];
    unsigned base, off;
    off64_t phys;
    size_t len = 0;
    char *page;
    int f;

    memset(&d, 0, sizeof d);
    if (devctl(fd, DCMD_PROC_MAPDEBUG_BASE, &d, sizeof d, 0) != EOK) return 0;
    base = d.i.vaddr;
    d.room[sizeof d.room - 1] = 0;
    if (base > TABLE_AT) return 0;
    snprintf(path, sizeof path, "%s%s", d.i.path[0] == '/' ? "" : "/", d.i.path);
    if ((f = open(path, O_RDONLY)) < 0) return 0;
    off = TABLE_AT - base;
    page = mmap(0, SIZE + 4096, PROT_READ, MAP_SHARED, f, off & ~4095u);
    close(f);
    if (page == MAP_FAILED || memcmp(page + (off & 4095), now, SIZE)) return 0;
    if (mem_offset64(page + (off & 4095), NOFD, SIZE, &phys, &len) != 0 || len < SIZE || !is_ram(phys, SIZE)) return 0;
    page = mmap64(0, SIZE + 4096, PROT_READ | PROT_WRITE, MAP_SHARED | MAP_PHYS, NOFD, phys & ~(off64_t)4095);
    if (page == MAP_FAILED) return 0;
    page += phys & 4095;
    return memcmp(page, now, SIZE) ? 0 : (volatile unsigned *)page;
}

static int put(int fd, volatile unsigned *m, const unsigned *t) {
    int i, first = 1;
    for (i = 0; i < N; i++) {
        if (m[i] == t[i]) continue;
        m[i] = t[i];                    /* one word at a time: the program sees the old or the new code, never half of one */
        if (first && (!get(fd) || now[i] != t[i])) return 0;
        first = 0;
    }
    return get(fd) && !memcmp(now, t, SIZE);
}

int main(int argc, char **argv) {
    char path[64];
    DIR *d;
    struct dirent *e;
    volatile unsigned *m;
    int i, found = 0, fd = -1;

    if (argc != 2 || (strcmp(argv[1], "on") && strcmp(argv[1], "off") && strcmp(argv[1], "check"))) return 2;
    for (i = 0; i < N; i++) ours[i] = i && i < 0xf0 && factory[i] == 34 ? 256u + i : factory[i];   /* 0 = nothing pressed */

    if (!(d = opendir("/proc"))) { puts("wheel: /proc not readable"); return 1; }
    while (!found && (e = readdir(d))) {
        long pid = strtol(e->d_name, 0, 10);
        if (pid <= 1 || pid == getpid()) continue;
        snprintf(path, sizeof path, "/proc/%ld/as", pid);
        if ((fd = open(path, O_RDONLY)) < 0) continue;
        if (get(fd)) found = !memcmp(now, factory, SIZE) ? 1 : !memcmp(now, ours, SIZE) ? 2 : 0;
        if (!found) close(fd);
    }
    closedir(d);
    if (!found) { puts("wheel: button table not found, nothing changed"); return 1; }
    if (!strcmp(argv[1], "check") || found == (strcmp(argv[1], "on") ? 1 : 2)) {
        puts(found == 2 ? "wheel: all buttons pass" : "wheel: factory table");
        return 0;
    }
    if (!(m = map(fd))) { puts("wheel: table not writable here, nothing changed"); return 1; }
    if (put(fd, m, found == 1 ? ours : factory)) { puts(found == 1 ? "wheel: all buttons pass" : "wheel: factory table"); return 0; }
    for (i = 0; i < N; i++) m[i] = (found == 1 ? factory : ours)[i];
    i = get(fd) && !memcmp(now, found == 1 ? factory : ours, SIZE);
    puts(i ? "wheel: change not seen by the radio program, undone" : "wheel: change failed, restart the unit");
    return 1;
}
