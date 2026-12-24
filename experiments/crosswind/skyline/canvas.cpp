// The drying sail. All coordinates, palette and brushwork are original.
// g++ -O2 canvas.cpp -l:libcairo.so.2 -o canvas && ./canvas
#include <algorithm>
#include <cmath>
#include <random>
using namespace std;
extern "C" {
void *cairo_image_surface_create(int,int,int), *cairo_create(void *);
void cairo_set_source_rgba(void *,double,double,double,double);
void cairo_move_to(void *,double,double), cairo_line_to(void *,double,double);
void cairo_scale(void *,double,double), cairo_arc(void *,double,double,double,double,double);
void cairo_clip(void *), cairo_fill(void *), cairo_destroy(void *), cairo_surface_destroy(void *);
void cairo_set_line_width(void *,double), cairo_stroke(void *);
int cairo_surface_write_to_png(void *,const char *);
}
void *ctx;
mt19937 engine(8873);
double r(double a=0,double b=1) {return a+(b-a)*engine()/4294967296.;}
constexpr double pi=M_PI;
struct P { double x,y; };
P cloth(double x,double y) {
 double u=x/340,v=y/256, sw=sin(pi*v), arc=sin(pi*u);
 double lift=(1.-v)*sin(19*u)+v*(1.9*sin(18*u)+1.5*sin(29*u));
 return {98+314*u-88*v+22*u*v-39*sw*(1.-.28*u)-17*u*(1-u)*(1-cos(pi*v)),
         54-44*u+v*(202+91*u)+arc*(18-46*v-11*sw+lift)};
}
struct C {
 double r,g,b;
 C(int rgb):r(rgb>>16),g(rgb>>8&255),b(rgb&255){}
 C(double red,double green,double blue):r(red),g(green),b(blue){}
 C mix(C c,double f) const {
  f=clamp(f,0.,1.);
  return {r+(c.r-r)*f,g+(c.g-g)*f,b+(c.b-b)*f};
 }
 void use(double a=1) const { cairo_set_source_rgba(ctx,r/255,g/255,b/255,a); }
};
void to(P p,bool start=false) {
 if(start) cairo_move_to(ctx,p.x,p.y);
 else cairo_line_to(ctx,p.x,p.y);
}
double bell(double x){return exp(-x*x);}
C shade(double x,double y){
 double u=x/340,v=y/256;
 double gleam=bell((x-230+v*57)/126)*bell((y-95)/126);
 double bulge=sin((u+.19*v)*pi)*sin(pi*v);
 double pleat=sin(11*u-1.3*v-.4)*.16+cos(17*u-1.9*v+.3)*.072;
 double seams=fmod(x+340.,68.);
 double crinkle=.18*sin(57*u+v*1.7)*bell(v/.42)+.1*cos(47*u-1.1*v)*bell((1.-v)/.42);
 C body=C(0xa37373).mix(0xf3b579,.29+bulge*.72+pleat+crinkle-.2*v);
 body=body.mix(0xfff3b4, .24+gleam*.75+pleat+.11*cos(21*u-3*v)-crinkle*.5);
 if(seams<2.2) body=body.mix(0xa45242,.28);
 if(seams>65.) body=body.mix(0xfff9ce,.39);
 double dist=hypot(x-154.,(y-253)*.98);
 double red=.0;
 if(dist>=89&&dist<119) red=.88;
 if((dist>124&&dist<128)||(dist>81&&dist<83)) red=.56;
 if(y<=12||y>=242||x>=330||x<9) red=max(red,.64);
 if(y>234&&y<237) red=.47;
 if(red>0.) body=body.mix(C(0x8e3444).mix(0xeb6d45,gleam+.29*bulge+pleat+crinkle),red);
 return body;
}
void brush(double x,double y,double dx,double dy,double bend,double w,C c,double a){
 c.use(a); to(cloth(x,y),true);
 to(cloth(x+.28*dx+bend*.7+w*.48,y+.28*dy));
 to(cloth(x+.68*dx+bend+w*.27,y+.68*dy));
 to(cloth(x+dx,y+dy));
 to(cloth(x+.6*dx+bend-w*.64,y+.6*dy));
 to(cloth(x+.3*dx+bend*.7-w*.38,y+.3*dy));
 cairo_fill(ctx);
}
void line(P p,P q,double w,C c,double a) {
 c.use(a); to(p,true); to(q); cairo_set_line_width(ctx,w); cairo_stroke(ctx);
}
void ring(P p,double rad,C c,double a) {
 c.use(a); cairo_arc(ctx,p.x,p.y,rad,0,2*pi); cairo_fill(ctx);
}
int main(){
 auto surface=cairo_image_surface_create(0,840,624);ctx=cairo_create(surface);
 cairo_scale(ctx,2.,2.);
 // Full cut of fabric, with the four corners under tension.
 for (int x=0;x<=340;x++) to(cloth(x,0),!x);
 for (int y=1;y<=256;y++) to(cloth(340,y));
 for (int x=339;x>=0;x--) to(cloth(x,256));
 for (int y=255;y>=0;y--) to(cloth(0,y));
 cairo_clip(ctx);
 // Ochre glaze, sunlight and the sailmaker's red semicircle.
 C(0xe0a476).use();to({0,0},true);to({420,0});to({420,312});to({0,312});cairo_fill(ctx);
 for(int y=0;y<=256;y++) for(int x=0;x<=340;x++){
  shade(x,y).use();
  to(cloth(x-1,y-1),true);to(cloth(x+1,y-1));to(cloth(x+1,y+1));to(cloth(x-1,y+1));cairo_fill(ctx);
 }
 // Long folds radiate out of each cringle.
 for(int x:{0,340}) for(int y:{0,256}){
  double sx=x?-1.:1., sy=y?-1.:1.;
  for(int i=0;i<9;i++){
   double dx=sx*r(16,136),dy=sy*r(30,148),bend=sx*r(-14,11);
   for(int j=0;j<14;j++){
    double d=r(.56,1.), offset=r(-5,5);
    brush(x,y,dx*d+offset,dy*d,bend*d+offset,r(1,8),offset<0?0xffeea6:0x812e46,r(.028,.19));
   }
  }
 }
 // Scumble, half-dry strokes and irregular threads.
 for(int i=0;i<42000;i++){
  double x=r(0,340),y=r(0,256),k=i<14000?1.:.27;
  double dy=r(4,54)*k;
  C c=shade(x,y).mix(r()>.46?0xfffada:0x643353,r(.23,.77));
  brush(x,y,r(-5,7)*k,dy,r(-1,1),r(.15,3.2)*k,c,r(.015,.103));
 }
 for(int y=0;y<256;y++){
  for(int x:{1,9,68,136,204,272,330,339}) {
   line(cloth(x,y),cloth(x,y+1),x==1||x==339?2.:1.,0x6c3b4b,.59);
   if(y%5<3) line(cloth(x+1.7,y),cloth(x+1.7,y+1),.96,0xffedac,.73);
  }
 }
 for(int x=0;x<340;x++){
  for(int y:{1,12,242,255}) {
   line(cloth(x,y),cloth(x+1,y),1.3,0x71334b,.59);
   if(x%5<3) line(cloth(x,y-2),cloth(x+1,y-2),1.,0xfff6b3,.82);
  }
 }
 // Remnants of patching along the sun seam.
 for(int radius:{89,119}) for(int i=0;i<240;i++){
  auto arc=[&](int n,double off){double angle=pi*n/240;return cloth(154+(radius+off)*cos(angle),253-(radius+off)*sin(angle)/.98);};
  line(arc(i,0),arc(i+1,0),1.4,0x913843,.61);
  if(i%4<2)line(arc(i,2),arc(i+1,2),1.,0xffd891,.76);
 }
 for(int x:{0,340}) for(int y:{0,256}){
  int sx=x?-1:1, sy=y?-1:1;
  to(cloth(x,y),true);to(cloth(x+sx*43,y));to(cloth(x+sx*17,y+sy*16));to(cloth(x,y+sy*42));
  C(0x933e43).use(.61);cairo_fill(ctx);
  P p=cloth(x+sx*8,y+sy*7);ring(p,5.3,0x6b4250,.94);ring(p,4.2,0xffc681,.97);ring(p,2.8,0x654357,.94);
 }
 int result=cairo_surface_write_to_png(surface,"canvas.png");
 cairo_destroy(ctx);cairo_surface_destroy(surface);return result;
}
