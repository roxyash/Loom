#define _GNU_SOURCE
#include <dlfcn.h>
#include <execinfo.h>
#include <stdio.h>
#include <unistd.h>
static void t(const char*w,double s){void*b[14];int n=backtrace(b,14);fprintf(stderr,"WHY %s %.4f\n",w,s);fflush(stderr);backtrace_symbols_fd(b+2,n>9?7:n-2,2);}
void loom_host_redraw(void){static void(*f)(void);if(!f)f=dlsym(RTLD_NEXT,"loom_host_redraw");t("REDRAW",0);f();}
void loom_host_wake(double s){static void(*f)(double);if(!f)f=dlsym(RTLD_NEXT,"loom_host_wake");if(s<.03)t("WAKE",s);f(s);}
void loom_host_pace(double s){static void(*f)(double);if(!f)f=dlsym(RTLD_NEXT,"loom_host_pace");t("PACE",s);f(s);}
