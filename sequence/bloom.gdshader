shader_type canvas_item;
uniform sampler2D src: hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float frame;
void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 color=textureLod(src,uv,0.).rgb;
 vec3 glow=vec3(0.);
 for(int j=1;j<=5;j++){
 vec3 c=textureLod(src,uv,float(j)).rgb;
 glow+=max(vec3(0.),c-.32)*max(0.,c.r-.22)*.37;
 }
 vec3 light=color+glow*vec3(1.,.71,.64);
 if(frame>=269. && frame<342.){
  vec2 delta=uv-vec2(.721,.50);
  float weight=smoothstep(303.,312.,frame)*(1.-smoothstep(334.,340.,frame));
  float mask=smoothstep(.32,.55,uv.x);
  vec3 streak=vec3(0.);
  for(int i=0;i<8;i++){
   vec2 at=uv-delta*float(i)*(.014+.013*weight);
   streak+=textureLod(src,at,1.2).rgb*.125;
  }
  float c=.008+.027*weight;
  vec3 split=vec3(textureLod(src,uv+c*delta,0.).r,color.g,textureLod(src,uv-c*delta,0.).b);
  light=mix(light,split+glow,.39*mask);
  light+=max(streak-vec3(.11,.03,.07),vec3(0.))*(.12+.65*weight)*mask;
  light+=vec3(.081,.029,.012)*weight*mask;
  light*=vec3(.94,.92,.886);
  float peak=smoothstep(303.,313.,frame)*(1.-smoothstep(334.,336.,frame));
  float center=exp(-dot(delta*vec2(1.78,1.),delta*vec2(1.78,1.))*55.);
  vec3 soft=textureLod(src,uv,1.48).rgb;
  light+=.59*mask*(soft-color);
  light*=1.-.315*peak*center;
  // Lens streaks follow the brightest fractured faces.
  light*=1.-.17*peak*mask*(1.-center);
  light+=vec3(.27,.15,.054)*peak*max(streak.r-.36,0.);
  if(frame<=276.){
   float start=smoothstep(270.,272.,frame)*(1.-smoothstep(273.,275.,frame));
   light*=1.-(.129+.35*start)*center;
   light+=vec3(.024,.0,.15)*mask*start*soft.b;
  }
  if(frame>=336.){
   light=mix(light,color,.84*exp(-length(delta)*14.));
   light*=1.-.21*smoothstep(338.,340.,frame)*mask;
   light+=max(streak-.22,vec3(0.))*vec3(.33,.08,.24)*mask;
   light+=max(textureLod(src,uv,4.).rgb-.17,vec3(0.))*vec3(.16,.034,.16);
  }
 }
 if(frame>=345.){
  light=color+glow*vec3(.41,.53,.47);
  vec3 diffuse=textureLod(src,uv,4.5).rgb;
  light+=max(diffuse-.13,vec3(0.))*vec3(.36,.56,.48);
  light+=max(textureLod(src,uv,5.).rgb-.17,vec3(0.))*vec3(.13,.21,.14);
  // Wide scatter from the moving 3D ring. Preserve the dark center.
  vec3 scatter=vec3(0.);
  for(int j=0;j<10;j++){
   float theta=float(j)*2.4;
   vec2 offset=vec2(cos(theta)*.5625,sin(theta))*.038*sqrt(float(j)+.5);
   scatter+=max(textureLod(src,uv+offset,5.).rgb-.15,vec3(0.))*.1;
  }
  float distance_to_core=length((uv-vec2(.5,.48))*vec2(1.778,1.));
  light+=scatter*vec3(.57,.64,.49)*smoothstep(.094,.20,distance_to_core);
  light=mix(light,vec3(dot(light,vec3(.3,.59,.11))),.19);
  light=mix(color*1.13+vec3(.08,.022,.018)+glow*.26,light,smoothstep(350.,355.,frame));
  if(frame<=346.)light=color;
 }
 if(frame==342.){
  vec2 q=(uv-vec2(.71,.5))*vec2(1.778,1.);
  float r=length(q);
  float a=atan(q.y,q.x);
  float chip=.012*sin(37.*a+r*28.)+.009*cos(73.*a-r*21.)+.018*sin(a*9.);
  float crack=abs(sin(2.*a+1.49+.13*sin(a*5.)+chip*4.));
  float ink=1.-smoothstep(.109,.148,r+chip);
  ink+=exp(-abs(r-.79+chip)*25.)+exp(-crack*6.)*(.85+.14*cos(a*11.));
  light=vec3(1.,1.,.98)*(1.-.78*min(ink*1.32,1.)+.94*exp(-r*74.));
 }
 if(frame==341.){
  vec2 q=(uv-vec2(.69,.51))*vec2(1.77778,1.);
  float r=length(q);
  float a=atan(q.y,q.x);
  float warp=.023*sin(23.*a+13.*r)+.012*cos(61.*a+43.*r)+.011*cos(94.*a-8.*r);
  float rim=.322+.023*sin(7.*a)+warp;
  a+=warp*1.54+.062*sin(17.*a+13.*r);
  float lum=dot(color,vec3(.30,.54,.16));
  float mask=1.-smoothstep(rim-.04,rim+.017,r);
  float spokes=sin(7.*a+2.*sin(9.*a+2.*r)+.52*sin(77.*a))+.33*cos(43.*a);
  float ink=mask*(.085+.97*smoothstep(.42,.86,spokes+.35*lum))+
    smoothstep(.63,.94,lum)*step(rim,r)*(1.-smoothstep(.34,.52,r));
  ink+=1.-smoothstep(.054,.118+.034*spokes,r);
  light=vec3(1.,.99,.94)*(ink*(1.-smoothstep(.36,.54,r))+1.57*exp(-abs(r-rim)*13.)+.84*exp(-r*21.));
 }
 COLOR=vec4(light,1.);
}
