// Verilator bench. usage: nyny_sim rom.bin outprefix frames snap_every [frame:hexmask ...]
// event mask: bits 0-7 in0, 8-15 in1 (levels from that frame on)
#include "Vnyny.h"
#include "Vnyny___024root.h"
#include "verilated.h"
#include <cstdio>
#include <cstdlib>
#include <map>
#include <vector>
#include <string>
double sc_time_stamp(){return 0;}
int main(int argc,char**argv){
  Verilated::randReset(0);
  auto*t=new Vnyny; auto*r=t->rootp;
  std::string pre=argv[2]; int frames=atoi(argv[3]), every=atoi(argv[4]);
  std::map<int,unsigned> ev; for(int i=5;i<argc;i++){int f;unsigned m;if(sscanf(argv[i],"%d:%x",&f,&m)==2)ev[f]=m;}
  auto tick=[&]{t->clk=0;t->eval();t->clk=1;t->eval();};
  t->sw1=0x83;t->sw2=0xC3;t->sw3=0;
  if(const char*e=getenv("SW3"))t->sw3=strtol(e,0,16);
  t->music_low=getenv("MUSIC_LOW")!=nullptr;
  t->rst=1; FILE*f=fopen(argv[1],"rb"); if(!f)return 1; int c,ad=0;
  while((c=fgetc(f))!=EOF){t->dl_addr=ad++;t->dl_data=c;t->dl_wr=1;tick();} t->dl_wr=0; fclose(f);
  for(int i=0;i<100;i++)tick();
  t->rst=0;
  std::vector<unsigned char> img; int w=0,lw=0,h=0,fr=0,vbd=1,hbd=1; long cyc=0,last=0; int hsd=0; long lh=0;
  std::vector<short> pcm; double ph=0; unsigned ld=~0u; int vsl=-1,vsn=0,line=0;
  while(fr<frames){
    tick(); cyc++;
    ph+=48000.0/22400000; if(ph>=1){ph-=1;pcm.push_back((short)t->audio);}
    if(t->ce_pix){
      if(!t->vblank&&!t->hblank){img.push_back(t->rgb&4?255:0);img.push_back(t->rgb&2?255:0);img.push_back(t->rgb&1?255:0);w++;}
      if(t->hblank&&!hbd){line++; if(t->vblank&&t->vsync){if(!vsn)vsl=line;vsn++;} else if(t->vsync)fprintf(stderr,"VSYNC in active video\n");h+=!t->vblank;lw=w;w=0;}
      if(t->vblank&&!vbd){
        if(lw<=0||img.size()%(lw*3)) fprintf(stderr,"frame %d odd size %zu/%d\n",fr,img.size(),lw);
        if(fr%every==0||fr==frames-1){char n[300];snprintf(n,300,"%s_%05d.ppm",pre.c_str(),fr);FILE*o=fopen(n,"wb");int hh=lw?img.size()/3/lw:0;fprintf(o,"P6 %d %d 255\n",lw,hh);fwrite(img.data(),1,img.size(),o);fclose(o);
          printf("f%d %dx%d cyc/frame=%ld (%.3f Hz) pc=%04x stars=%d delay=%d flip=%d/%d\n",fr,lw,hh,cyc-last,22.4e6/(cyc-last),(int)r->nyny__DOT__a,(int)(r->nyny__DOT__p2b>>4&1),(int)((r->nyny__DOT__p2b&15)<<8|r->nyny__DOT__p2a),(int)r->nyny__DOT__flipscreen,(int)r->nyny__DOT__flipchars);printf("  vsync %d lines, starting %d lines into vblank\n",vsn,vsl);fflush(stdout);}
        img.clear();h=0;fr++;last=cyc;line=0;vsn=0; if(ev.count(fr)){t->in0=ev[fr]&255;t->in1=ev[fr]>>8;}
      }
      vbd=t->vblank;hbd=t->hblank;
    }
  }
  FILE*o=fopen((pre+".wav").c_str(),"wb"); unsigned n=pcm.size()*2,x; auto u32=[&](unsigned v){fwrite(&v,4,1,o);}; auto u16=[&](unsigned short v){fwrite(&v,2,1,o);};
  fwrite("RIFF",1,4,o);u32(36+n);fwrite("WAVEfmt ",1,8,o);u32(16);u16(1);u16(1);u32(48000);u32(96000);u16(2);u16(16);fwrite("data",1,4,o);u32(n);fwrite(pcm.data(),1,n,o);fclose(o);
  auto rr=r; printf("crtc r0-r9: %d %d %d %02x %d %d %d %d - %d start %d\n",rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r0,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r1,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r2,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r3,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r4,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r5,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r6,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r7,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r9,rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r12*256+rr->nyny__DOT__u_video__DOT__u_crtc__DOT__r13);
  delete t; return 0;
}
