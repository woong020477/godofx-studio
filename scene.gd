extends SubViewport
var cam=Camera3D.new()
var actor=preload("res://assets/Parallax.fbx").instantiate()
var player
var paths=JSON.parse_string(FileAccess.get_file_as_string("res://path.json"))
var mesh=ImmediateMesh.new()
var glow=StandardMaterial3D.new()
func _ready():
 if not get_parent() is SubViewportContainer:size=Vector2i(1440,810)
 render_target_update_mode=SubViewport.UPDATE_ALWAYS
 own_world_3d=true
 msaa_3d=Viewport.MSAA_2X
 add_child(cam)
 cam.environment=Environment.new()
 cam.environment.background_mode=Environment.BG_COLOR
 cam.environment.background_color=Color("101326")
 cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 cam.environment.ambient_light_color=Color("e5edff")
 cam.environment.ambient_light_energy=.68
 var sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-50,33,0)
 sun.light_energy=.37
 sun.shadow_enabled=true
 sun.shadow_opacity=.55
 floor_node=MeshInstance3D.new()
 floor_node.mesh=PlaneMesh.new()
 floor_node.mesh.size=Vector2(60,60)
 floor_node.position.y=-.005
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type spatial;
 uniform bool combat=false;
 varying vec3 pos;
 void vertex(){pos=VERTEX;}
 void fragment(){
 float r=length(pos.xz);
 vec2 d=abs(fract(pos.xz*2.+.5)-.5)/max(fwidth(pos.xz*2.),vec2(.001));
 float grid=1.-smoothstep(0.,1.,min(d.x,d.y));
 float ring=1.-smoothstep(.001,.006,abs(r-.77));
 ALBEDO=mix(vec3(.005,.006,.019),vec3(.051,.065,.13)+vec3(.055,.062,.11)*grid+vec3(.13,.18,.35)*ring,exp(-r*.88));ROUGHNESS=1.; EMISSION=vec3(.007,.001,.013)+vec3(.04,.009,.032)*exp(-r*.59); ALPHA=1.-smoothstep(3.,9.,r);
 if(combat){
 vec2 uv=pos.xz*.97;
 vec2 lines=abs(fract(uv)-.5)/max(fwidth(uv),vec2(.0001));
 float seam=smoothstep(.25,1.,min(lines.x,lines.y));
 float lit=exp(-r*.44)*(.78+.22*fract(sin(dot(floor(uv),vec2(17.47,31.1)))*849.));
 ALBEDO=vec3(.052,.024,.048)*lit*seam;
 EMISSION=vec3(.17,.073,.135)*lit*(.6+.4*seam);
 }
 }"""
 floor_node.material_override=mat
 add_child(floor_node)
 add_child(actor)
 player=actor.find_child("*AnimationPlayer*",true,false)
 player.play(player.get_animation_list()[0])
 player.pause()
 var ribbon=MeshInstance3D.new()
 ribbon.mesh=mesh
 add_child(ribbon)
 glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 glow.cull_mode=BaseMaterial3D.CULL_DISABLED
 glow.vertex_color_use_as_albedo=true
func joint(t,i):
 var j=clampf(t,0.,335.999)
 var n=int(j)
 return point(n,i).cubic_interpolate(point(n+1,i),point(maxi(0,n-1),i),point(mini(336,n+2),i),j-n)
func point(n,i):
 var a=paths[n][i]
 return Vector3(a[0],a[1],a[2])
var textures={}
func material_for(data):
 if data=="":return glow
 if not textures.has(data):
  var img=Image.new()
  if img.load_png_from_buffer(Marshalls.base64_to_raw(data))!=OK:return glow
  var ink=glow.duplicate()
  ink.albedo_texture=ImageTexture.create_from_image(img)
  if textures.size()>8:textures.clear()
  textures[data]=ink
 return textures[data]
var floor_node
var side=OS.get_environment("SIDE")=="1"
var setpiece
func update_stage(f,layers):
 var view=layers[0]
 var pivot=Vector3(view.pan,view.height,0)
 var rot=Basis(Vector3.UP,deg_to_rad(view.orbit))*Basis(Vector3.RIGHT,-deg_to_rad(view.pitch))
 cam.transform=Transform3D(rot,pivot+rot.z*view.distance)
 cam.fov=view.fov
 var t=layers[1].pose
 actor.visible=layers[1].on
 player.seek(t/30.,true)
 if view.get("scene_id","")=="afterglow":
  if not setpiece:
   setpiece=preload("res://flurry/stage_set.gd").new()
   add_child(setpiece)
  floor_node.material_override.set_shader_parameter("combat",true)
  setpiece.visible=true
  setpiece.pose(self,f)
  if side:
   cam.position=Vector3(2.8,1.65,.35)
   cam.look_at(Vector3(0,.5,-.12))
  var hands=[false,false]
  for layer in layers:
   if layer.kind=="Trail" and layer.on:hands[int(layer.left)]=true
  setpiece.illuminate(self,f,t,hands)
 elif setpiece and setpiece.visible:
  floor_node.material_override.set_shader_parameter("combat",false)
  setpiece.visible=false
  setpiece.flash.visible=false
  actor.transform=Transform3D.IDENTITY
  cam.environment.background_color=Color("101326")
  cam.environment.ambient_light_color=Color("e5edff")
  cam.environment.ambient_light_energy=.68
 mesh.clear_surfaces()
 for row in layers:
  if not row.on or row.kind!="Trail" or row.power<=0:continue
  var hand_index=int(row.left)*2
  var material=material_for(row.get("ink",""))
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
  var samples=[]
  for j in 33:
   var t0=t-j/32.*row.length
   samples.append([actor.to_global(joint(t0,hand_index)),actor.to_global(joint(t0,hand_index+1))])
  for j in 32:
   for band in 3:
    for idx in [0,1,2,2,1,3]:
     var u=(j+idx%2)/32.
     var tip=samples[j+idx%2][0]
     var grip=samples[j+idx%2][1]
     var edge=band+int(idx/2)
     var v=[-.08,.0,.08,1.][edge]
     var c=Color(row.color).lerp(Color.WHITE,.78 if edge==1 else .0)
     c.a=clampf(row.power*(1.-u)*[0.,1.,.52,0.][edge],0,1)
     if material!=glow:
      var uv=edge/3.
      mesh.surface_set_uv(Vector2(1.-u,uv))
      v=uv*1.24-.32
      c=Color.WHITE.lerp(Color(row.color),.22)
      c.a=clampf(row.power,0.,1.)*(.28 if setpiece and setpiece.visible else 1.)
     mesh.surface_set_color(c)
     mesh.surface_add_vertex(tip.lerp(grip,v*row.width))
  mesh.surface_end()
