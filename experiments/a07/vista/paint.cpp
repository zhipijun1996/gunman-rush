// Rebuild in this directory with g++ -O2 paint.cpp -l:libcairo.so.2 -o /tmp/plains07 && /tmp/plains07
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
// P06's flowering brush, redrawn with the wind travelling east.
// Anchor is (-50,300). Leave a quiet hollow behind the combat deck.
struct Ridge {Color tip, sun, shade, mist; double scale;};
Ridge banks[]={
 {0xffdb9d,0xf09890,0xb68c9c,0xffdbbc,.48},
 {0xffc182,0xde7b86,0x527b8f,0xb8c4b2,.7},
 {0xffae79,0xb87a83,0x347f87,0x8eb5b1,1.06}
};
double bell(double d,double w) {return exp(-pow(d/w,2));}
double crest(int layer,double u) {
  double x=u-50;
  switch(layer){
  case 0:return 162+20*cos(.008*x-2)+4*sin(x*.021)-8*bell(x-805,190);
  case 1:return 153+53*cos(.0068*x-.63)+7*sin(.018*x+1)+7*sin(.026*x)-17*bell(x-510,95);
  default:return 276-31*bell(x-955,242)-141*bell(x-1520,280)-123*bell(x-480,260)+8*sin(.021*x+3)+13*sin(.011*x);
  }
}
int main() {
 int layer=0;
 for (auto row:banks) {
   int height=layer==2?520:370;
   auto surface=cairo_image_surface_create(0,2400,height); ctx=cairo_create(surface);
   auto hill=[&](double x){return crest(layer,x);};
   double k=row.scale;
   auto color=[&](double x,double depth) {
    double d=depth/k+5*sin(.045*x-depth*.057)+7*sin(.012*x-depth*.021);
    auto c=row.tip.blend(row.sun,d/25).blend(row.shade,(d-6)/70);
    return c.blend(row.mist,(depth-(layer==2?45:55)+18*sin(x*.012+layer))/127);
   };
   auto haze=[&](double x,double y) {
    if(layer!=2)return .12;
    return .81*bell(x-1090,335)*clamp((y-133)/85,0.,1.);
   };
   Color fog(0x9abbae);
   for(int x=0;x<2400;x++){
     double top=hill(x);
     for(int y=int(top);y<height;y+=2){
       auto c=color(x,y-top);
       if(layer==2)c=c.blend(fog,haze(x,y));
       cairo_set_source_rgba(ctx,c.r/255,c.g/255,c.b/255,1);
       cairo_move_to(ctx,x,y);cairo_line_to(ctx,x+1,y);cairo_line_to(ctx,x+1,y+2);cairo_line_to(ctx,x,y+2);cairo_fill(ctx);
     }
   }
   for(int pass=0;pass<3;pass++)for(int i=0;i<(pass?41000:13500);i++){
       double x=r(-100,2450),d=pow(r(),2)*225,y=hill(x)+d;
       double f=mass(x+47*layer-d*1.3);
       double dx=min(d+30.,r(6,pass==0?122:pass==1?62:27)*k);
       double dy=clamp((hill(x+dx)-hill(x))*.6-r(.11,.54)*dx+.095*d,-dx*.93,dx*.24);
       auto c=color(x,d);
       if(r()<.44)c=c.blend(layer==0?0x784881:0x10475c,r(.2,.86));
       else c=c.blend(r()<.58?0xfe8d89:0xffde9d,r(.25,1.)*f);
       brush(x,y+11,dx,dy,-dx*r(.02,.14),r(.012,.103)*dx,c,r(.04,.29)*clamp(1.-d/194,.03,1.)*(1-haze(x,y)));
   }
   for(int i=0;i<1250;i++){
     double u=r(-50,2420), s=k*r(.55,1.55),density=mass(u+layer*81);
     auto blush=Color(0xec697b).blend(0xffaf8e,r());
     for(int j=0;j<16;j++){
       double x=u+r(-24,24),d=pow(r(),1.68)*72*s+4,top=hill(x);
       double h=-s*r(4,26)*(.52+.73*density),dx=-h*r(.72,2.38),y=top+d;
       auto c=blush.blend(0xffefd2,r(0,.8));
       double gain=(1-d/(105*s))*(.32+.85*density)*(1-haze(x,y));
       brush(x,y,dx,h,h*.19,r(.33,1.65)*s,c,r(.15,.75)*gain);
       if(r()<.33) {
         double tip=r(.13,.58);
         brush(x+dx*(1-tip),y+h*(1-tip*.47),dx*tip,h*.47*tip,-.54,r(.7,2.28)*s,c.blend(0xffedab,r()),r(.45,1.)*gain);
       }
     }
   }
   for(int i=0;i<535;i++){
     double x=r(-45,2440);
     double f=mass(x+layer*81);
     double t=k*r(.72,1.35);
     double y0=hill(x)+r(0,22);
     double weight=pow(f,1.7)*pow(1-haze(x,y0),2);
     for(int j=0;j<12;j++){
       double w=r(1.4,4.5)*t;
       double u=x+r(-18,22), y=y0+r(-5,33)*t;
       double dx=r(15,72)*t,dy=-dx*r(.11,.50);
       brush(u,y,dx,dy,-dx*.10,w*2.7,0xff606d,.24*weight);
       brush(u,y,dx,dy,-dx*.10,w,Color(0xff697e).blend(0xffdab1,r()),.82*weight);
       double reach=r(.36,.76);
       brush(u+dx*reach,y+dy*reach-dx*.10,dx*.23,dy*.13,-.78,w*.71,0xfff6b3,.94*weight);
     }
   }
   char path[40];snprintf(path,sizeof(path),"east%d.png",layer);
   if(cairo_surface_write_to_png(surface,path)) return 2;
   cairo_destroy(ctx);cairo_surface_destroy(surface);
   for(int x:{140,410,555,760,825,915,1020,1150,1270,1360,1460,1650,1840,2010,2220})printf("%i:%.1f ",x,300+hill(x+50));puts("");
   ++layer;
 }
}
