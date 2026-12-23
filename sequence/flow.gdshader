shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float seconds;
varying vec3 coord;
void vertex(){
 coord=vec3(cos(UV.x),sin(UV.x),cos(UV.y));
}
void fragment(){
 float i=UV2.x;
 float a=atan(coord.y,coord.x);
 float v=coord.z;
 float phase=3.*a+v*1.9+i*2.37;
 float swirl=.46*sin(5.*a+v*3.+i)+.21*sin(13.*a-2.*v+seconds)+.11*sin(29.*a+v);
 float filament=pow(.5+.5*cos(18.*v+swirl*4.+i),6.);
 float current=.61+.27*sin(phase)+.10*sin(7.*a-4.*v+swirl);
 vec3 gas=mix(vec3(1.,.56,.33),vec3(.89,.55,.97),.5+.5*sin(2.*a+v+i+.93*swirl));
 float weight=exp(-i*.28)*(.312+filament*1.17+.26*swirl);
 float edge=1.-smoothstep(.75,1.,abs(v));
 ALBEDO=mix(gas,vec3(1.,.77,.69),.41*exp(-i*.8))*current*weight*1.29;
 ALPHA=edge;
}
