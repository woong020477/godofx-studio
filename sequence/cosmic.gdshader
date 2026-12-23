shader_type canvas_item;
uniform sampler2D scene: hint_screen_texture,filter_linear,repeat_disable;
uniform float f;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.31,159.7)))*43758.54);}
float noise(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);}
float clouds(vec2 p){
 float s=0.;float a=.52;
 for(int j=0;j<5;j++){s+=a*noise(p);p=mat2(vec2(1.7,1.13),vec2(-1.13,1.7))*p+8.;a*=.5;}return s;}
void fragment(){
 vec2 p=(SCREEN_UV-.5)*vec2(1.77778,1.);
 float t=(f-346.)/30.;
 float r=length(p);
 vec3 col=texture(scene,SCREEN_UV).rgb;
 if(f>=345.){
 col=mix(col,vec3(1.,.50,.57),exp(-max(t,0.)*7.));
 }else{
 float vign=smoothstep(.28,1.1,r);
 col*=vec3(.94,.82,.86)*(1.-.55*vign);
 col+=vec3(.11,.018,.18)*clouds(p*3.+.01*f)*(.42+vign);
 if(f<164.||f>225.){float z=pow(max(0.,dot(col,vec3(.35,.48,.17))-.18),1.25); col+=z*vec3(.38,.15,.13);}
 if(f>=183.&&f<200.&&p.y<.136&&col.r<.095)col+=vec3(.39,.01,.23)*(1.-smoothstep(.17,.41,col.r))*exp(-22.*abs(p.y-.09+.044*p.x));
 if(f>=219.&&f<=224.){float v=smoothstep(.185,.25,col.r);col=vec3(f==220.?1.-v:v);}
 }
 COLOR=vec4(col,1.);
}
