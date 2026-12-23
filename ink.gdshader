shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec4 colors[8];
uniform vec4 shape[8]; // brush, width, offset, grain
uniform vec4 timing[8]; // start, end, blend, seed
uniform float frame;
uniform sampler2D curves: filter_nearest, repeat_disable;
uniform vec4 cuts[8];
vec3 nearest_curve(vec2 p,int row,int count){
 vec3 prev=texelFetch(curves,ivec2(0,row),0).xyz;
 float best=1e8;
 float along=0.;
 float side=1.;
 float inside=-1.;
 for(int j=1;j<=count;j++){
  vec3 pt=texelFetch(curves,ivec2(j,row),0).xyz;
  vec2 v=pt.xy-prev.xy;
  vec2 rel=p-prev.xy;
  float u=clamp(dot(rel,v)/max(.00001,dot(v,v)),0.,1.);
  vec2 delta=rel-u*v;
  float d=dot(delta,delta);
  if(d<best){
   best=d;
   along=mix(prev.z,pt.z,u);
   side=(v.x*rel.y-v.y*rel.x<0.)?-1.:1.;
  }
  if((prev.y>p.y)!=(pt.y>p.y)){
   if(rel.x<v.x*rel.y/v.y)inside=-inside;
  }
  prev=pt;
 }
 return vec3(along,sqrt(best)*side,sqrt(best)*inside);
}
uniform bool contour;
uniform bool strip;
uniform int guide=-1;
uniform sampler2D ribbon_map: filter_linear, repeat_disable;
uniform float angle;
uniform float bend;
uniform float twist;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 a=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(a),hash(a+vec2(1,0)),u.x),mix(hash(a+vec2(0,1)),hash(a+1.),u.x),u.y);
}
void fragment(){
 vec2 p=(UV-.5)*vec2(2.,1.);
 float c=cos(angle),s=sin(angle);
 p=mat2(vec2(c,-s),vec2(s,c))*p;
 float radius=.77/sin(bend);
 vec2 q=vec2(p.x,p.y+radius*cos(bend)+.385*tan(.5*bend));
 float x=strip?UV.x:.5+atan(q.x,q.y)/(2.*bend);
 float y=strip?(UV.y-.5)*.62:length(q)-radius;
 y-=twist*sin(x*6.283)*.065;
 vec4 cross_section=texture(ribbon_map,vec2((UV.x*128.+.5)/129.,.5));
 vec2 projected=cross_section.xy+cross_section.zw*(2.*UV.y-1.);
 vec3 rgb=vec3(0.);
 float alpha=0.;
 for(int i=0;i<8;i++){
  vec4 col=colors[i],a=shape[i],b=timing[i];
  if(col.a<.001||frame<=b.x||frame>=b.y)continue;
  float t=(frame-b.x)/(b.y-b.x);
  vec4 cut=cuts[i];
  vec2 coord=vec2(x,y);
  vec2 pixel=UV*vec2(850.,425.);
  if(strip && guide<0)coord.y=(UV.y-.5)*2.*length(cross_section.zw)/425.-twist*sin(x*6.283)*.065;
  if(strip && guide>=0){
   pixel=projected;
   coord=vec2(UV.x,(UV.y-.5)*2.*length(cross_section.zw)/425.);
  }
  if(cut.x>0.&&!(strip&&guide==i))coord=nearest_curve(pixel,2*i,int(cut.x)).xy/vec2(1.,425.);
  float mask_alpha=1.;
  if(cut.y>0.){
   float distance_px=nearest_curve(pixel,2*i+1,int(cut.y)).z;
   mask_alpha=smoothstep(-cut.z,cut.z,distance_px);
   if(cut.w>.5)mask_alpha=1.-mask_alpha;
  }
  if(contour){
   if(cut.y>0.){
    float coverage=mask_alpha*col.a;
    rgb=mix(rgb,col.rgb,coverage);
    alpha=max(alpha,coverage);
   }
   continue;
  }
  float u=clamp((coord.x-.018)/.964,0.,1.);
  float taper=pow(max(0.,sin(u*3.141593)),.76)*(.66+.67*u);
  float gate=smoothstep(.0,.13,t)*(1.-smoothstep(.5,1.,t));
  float front=1.15*sqrt(clamp(t*2.9,0.,1.));
  float tail=smoothstep(.48,1.1,t);
  gate*=smoothstep(tail-.1,tail+.06,u)*(1.-smoothstep(front-.13,front,u));
  float h=(coord.y-a.z*taper)/max(.0001,a.y);
  vec2 v=vec2(u*6.-t*4.,h*4.+b.w);
  float n=noise(v)+.47*noise(v*2.67)+.23*noise(v*5.23);
  float d=abs(h+(n-.9)*a.w*.31*taper);
  float z=d/max(.001,taper);
  float m=0.;
  if(a.x<.5){
   m=1.-smoothstep(.52,1.,z);
  }else if(a.x<1.5){
   float streak=noise(vec2(v.x*.47,h*24.+b.w));
   m=(1.-smoothstep(.14,1.1,z))*smoothstep(.2,.49,n*.44+streak*.6-z*a.w*.63);
  }else if(a.x<2.5){
   m=exp(-z*z*2.9)*(.68+.24*n);
  }else if(a.x<3.5){
   vec2 g=vec2(u*16.-t*4.,h*5.);
   vec2 id=floor(g);
   vec2 j=fract(g)-.5;
   float k=hash(id+b.w);
   j.y+=.37*(k-.5)+j.x*(k-.5)*1.4*a.w;
   m=(1.-smoothstep(.5,1.,abs(j.x)*2.6+abs(j.y)*14.))*step(.54,k)*(1.-smoothstep(.52,1.18,z));
  }else{
   vec2 gl=vec2((u-.74)*12.,h);
   m=exp(-length(gl)*2.)+.85*exp(-abs(gl.x)*30.-abs(gl.y)*1.8)+.9*exp(-abs(gl.y)*45.-abs(gl.x)*1.1);
  }
  float opacity=mask_alpha*clamp(m*col.a*gate,0.,1.)*smoothstep(0.,.022,taper);
  vec3 src=col.rgb*opacity;
  if(b.z<.5)rgb=src+rgb*(1.-opacity);
  else if(b.z<1.5)rgb=min(vec3(1.),src+rgb);
  else rgb=src+rgb-src*rgb;
  alpha=1.-(1.-alpha)*(1.-opacity);
  alpha=max(alpha,max(rgb.r,max(rgb.g,rgb.b)));
 }
 COLOR=vec4(rgb/max(.00001,alpha),alpha);
}
