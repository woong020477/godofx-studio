shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec3 bary;
varying vec4 params;
void vertex(){
 bary=COLOR.rgb;
 params=INSTANCE_CUSTOM;
}
void fragment(){
 vec3 n=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
 vec3 b=bary/max(fwidth(bary),vec3(.00001));
 float edge=min(b.x,min(b.y,b.z));
 float facet=abs(dot(n,normalize(vec3(-.52,.76,.32))));
 float glint=pow(facet,8.);
 float l=fract(params.y+UV.x*.313);
 if(params.w>.5){
  ALBEDO=vec3(.037,.009,.051)+pow(facet,3.)*vec3(.11,.052,.13);
 }else{
  float rim=(1.-smoothstep(.12,1.6,edge))*smoothstep(.54,1.02,l+facet*.21);
  vec3 base=mix(vec3(.045,.006,.102),vec3(.27,.061,.21),facet*facet*l);
  vec3 hot=vec3(1.,.59,.68)*(rim*1.15+glint*.32+params.x);
  hot+=vec3(.45,.11,.88)*params.z*(.25+facet)*l;
  float glass=smoothstep(.09,.28,params.z)*smoothstep(.5,.86,params.y);
  base*=1.-.68*glass;
  hot*=1.-.78*glass*smoothstep(.5,1.38,edge);
  ALBEDO=base+hot+vec3(.62,.54,.36)*max(0.,params.x-.4);
 }
}
