extends Node3D
# Three local-space cubic sweeps. The blade-side hub is sampled
# from the actor rig. No camera or viewport coordinates enter the mesh.
const CURVES=[
 [Vector3(-.64,.39,.05),Vector3(-1.06,1.03,-.28),Vector3(.07,.87,-.65),Vector3(1.14,.18,-.37)],
 [Vector3(-1.02,.27,.5),Vector3(-.25,1.31,.38),Vector3(1.08,1.24,-.15),Vector3(.585,.84,-.4),Vector3(.55,.76,-.49),Vector3(.31,.59,-.57),Vector3(.025,.43,-.61)],
 [Vector3(-1.38,.26,.65),Vector3(-.48,.58,.13),Vector3(1.35,.61,-.46),Vector3(.58,.29,.04)]]
const TIMES=[47.65,53.68,59.7]
const DUR=[7.,9.,8.]
var list=[]
func _ready():
 var tex=load("res://flurry/silk.png") if OS.has_feature("template") else ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://flurry/silk.png")))
 for j in 3:
  var node=MeshInstance3D.new()
  var m=ShaderMaterial.new()
  m.shader=preload("res://flurry/slash.gdshader")
  m.set_shader_parameter("silk",tex)
  node.mesh=build(j)
  node.extra_cull_margin=1.5
  node.material_override=m
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(node)
  list.append(node)
func path(j,u):
 var a=CURVES[j]
 var second=j==1 and u>.72
 var k=3 if second else 0
 var t=((u-.72)/.28 if second else u/.72) if j==1 else u
 return a[k].bezier_interpolate(a[k+1],a[k+2],a[k+3],t)
func build(j):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 161:
  var u=i/160.
  var pt=path(j,u)
  var tangent=(path(j,u+.001)-path(j,u-.001)).normalized()
  var width=tangent.cross(Vector3.BACK).normalized().rotated(tangent,.27*sin(5.*u)+.15)
  var size=[.152,.218,.14][j]*pow(maxf(.001,sin(PI*u)),.38)
  for v in 5:
   var f=v/4.
   st.set_uv(Vector2(u,f))
   st.add_vertex(pt+size*((2.*f-1.)*width+Vector3.BACK*.09*sin(TAU*f)))
  if i>0:
   for k in 4:
    var start=(i-1)*5+k
    for offset in [0,5,1,1,5,6]:st.add_index(start+offset)
 return st.commit()
func advance(stage,f,t,hands):
 for j in 3:
  var mesh=list[j]
  var elapsed=f-TIMES[j]
  var u=elapsed/DUR[j]
  var side=[0,2,0][j]
  mesh.visible=hands[side>>1] and u>=0 and u<1
  if not mesh.visible:continue
  var hub=stage.actor.to_global(stage.joint(t,side+1))
  var base=Vector3(.04,.52,-.12)
  var pivot=base.lerp(hub,.16)
  var drive=clampf(elapsed/[1.64,2.09,2.58][j],0.,1.)
  var spin=lerpf([-.56,.43,-.46][j],0.,1.-pow(1.-drive,2.))+[.15,-.14,.18][j]*u
  var rot=Basis(Vector3.UP,spin)*Basis(Vector3.RIGHT,.15*(u-.33))
  mesh.transform=Transform3D(rot*Basis(Vector3.UP,.24),pivot-rot*base+stage.actor.position*.4)
  var mat=mesh.material_override
  mat.set_shader_parameter("lead",.12+.91*pow(drive,.74))
  mat.set_shader_parameter("age",u)
  mat.set_shader_parameter("energy",(1.-smoothstep(.13,1.,u))*.92)
  # Match the cutting edge to the moving front of the practice target.
  var contact=[50.,57.,62.][j]
  var weight=smoothstep(contact-2.,contact,f)*(1.-smoothstep(contact+1.,contact+4.,f))
  var target=stage.setpiece.target.to_global(Vector3(0,.49,.129))
  var s=[.725,.91875,.6][j]
  var hit=path(j,s)
  var displacement=mesh.to_local(target)-hit
  mat.set_shader_parameter("contact_u",s)
  mat.set_shader_parameter("shift",displacement*weight)
  if abs(f-contact)<.001 and OS.get_environment("SHOT_DIR")!="":
   var verts=mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
   print("F",f," corrected mesh centerline error ",mesh.to_global(verts[5*roundi(s*160.)+2]+displacement*weight).distance_to(target))
