/* Test stand-in for the unit's gawk 3.1.5 (this Mac's awk stops at zero bytes). Two jobs, the two superb.sh needs:
 *   gawk -f sha256.awk FILE     -> "<sha256>  <size>  <file>"
 *   gawk PROGRAM FILE1 FILE2    -> exit 0 when equal byte for byte, else 1 */
#include <CommonCrypto/CommonDigest.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static unsigned char *load(const char *p, size_t *n) {
    FILE *f = fopen(p, "rb"); unsigned char *b; if (!f) return NULL;
    fseek(f, 0, SEEK_END); *n = ftell(f); rewind(f); b = malloc(*n + 1); if (fread(b, 1, *n, f) != *n) return NULL; fclose(f); return b;
}
int main(int c, char **v) {
    size_t n, m; unsigned char *a, *b, h[32]; int i;
    if (c == 4 && !strcmp(v[1], "-f")) {
        if (!(a = load(v[3], &n))) return 2;
        CC_SHA256(a, (CC_LONG)n, h); for (i = 0; i < 32; i++) printf("%02x", h[i]); printf("  %zu  %s\n", n, v[3]); return 0;
    }
    if (c != 4 || !(a = load(v[2], &n)) || !(b = load(v[3], &m))) return 1;
    return n != m || memcmp(a, b, n);
}
