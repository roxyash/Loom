#define _GNU_SOURCE
/* hugetext.so: an experiment, not a proposal. Copies the code of the big libraries into anonymous huge pages before main, to see what misses of the instruction address table cost.
   HUGETEXT = parts of names, separated by commas; "main" is the program itself */
#include <errno.h>
#include <link.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#define H (2ul << 20)
struct Part { unsigned long from, to; int prot; char name[80]; } parts[32]; static int count;
static int find(struct dl_phdr_info *i, size_t s, void *w) {
    const char *n = i->dlpi_name && *i->dlpi_name ? i->dlpi_name : "main"; char wanted[256]; snprintf(wanted, sizeof wanted, "%s", (char *)w); int hit = 0;
    for (char *p = strtok(wanted, ","); p; p = strtok(0, ",")) if (!strcmp(p, "main") ? !strcmp(n, "main") : !!strstr(n, p)) hit = 1;
    for (int k = 0; hit && k < i->dlpi_phnum && count < 32; k++) { const ElfW(Phdr) *h = i->dlpi_phdr + k; if (h->p_type != PT_LOAD || (h->p_flags & PF_W)) continue;
        unsigned long a = i->dlpi_addr + h->p_vaddr, f = (a + H - 1) & ~(H - 1), t = (a + h->p_memsz) & ~(H - 1);
        if (t > f) { struct Part *p = parts + count++; p->from = f; p->to = t; p->prot = PROT_READ | (h->p_flags & PF_X ? PROT_EXEC : 0); snprintf(p->name, 80, "%s", strrchr(n, '/') ? strrchr(n, '/') + 1 : n); } }
    return 0;
}
__attribute__((constructor)) static void start(void) {
    char *w = getenv("HUGETEXT"); if (!w || strstr(program_invocation_short_name, "env") || strstr(program_invocation_short_name, "taskset")) return;
    dl_iterate_phdr(find, w);
    for (int k = 0; k < count; k++) { size_t n = parts[k].to - parts[k].from; char *m = mmap(0, n + H, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0); if (m == MAP_FAILED) continue;
        char *q = (char *)(((unsigned long)m + H - 1) & ~(H - 1)); madvise(q, n, MADV_HUGEPAGE); memcpy(q, (void *)parts[k].from, n); mprotect(q, n, parts[k].prot);
        void *r = mremap(q, n, n, MREMAP_MAYMOVE | MREMAP_FIXED, (void *)parts[k].from); fprintf(stderr, "hugetext %s %zu MB %s\n", parts[k].name, n >> 20, r == MAP_FAILED ? "failed" : "moved"); }
}
