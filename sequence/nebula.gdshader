shader_type spatial;
render_mode unshaded,cull_front;
uniform float seconds;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.31,159.7)))*43758.54);}
float noise(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);}
float clouds(vec2 p){
 float s=0.;float a=.52;
 for(int j=0;j<5;j++){s+=a*noise(p);p=mat2(vec2(1.7,1.13),vec2(-1.13,1.7))*p+8.;a*=.5;}return s;}
void fragment(){
 vec2 p=(SCREEN_UV-.5)*vec2(1.77778,1.);
 float r=length(p);
 vec2 sky=p*(1.+.025/(r*r+.011));
 // Slowly shear the dust into broken spiral arms.
 float angle=atan(p.y,p.x)+seconds*.34;
 float twist=angle+2.8*log(r+.13);
 vec2 spiral=vec2(cos(twist),sin(twist));
 vec2 drift=vec2(seconds*.026,-seconds*.017);
 float warp=clouds(sky*4.2+drift);
 float mist=clouds(spiral*vec2(1.5,2.7)+r*4.+warp*2.+drift);
 float fog=clouds(sky*3.+vec2(seconds*.063,.043*seconds));
 vec3 col=vec3(.052,.012,.095)+vec3(.38,.13,.58)*pow(fog,3.)+vec3(.36,.038,.15)*exp(-5.*r);
 float lane=exp(-6.4*abs(r-.254+.076*spiral.x+.11*(warp-.5)));
 col+=vec3(.060,.027,.036)*lane*(.21+mist*mist*1.34);
 col+=vec3(.046,.021,.084)*smoothstep(.49,.86,mist)*(.4+warp);
 col*=.75+.31*warp;
 vec2 grains=vec2(cos(angle),sin(angle))*r*123.;
 col+=vec3(.95,.64,.31)*pow(noise(grains),13.)*exp(-10.*abs(r-.35))*1.69*mist;
 col+=vec3(.19,.055,.09)*exp(-7.*r);
 ALBEDO=col;
}
