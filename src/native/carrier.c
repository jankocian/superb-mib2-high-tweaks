/* Superb add-on: steering-wheel menu "carrier" injector for K3343 (MIB2 High, QNX 6.5, ARMv7).
 *
 * Turns a wheel menu/back press into ONE CAN frame on a chosen carrier ID, by writing the IOC's
 * 20-byte CAN-send record to /dev/ipc/ipc8 -- byte-for-byte the record /bin/car builds in its send
 * leaf at 0x128a2c (verified in the firmware: type@0, CAN id LE@2, ext-flag@6, channel@8, dlc@10,
 * data@12; then write(dev, rec, 20)). A gateway routing rule (see tools/gw_rule.py) relabels the
 * carrier ID to 0x5BF on the comfort CAN, so the analogue cluster reads a real steering-wheel press.
 *
 * NOT WIRED INTO THE CARD YET. It writes to the vehicle bus, and three things can only be confirmed
 * at the car first (docs/WHEEL-MENU.md): (1) that a second process may open /dev/ipc/ipc8 while the
 * factory `car` holds it, (2) that CHBIODevice::write bottoms out in a plain write() [else the helper
 * must go through car], (3) which channel reaches the comfort CAN. Until then this stays a standalone,
 * host-proven, target-compiled artifact; it is started by nothing. One frame per event, rate-limited;
 * kill the process to stop all injection. No flash, no persistent state.
 *
 * Trigger: a line on the FIFO (default /ramdisk/superb-carrier), written by Wheel.java in carrier mode:
 *   "menu 1" press menu (0x08), "menu 0" release, "back 1" press back/prev (0x1C), "back 0" release.
 * Config: carrier id and channel as argv (set only from the car checks).
 *
 *   host self-test:  cc -DSELFTEST -o /tmp/carrier src/native/carrier.c && /tmp/carrier --selftest
 *   target build:    qnx armv7 compiler, this file, -o carrier   (see tools/build_native.sh)
 */
#include <string.h>

#define REC_LEN 20
#define CODE_MENU 0x08   /* old wheel: menu / back (hold = main menu) -- the cluster obeys this */
#define CODE_BACK 0x1C   /* old wheel: previous menu / phone */
#define VARIANT   0x13   /* byte3; the cluster accepts any variant, 0x13 = the old Skoda one */

/* Build the 20-byte IOC CAN-send record. Mirrors /bin/car 0x128a2c exactly. */
static void build_record(unsigned char *rec, unsigned int canid, int ext,
                         int channel, const unsigned char *data, int dlc) {
    int i;
    memset(rec, 0, REC_LEN);
    rec[0] = 0x02;                        /* type, u16 LE 0x0002 */
    rec[2] = (unsigned char)(canid);      /* CAN id, little-endian at off 2..5 */
    rec[3] = (unsigned char)(canid >> 8);
    rec[4] = (unsigned char)(canid >> 16);
    rec[5] = (unsigned char)(canid >> 24);
    rec[6] = (unsigned char)(ext ? 1 : 0);/* ext flag, u16 LE at off 6..7 */
    rec[8] = (unsigned char)channel;      /* channel at off 8 */
    rec[10] = (unsigned char)(dlc & 0xff);/* dlc at off 10 */
    for (i = 0; i < dlc && i < 8; i++) rec[12 + i] = data[i];  /* data at off 12.. */
}

/* The 4 payload bytes for one event. press: code,00,event=01,variant; release: 00,00,00,variant. */
static int event_bytes(unsigned char *d, int code, int pressed) {
    d[0] = (unsigned char)(pressed ? code : 0x00);
    d[1] = 0x00;
    d[2] = (unsigned char)(pressed ? 0x01 : 0x00);
    d[3] = VARIANT;
    return 4;
}

