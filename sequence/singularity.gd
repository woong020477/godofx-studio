extends Node3D
# All surfaces are in world space. Only the background haze and bloom are composited.
var sky=ShaderMaterial.new()
var disk=Node3D.new()
var ribbons=[]
var gas_material=ShaderMaterial.new()
func surface(parent,title,geometry,material):
 var part=MeshInstance3D.new()
 part.name=title
 part.mesh=geometry
 part.material_override=material
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 return part

func _ready():
 name="Singularity"
 visible=false
 position.y=.055
 var field=SphereMesh.new()
 field.radius=10.
 field.height=20.
 sky.shader=preload("res://sequence/nebula.gdshader")
 surface(self,"Nebula",field,sky)
 var sphere=SphereMesh.new()
 sphere.radius=.185
 sphere.height=.37
 sphere.radial_segments=96
 sphere.rings=48
 var core=ShaderMaterial.new()
 core.shader=preload("res://sequence/horizon.gdshader")
 surface(self,"Horizon",sphere,core)
 disk.name="Accretion"
 add_child(disk)
 gas_material.shader=preload("res://sequence/flow.gdshader")
 for i in 6:
  var radii=[.206,.222,.248,.279,.319,.375]
  var widths=[.019,.017,.025,.027,.031,.038]
  var part=surface(disk,"Orbit%d"%i,ring(i,radii[i],widths[i]),gas_material)
  ribbons.append(part)
 var halo=ShaderMaterial.new()
 halo.shader=preload("res://sequence/halo.gdshader")
 var shell=SphereMesh.new()
 shell.radius=.219
 shell.height=.438
 shell.radial_segments=96
 shell.rings=48
 surface(self,"PhotonShell",shell,halo)

func ring(layer,radius,width):
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 const N=192
 const M=10
 for i in N:
  var a=TAU*i/N
  var radial=Vector3(cos(a),0,sin(a))
  var ripple=.003*sin(a*3.+layer)+.0015*cos(a*7.-layer)
  var lift=.008*sin(a*2.+layer*1.26)+.002*sin(a*5.)
  for j in M:
   var b=TAU*j/M
   var w=width*(1.+.17*sin(a*4.+layer))
   st.set_uv(Vector2(a,b))
   st.set_uv2(Vector2(layer,0))
   st.add_vertex(radial*(radius+ripple+w*cos(b))+Vector3.UP*(lift+w*.44*sin(b)))
 for i in N:
  for j in M:
   var u=(i+1)%N
   var v=(j+1)%M
   for k in [i*M+j,i*M+v,u*M+j,u*M+j,i*M+v,u*M+v]:st.add_index(k)
 return st.commit()

func advance(f,enabled):
 visible=enabled and f>=345
 if not visible:return
 var t=(f-345.)/30.
 disk.position.y=-.023
 disk.basis=Basis(Vector3.BACK,.19+.039*sin(1.28*t))*Basis(Vector3.RIGHT,.359+.036*sin(t*1.53+.7))
 for i in ribbons.size():
  ribbons[i].rotation.y=t*2.5*pow(.74,i)+i*1.21
 sky.set_shader_parameter("seconds",t)
 gas_material.set_shader_parameter("seconds",t)
