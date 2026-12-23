shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_back;
varying float latitude;
void vertex(){
 latitude=dot(normalize(VERTEX),normalize(vec3(-.19,.923,.34)));
}
void fragment(){
 float upper=smoothstep(-.29,.02,latitude);
 float v=max(dot(normalize(NORMAL),normalize(VIEW)),0.);
 float r=sqrt(max(0.,1.-v*v));
 float glow=exp(-16.*abs(r-.856));
 float band=exp(-130.*abs(r-.917));
 ALBEDO=vec3(1.,.53,.45)*glow*.89+vec3(1.,.74,.67)*band*1.5+vec3(1.,.79,.74)*exp(-107.*abs(r-.85))*2.;
 ALPHA=upper;
}