#ifdef SELFTEST
#include <stdio.h>
static int eq(const char *what, const unsigned char *got, const unsigned char *want) {
    int i;
    if (memcmp(got, want, REC_LEN) == 0) { printf("PASS %s\n", what); return 0; }
    printf("FAIL %s\n got ", what);
    for (i = 0; i < REC_LEN; i++) printf("%02x ", got[i]);
    printf("\nwant ");
    for (i = 0; i < REC_LEN; i++) printf("%02x ", want[i]);
    printf("\n");
    return 1;
}
int main(int argc, char **argv) {
    unsigned char rec[REC_LEN], d[8];
    int bad = 0;
    (void)argc; (void)argv;
    /* menu press on carrier 0x485, channel 0 -> 02 00 | 85 04 00 00 | 00 00 | 00 | 00 | 04 | 00 | 08 00 01 13 | 0000 */
    event_bytes(d, CODE_MENU, 1); build_record(rec, 0x485, 0, 0, d, 4);
    { unsigned char w[REC_LEN] = {0x02,0,0x85,0x04,0,0,0,0,0,0,0x04,0,0x08,0x00,0x01,0x13,0,0,0,0};
      bad += eq("menu press, 0x485 ch0", rec, w); }
    /* menu release */
    event_bytes(d, CODE_MENU, 0); build_record(rec, 0x485, 0, 0, d, 4);
    { unsigned char w[REC_LEN] = {0x02,0,0x85,0x04,0,0,0,0,0,0,0x04,0,0x00,0x00,0x00,0x13,0,0,0,0};
      bad += eq("menu release, 0x485 ch0", rec, w); }
    /* back press on 0x484, channel 1 */
    event_bytes(d, CODE_BACK, 1); build_record(rec, 0x484, 0, 1, d, 4);
    { unsigned char w[REC_LEN] = {0x02,0,0x84,0x04,0,0,0,0,0x01,0,0x04,0,0x1C,0x00,0x01,0x13,0,0,0,0};
      bad += eq("back press, 0x484 ch1", rec, w); }
    /* an extended (29-bit) id sets the ext flag and keeps the id low bytes */
    event_bytes(d, CODE_MENU, 1); build_record(rec, 0x17332110, 1, 0, d, 4);
    { unsigned char w[REC_LEN] = {0x02,0,0x10,0x21,0x33,0x17,0x01,0,0,0,0x04,0,0x08,0x00,0x01,0x13,0,0,0,0};
      bad += eq("extended id sets flag", rec, w); }
    printf(bad ? "SELFTEST FAILED\n" : "carrier selftest: all passed\n");
    return bad ? 1 : 0;
}
#else
/* ---- on-unit injector (compiled for the target only; started by nothing yet) ---- */
#include <stdio.h>
#include <stdlib.h>
#include <fcntl.h>
#include <unistd.h>
#include <time.h>

static long now_ms(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return ts.tv_sec * 1000L + ts.tv_nsec / 1000000L;
}

int main(int argc, char **argv) {
    const char *dev = "/dev/ipc/ipc8";
    const char *fifo = "/ramdisk/superb-carrier";
    unsigned int canid;
    int channel;
    long last = 0;
    int fd, tf;
    char line[64];

    if (argc < 3) { fprintf(stderr, "usage: carrier CANID CHANNEL [DEV] [FIFO]\n"); return 2; }
    canid = (unsigned int)strtoul(argv[1], 0, 0);
    channel = atoi(argv[2]);
    if (argc > 3) dev = argv[3];
    if (argc > 4) fifo = argv[4];
    if (channel < 0 || channel > 2) { fprintf(stderr, "carrier: channel must be 0..2\n"); return 2; }

    fd = open(dev, O_RDWR);                 /* car.c opens the same node O_RDWR; see WHEEL-MENU.md */
    if (fd < 0) { perror("carrier: open device"); return 1; }
    tf = open(fifo, O_RDONLY);              /* blocks until Wheel.java opens the write end */
    if (tf < 0) { perror("carrier: open fifo"); close(fd); return 1; }

    for (;;) {
        int n = read(tf, line, sizeof line - 1);
        if (n <= 0) {                       /* writer closed: reopen and wait again */
            close(tf);
            tf = open(fifo, O_RDONLY);
            if (tf < 0) break;
            continue;
        }
        line[n] = 0;
        {
            char *p = line, *e;
            while ((e = p)) {               /* one or more "word digit" lines in the buffer */
                char *nl = strchr(p, '\n');
                int code = 0, pressed, len;
                unsigned char d[8], rec[REC_LEN];
                if (nl) *nl = 0;
                if (!strncmp(p, "menu ", 5)) { code = CODE_MENU; pressed = p[5] != '0'; }
                else if (!strncmp(p, "back ", 5)) { code = CODE_BACK; pressed = p[5] != '0'; }
                else { if (!nl) break; p = nl + 1; continue; }
                if (now_ms() - last >= 20) { /* ponytail: 20 ms min gap, drops bus floods */
                    len = event_bytes(d, code, pressed);
                    build_record(rec, canid, 0, channel, d, len);
                    if (write(fd, rec, REC_LEN) != REC_LEN) perror("carrier: write");
                    last = now_ms();
                }
                if (!nl) break;
                p = nl + 1;
                (void)e;
            }
        }
    }
    close(fd);
    return 0;
}
#endif
