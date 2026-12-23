shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D silk: source_color, filter_linear, repeat_disable;
uniform float age;
uniform float lead;
uniform float energy;
uniform float contact_u;
uniform vec3 shift;
void vertex(){
 float d=(UV.x-contact_u)*3.2;
 VERTEX+=shift*exp(-d*d);
}
void fragment(){
 float x=UV.x;
 float tail=.87*smoothstep(.26,1.23,age);
 float p=clamp((x-tail)/max(.01,lead-tail),0.,1.);
 float h=(UV.y-.5)*2.;
 float n=texture(silk,vec2(.05+.88*x,.16+.63*UV.y)).a;
 float taper=smoothstep(0.,.42,p)*smoothstep(0.,.19,1.-p);
 float point=lead-x-abs(h)*.155;
 float env=smoothstep(-.005,.009,point)*smoothstep(tail-.015,tail+.12,x);
 float flare=smoothstep(.5,.96,p);
 float w=.009+taper*(.023+.068*flare);
 float d=abs(h);
 float aa=min(.075,fwidth(h)*.55);
 float edge=1.-smoothstep(max(0.,w-aa),w+aa,d);
 float blade=exp(-d*12.)*(.45+flare)*taper;
 float ink=smoothstep(.05,.7,n)*smoothstep(-.035,.22,h)*exp(-d*4.);
 float split=abs(h+(.09+.14*sin(x*6.+age))*taper);
 float line=(1.-smoothstep(.004,.014+aa,split))*smoothstep(.21,.65,n)*taper;
 float fine=abs(h-(.28+.15*sin(x*8.-age*3.))*taper);
 float shard=(1.-smoothstep(.003,.013+aa,fine))*smoothstep(.35,.76,n);
 vec3 col=vec3(1.,.9,.68)*(edge*3.5+line*1.75+shard*.8);
 col+=vec3(1.,.49,.21)*(blade*2.35+.16*exp(-d*4.));
 col+=vec3(.19,.055,.57)*(ink*2.8+.38*exp(-d*4.))*taper;
 ALBEDO=col;
 ALPHA=clamp(energy*env*(1.-smoothstep(.78,1.,d)),0.,1.);
}
