// Rebuild in this directory with g++ -O2 paint.cpp -l:libcairo.so.2 -o /tmp/tide && /tmp/tide
// Original brush marks in room units. No reference pixels are read.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <random>
using namespace std;
extern "C" {
void *cairo_image_surface_create(int,int,int), *cairo_create(void *);
void cairo_set_source_rgba(void *,double,double,double,double);
void cairo_move_to(void *,double,double),cairo_line_to(void *,double,double);
void cairo_fill(void *), cairo_destroy(void *), cairo_surface_destroy(void *);
int cairo_surface_write_to_png(void *,const char *);
}
struct Color {
 double r,g,b;
 Color(int rgb):r(rgb>>16),g(rgb>>8 & 255),b(rgb&255){}
 Color(double r,double g,double b):r(r),g(g),b(b){}
 Color blend(Color q,double f) const {
   f=clamp(f,0.,1.); return {r+(q.r-r)*f,g+(q.g-g)*f,b+(q.b-b)*f};
 }
};
struct Ridge {
 int top,base,amp,phase,wave;
 Color tip,sun,shade,mist;
 double scale;
 double y(double x) const {
  return base-amp*cos((x-phase)/wave)+18*sin(.0078*x+phase)+7*sin(.0162*x+phase);
 }
};
Ridge banks[]={
 {640,823,67,444,315,0xffc48d,0xe27887,0x977894,0xffceb1,.64},
 {815,976,74,1190,215,0xffbe91,0xd76b80,0x5e7887,0xf2bfa5,.8},
 {965,1125,77,596,218,0xff9b80,0xb07d84,0x398389,0xd2c5a4,1.},
 {1115,1280,78,1465,195,0xfba480,0x8d8181,0x228489,0xadc7b7,1.16},
 {1330,1507,83,742,182,0xef9683,0x698986,0x257e87,0x79a9a4,1.42}
};
mt19937 engine(1598);
double r(double a=0,double b=1) {return a+(b-a)*engine()/4294967296.;}
void *ctx;
void brush(double x,double y,double dx,double dy,double bend,double w,Color c,double a) {
 cairo_set_source_rgba(ctx,c.r/255,c.g/255,c.b/255,a);
 cairo_move_to(ctx,x,y);
 cairo_line_to(ctx,x+.29*dx,y+.29*dy+bend*.85-w*.72);
 cairo_line_to(ctx,x+.62*dx,y+.62*dy+bend-w*.5);
 cairo_line_to(ctx,x+dx,y+dy);
 cairo_line_to(ctx,x+.55*dx,y+.55*dy+bend+w*.66);
 cairo_line_to(ctx,x+.29*dx,y+.29*dy+bend*.85+w*.37);
 cairo_fill(ctx);
}
double mass(double x){return .58+.23*cos(.016*x)+.13*cos(.048*x)+.09*sin(.095*x);}
int main(){
 int layer=0;
 for (auto row:banks) {
   int height=min(1790-row.top,704);
   auto surface=cairo_image_surface_create(0,3000,height); ctx=cairo_create(surface);
   auto hill=[&](double x){return row.y(x)-row.top;};
   auto color=[&](double x,double depth) {
    double d=depth/row.scale+5*sin(.045*x+depth*.057)+7*sin(.012*x+depth*.021);
    auto c=row.tip.blend(row.sun,d/31).blend(row.shade,(d-10)/82);
    return c.blend(row.mist,(depth-(layer==4?38:69)+23*sin(x*.012+layer))/165);
   };
   double k=row.scale;
   // Dry brush underpainting. Cool troughs, warm air collecting between hills.
   for(int x=0;x<3000;x++){
     double top=hill(x);
     for(int y=int(top);y<height;y+=3){
       auto c=color(x,y-top);
       cairo_set_source_rgba(ctx,c.r/255,c.g/255,c.b/255,1);
       cairo_move_to(ctx,x,y);cairo_line_to(ctx,x+1,y);cairo_line_to(ctx,x+1,y+3);cairo_line_to(ctx,x,y+3);cairo_fill(ctx);
     }
   }
   for(int pass=0;pass<3;pass++){
     for(int i=0;i<(pass?49000:15000);i++) {
       double x=r(-20,3180),d=pow(r(),2)*240, y=hill(x)+d;
       double f=mass(x+47*layer+d*1.3);
       double dx=-min(d+30.,r(6,pass==0?122:pass==1?62:27)*k);
       double dy=clamp((hill(x+dx)-hill(x))*.6-r(.11,.54)*-dx+.095*d,dx*.93,-dx*.24);
       double bend=dx*r(.02,.14);
       auto c=color(x,d);
       if(r()<.44)c=c.blend(layer<2?0x61487c:0x10475c,r(.2,.86));
       else c=c.blend(r()<.58?0xfe8d89:0xffde9d,r(.25,1.)*f);
       brush(x,y+11,dx,dy,bend,r(.012,.103)*-dx,c,r(.04,.28)*clamp(1.-d/225,.05,1.));
     }
   }
   // Individual flowering stems catch the sun in small groups.
   for(int i=0;i<1460;i++){
     double u=r(-20,3060), s=k*r(.55,1.55),density=mass(u+layer*81);
     double exposure=(.55+.45*cos((u-row.phase)/row.wave))*density;
     if(u>810 && u<1110) exposure*=.3;
     auto blush=Color(0xec697b).blend(0xffaf8e,r());
     for(int j=0;j<16;j++){
       double x=u+r(-24,24),d=pow(r(),1.68)*79*s+4,top=hill(x);
       double h=-s*r(4,27)*(.52+.73*density),dx=h*r(.72,2.38),y=top+d;
       auto c=blush.blend(0xffefd2,r(0,.8));
       double gain=(1-d/(105*s))*(.3+.9*exposure);
       brush(x,y,dx,h,h*.19,r(.33,1.65)*s,c,r(.15,.75)*gain);
       if(r()<.33) {
         double tip=r(.13,.58);
         brush(x+dx*(1-tip),y+h*(1-tip*.47),dx*tip,h*.47*tip,-.54,r(.7,2.28)*s,c.blend(0xffedab,r()),r(.45,1.)*gain);
       }
     }
   }
   // Long, low ribbons of rose and gold, interrupted along the lift path.
   for(int i=0;i<650;i++){
     double x=r(0,3040);
     double f=mass(x+layer*81);
     double view=clamp(abs(x-968.)/390.,.14,1.);
     double t=k*r(.72,1.35);
     double crest=hill(x)+r(0,24);
     double weight=pow(f,1.7)*view;
     if(x>2130 && x<2400) weight*=.66;
     for(int j=0;j<12;j++){
       double w=r(1.4,4.5)*t;
       double u=x+r(-18,22), y=crest+r(-5,33)*t;
       double dx=-r(15,72)*t,dy=dx*r(.11,.50);
       brush(u,y,dx,dy,dx*.10,w*2.7,0xff606d,.24*weight);
       brush(u,y,dx,dy,dx*.10,w,Color(0xff697e).blend(0xffdab1,r()),.82*weight);
       double reach=r(.36,.76);
       brush(u+dx*reach,y+dy*reach+dx*.10,dx*.23,dy*.13,-.78,w*.71,0xfff6b3,.94*weight);
     }
   }
   char path[40];snprintf(path,sizeof(path),"bank%d.png",layer++);
   if(cairo_surface_write_to_png(surface,path)) return 2;
   cairo_destroy(ctx);cairo_surface_destroy(surface);
   for(int x:{460,2420,864,2770,1230,1870,754})printf("%i:%.1f ",x,row.y(x));puts("");
 }
}
