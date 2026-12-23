shader_type spatial;
render_mode unshaded;
varying float latitude;
void vertex(){
 latitude=dot(normalize(VERTEX),normalize(vec3(-.19,.923,.34)));
}
void fragment(){
 float upper=smoothstep(-.29,.02,latitude);
 float facing=max(dot(normalize(NORMAL),normalize(VIEW)),0.);
 float rim=exp(-6.7*facing*facing);
 ALBEDO=vec3(.233,.085,.122)+vec3(.27,.123,.11)*exp(-3.1*abs(latitude+.26))+rim*(.17+.83*upper)*vec3(.7,.315,.27)+upper*vec3(1.,.75,.67)*exp(-25.*facing*facing)+vec3(.32,.11,.15)*(1.-upper);
}
