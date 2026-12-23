extends Node3D
signal frame_changed(index:int)
var actor=preload("res://assets/Parallax.fbx").instantiate()
var camera=Camera3D.new()
var player:AnimationPlayer
var elapsed=0.
var speed=1.
var paused=false
var frame=0
var capture=OS.get_environment("CAPTURE")
var samples=OS.get_environment("FRAMES").split(",",false)
var positions=[]
var setpiece
var lens
var size:
 get:return get_viewport().size
var side=false
var trails=ImmediateMesh.new()
var trail_mat=StandardMaterial3D.new()
func hand_trails(f):
 trails.clear_surfaces()
 if not fx.visible or not (f>=44 and f<66 or f>=94 and f<105 or f>=117 and f<131 or f>=266 and f<281):return
 trails.surface_begin(Mesh.PRIMITIVE_TRIANGLES,trail_mat)
 for side_index in [0,2]:
  for i in 28:
   for corner in [0,1,2,2,1,3]:
    var u=(i+int(corner/2))/28.
    var t=f-u*2.3
    var edge=corner%2
    var c=Color("ffd695") if side_index==0 else Color("ff8efa")
    c.a=(1.-u)*(1.-edge)*.29
    trails.surface_set_color(c)
    trails.surface_add_vertex(actor.to_global(joint(t,side_index).lerp(joint(t,side_index+1),edge*.23)))
 trails.surface_end()
var cam=camera
func joint(t,i):
 var n=clampi(floori(t),0,335)
 return positions[n][i].lerp(positions[n+1][i],clampf(t-n,0.,1.))
func sample(key,f):
 var seq=lens[key]
 for i in range(1,seq.size()):
  if f<=seq[i][0]:
   return lerpf(seq[i-1][1],seq[i][1],clampf((f-seq[i-1][0])/(seq[i][0]-seq[i-1][0]),0.,1.))
 return seq[-1][1]

func make(mesh:Mesh,pos:Vector3,color:Color):
 var item=MeshInstance3D.new()
 add_child(item)
 item.position=pos
 item.mesh=mesh
 var mat=StandardMaterial3D.new()
 mat.albedo_color=color
 mat.roughness=.83
 item.material_override=mat
 return item

func cylinder(pos:Vector3,r:float,h:float,col:Color):
 var c=CylinderMesh.new()
 c.top_radius=r
 c.bottom_radius=r
 c.height=h
 return make(c,pos,col)

