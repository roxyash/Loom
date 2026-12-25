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
typedef struct {const uint8_t*p;size_t n;} Bytes;
bool loom_image_push(uint32_t id,uint32_t w,uint32_t h,Bytes b){static bool(*g)(uint32_t,uint32_t,uint32_t,Bytes);if(!g)g=dlsym(RTLD_NEXT,"loom_image_push");unsigned long s=1469598103934665603ul;for(size_t i=0;i<b.n;i+=97)s=(s^b.p[i])*1099511628211ul;fprintf(stderr,"CAME %d %u %u %016lx\n",step,id,w,s);return g(id,w,h,b);}
