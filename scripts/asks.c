#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <stdint.h>
#include <stdbool.h>
#include <stddef.h>
static double (*tick)(void); static int step=-1000;
static double wrapped(void){double t=tick();step=(int)(t*120+.5)-30;return t;}
void loom_host_on_tick(double(*f)(void)){static void(*g)(double(*)(void));if(!g)g=dlsym(RTLD_NEXT,"loom_host_on_tick");tick=f;g(wrapped);}
uint32_t loom_image_create(void){static uint32_t(*g)(void);if(!g)g=dlsym(RTLD_NEXT,"loom_image_create");uint32_t i=g();fprintf(stderr,"ASK %d %u\n",step,i);return i;}