var hole=preload("res://sequence/singularity.gd").new()
var fragments=preload("res://sequence/fragments.gd").new()
var inspect_rift=OS.get_environment("RIFT_SIDE")=="1"
var ground
func _ready():
 add_child(fragments)
 add_child(hole)
 add_child(actor)
 var strokes=MeshInstance3D.new()
 add_child(strokes)
 strokes.mesh=trails
 trail_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 trail_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 trail_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 trail_mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 trail_mat.vertex_color_use_as_albedo=true
 player=actor.find_child("*AnimationPlayer*",true,false)
 player.play(player.get_animation_list()[0])
 player.pause()
 for row in JSON.parse_string(FileAccess.get_file_as_string("res://path.json")):
  positions.append(row.map(func(a):return Vector3(a[0],a[1],a[2])))
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("170723")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c3dcff")
 env.ambient_light_energy=.52
 camera.environment=env
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=39.6
 add_child(camera)
 var sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-48,145,0)
 sun.light_energy=.37
 sun.shadow_enabled=true
 sun.shadow_opacity=.27
 var fill=DirectionalLight3D.new()
 add_child(fill)
 fill.rotation_degrees=Vector3(-18,-28,0)
 fill.light_energy=.42
 var plane=PlaneMesh.new()
 plane.size=Vector2(100,100)
 ground=make(plane,Vector3(0,-.009,0),Color.WHITE)
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type spatial;
 varying vec3 p;
 void vertex(){p=VERTEX;}
 void fragment(){
 vec2 u=p.xz*1.55;
 vec2 g=abs(fract(u)-.5);
 float tile=1.-smoothstep(.485,.50,max(g.x,g.y));
 float a=fract(sin(dot(floor(u),vec2(13.3,29.1)))*415.2);
 ALBEDO=mix(vec3(.036,.009,.056),vec3(.17,.08,.13)*(.8+.25*a)*(.52+.48*tile),exp(-.133*dot(p.xz,p.xz)));
 ALPHA=1.-smoothstep(3.,8.,length(p.xz));
 }"""
 ground.material_override=mat
 setpiece=preload("res://flurry/stage_set.gd").new()
 add_child(setpiece)
 dummy=setpiece.target
 lens=JSON.parse_string(FileAccess.get_file_as_string("res://flurry/Afterglow.json")).layers[0].keys
 camera.near=.025
 post=ColorRect.new()
 post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 post.material=ShaderMaterial.new()
 post.material.shader=load("res://sequence/cosmic.gdshader")
 add_child(post)
 fx=load("res://sequence/fx.gd").new()
 add_child(fx)
 var bloom=ColorRect.new()
 bloom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 bloom.material=ShaderMaterial.new()
 bloom.material.shader=load("res://sequence/bloom.gdshader")
 var copy=BackBufferCopy.new()
 copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
 fx.add_child(copy)
 add_child(bloom)
 bloom.name="Bloom"
 fx.visible=OS.get_environment("DRY")==""
var post
var dummy
var fx
# frame, subject center and scale, orbit, elevation, roll, target center and scale, jump
var keys=[
 [0,.50,.49,.21,0,16,0,.50,.47,.20,0],[23,.50,.49,.21,0,16,0,.50,.47,.20,0],
 [24,.50,.52,.39,0,-10,0,.5,.95,.27,2],[29,.51,.59,.28,0,19,0,.48,.54,.26,0],
 [36,.50,.49,.23,0,15,0,.5,.47,.22,0],[41,.61,.51,.41,5,8,-6,.5,.44,.26,0],
 [44,.28,.62,.87,5,5,0,.56,.52,.40,0],[49,.39,.62,.78,0,5,0,.56,.53,.42,0],
 [54,.43,.65,.68,-10,4,3,.58,.54,.43,0],[61,.49,.63,.58,-18,5,0,.56,.53,.40,0],
 [65,.47,.6,.58,20,8,0,.56,.53,.40,0],[67,.46,.56,.56,20,3,0,.58,.61,.41,0],
 [68,.46,.52,.55,18,0,0,.59,.63,.41,.035],[70,.46,.39,.53,11,-6,-2,.6,.67,.39,.39],
 [74,.43,.095,.51,-7,-11,-5,.62,.73,.42,1.3],[77,.44,.18,.47,-19,-9,-4,.62,.73,.42,1.05],[80,.53,.59,.32,-37,2,0,.60,.66,.35,.38],
 [85,.57,.52,.17,-42,4,0,.48,.52,.36,0],[90,.61,.54,.14,-51,6,0,.44,.52,.35,0],
 [96,.43,.59,.42,-37,13,5,.51,.48,.41,0],[101,.40,.61,.59,-32,17,-4,.60,.37,.41,0],
 [108,.33,.57,.76,-32,14,-4,.79,.37,.41,0],[114,.46,.61,.66,-42,17,0,.83,.36,.42,0],
 [119,.56,.49,.45,-28,19,6,.73,.56,.34,.3],[124,.58,.39,.35,-12,11,0,.60,.65,.32,.87],
 [129,.54,.44,.34,0,5,0,.55,.77,.29,1.16],[134,.51,.58,.25,10,12,-3,.52,.78,.24,.56],
 [141,.49,.41,.20,19,5,0,.47,.74,.26,1.32],[153,.51,.56,.16,32,9,0,.45,.70,.28,.45],
 [165,.51,.54,.18,44,7,0,.44,.68,.29,.6],[174,.50,.64,.8,0,6,0,2,2,.3,0],
 [184,.37,.49,1.08,0,2,0,2,2,.3,0],[192,.38,.49,1.09,11,4,0,2,2,.3,0],
 [196,.40,.57,1.03,44,6,-5,2,2,.3,0],[201,.49,.68,1.15,79,3,-3,2,2,.3,0],
 [208,.5,.83,1.22,85,2,0,2,2,.3,0],[221,.5,.83,1.22,87,2,0,2,2,.3,0],
 [222,.50,.52,.25,115,18,0,.50,.52,.23,0],[227,.50,.5,.14,128,19,0,.50,.52,.21,0],
 [249,.5,.51,.13,162,21,0,.50,.52,.21,0],[259,.5,.51,.13,162,21,0,.50,.52,.21,0],
 [260,.16,.65,.74,0,-7,0,2,2,.3,.05],[268,.22,.67,.70,-4,-7,0,2,2,.3,.1],
 [274,.24,.72,.61,-10,-6,0,2,2,.3,0],[286,.20,.70,.55,-15,-4,0,2,2,.3,0],
 [305,.21,.70,.54,-17,-4,0,2,2,.3,0],[335,.17,.70,.58,-21,-4,-4,2,2,.3,0],[472,.17,.70,.58,-21,-4,-4,2,2,.3,0]]
func _process(delta):
 if capture!="":
  if frame>=(samples.size() if samples.size() else 472):return
  if RenderingServer.frame_post_draw.is_connected(save_frame):return
  elapsed=float(samples[frame] if samples.size() else frame)/30.
  RenderingServer.frame_post_draw.connect(save_frame,CONNECT_ONE_SHOT)
 elif not paused:elapsed=fmod(elapsed+delta*speed,472./30.)
 var f=minf(471.,elapsed*30.+.000001)
 camera.environment.ambient_light_energy=.52
 camera.environment.ambient_light_color=Color("c3dcff")
 camera.environment.background_color=Color("170723")
 camera.fov=39.6
 dummy.rotation.x=0.
 player.seek(minf(f,336.)/30.,true)
 var j=0
 while keys[j+1][0]<=f:j+=1
 var a=keys[j]
 var b=keys[j+1]
 var k=[]
 for n in a.size():k.append(lerpf(a[n],b[n],(f-a[0])/(b[0]-a[0])))
 var rot=Basis(Vector3.UP,deg_to_rad(k[4]))*Basis(Vector3.RIGHT,-deg_to_rad(k[5]))*Basis(Vector3.BACK,deg_to_rad(k[6]))
 actor.visible=not fx.visible or not (f>=40 and f<44)
 actor.position=Vector3(1.25*sin(maxf(f,24.)*.053),k[10],2*cos(maxf(f,24.)*.053)) if f<166 else Vector3(0,k[10],0)
 var d=.5/tan(deg_to_rad(camera.fov*.5))
 camera.transform=Transform3D(rot,actor.position+Vector3.UP*.49-rot*Vector3((k[1]-.5)*1.77778,.5-k[2],-d)/k[3])
 dummy.visible=k[7]<1 and not (f>=40 and f<44) and f>=24
 dummy.position=camera.position+rot*Vector3((k[7]-.5)*1.77778,.5-k[8],-d)*.79/k[9]-Vector3.UP*.4
 dummy.rotation.y=deg_to_rad(k[4])+sin(maxf(24.,f)*.14)*.6
 if f>=44 and f<68:
  camera.fov=sample("fov",f)
  var orbit=Basis(Vector3.UP,deg_to_rad(sample("orbit",f)))*Basis(Vector3.RIGHT,-deg_to_rad(sample("pitch",f)))
  camera.transform=Transform3D(orbit,Vector3(sample("pan",f),sample("height",f),0)+orbit.z*sample("distance",f))
  dummy.rotation.y=-.28
  dummy.position=Vector3(.21,0,-.645)
  setpiece.pose(self,f)
 else:
  for hit in [28,79,95,119,133,228,234,241,248]:
   var dt=f-hit
   if dt>=0 and dt<7:
    dummy.rotation.x+=.37*sin(dt*1.12)*exp(-dt*.42)
    camera.position+=rot.x*.023*cos(dt*3.)*exp(-dt*.62)
 var on=fx.visible and f>=44 and f<68
 setpiece.illuminate(self,f,f,[on,on])
 hand_trails(f)
 fx.scale=get_viewport().get_visible_rect().size/Vector2(960,540)
 fx.f=floori(f+.00001)
 post.visible=fx.visible
 $Bloom.material.set_shader_parameter("frame",f)
 $Bloom.visible=fx.visible and (fx.f<220 or fx.f>225)
 post.material.set_shader_parameter("f",float(fx.f))
 fragments.advance(f,fx.visible)
 hole.advance(f,fx.visible)
 ground.visible=f<345 or not fx.visible
 if f>=345 and fx.visible:
  actor.visible=false
  camera.transform=Transform3D(Basis.IDENTITY,Vector3(0,0,1.55))
  camera.environment.background_color=Color.BLACK
  if inspect_rift:
   var angle=(f-345.)/126.*TAU
   camera.position=Vector3(1.58*sin(angle),.71*cos(angle*1.5)-.25,1.58*cos(angle))
   camera.look_at(hole.position)
   post.visible=false
   $Bloom.visible=false
 if inspect_rift and f>=270 and f<342:
  var center=fragments.position
  camera.position=center+Vector3(2.95,.47,.91)
  camera.look_at(center)
  post.visible=false
  $Bloom.visible=false
 fx.modulate.a=0. if inspect_rift and (f>=270 and f<342 or f>=345) else 1.
 frame_changed.emit(fx.f)
 fx.queue_redraw()
func save_frame():
 var i=int(samples[frame]) if samples.size() else frame
 get_viewport().get_texture().get_image().save_jpg(capture+"/%03d.jpg"%i,.96)
 frame+=1
 if frame>=(samples.size() if samples.size() else 472):get_tree().quit()
func _input(e):
 if e is InputEventKey and e.pressed:
  match e.keycode:
   KEY_SPACE:paused=!paused
   KEY_V:fx.visible=!fx.visible
   KEY_C:inspect_rift=!inspect_rift
   KEY_R:elapsed=0.
   KEY_S:speed=.25 if speed==1. else 1.
   KEY_LEFT,KEY_RIGHT:
    paused=true
    elapsed=posmod(roundi(elapsed*30)+(1 if e.keycode==KEY_RIGHT else -1),472)/30.
