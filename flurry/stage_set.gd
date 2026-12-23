extends Node3D
var target=Node3D.new()
func piece(y,r,h,color):
 var o=MeshInstance3D.new()
 target.add_child(o)
 var m=CylinderMesh.new()
 m.top_radius=r
 m.bottom_radius=r
 m.height=h
 o.mesh=m
 o.position.y=y
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color(color)
 mat.metallic=.25
 o.material_override=mat
 return o
func _ready():
 add_child(target)
 target.position=Vector3(.21,0,-.645)
 target.rotation.y=-.28
 piece(.018,.142,.035,"41202a")
 piece(.265,.027,.52,"8a4e38")
 piece(.482,.114,.34,"932d48")
 for y in [.32,.38,.58,.65]:piece(y,.121,.019,"e19c63")
 piece(.70,.085,.09,"6a3541")
 piece(.799,.165,.125,"d9444c").mesh.top_radius=.012
 piece(.872,.023,.026,"fbb463")
 for i in 3:
  var disk=piece(.487,.1-.032*i,.015,"ffdbb6" if i==1 else "dc3841")
  disk.rotation.x=PI*.5
  disk.position.z=.12+.012*i
 var staff=piece(.48,.018,.52,"d7864e")
 staff.rotation.z=PI/2
 for s in [-1,1]:
  var end=piece(.48,.034,.063,"ffdbb6")
  end.position.x=.25*s
  end.rotation.z=PI/2
func pose(stage,f):
 stage.cam.environment.background_color=Color("160821")
 stage.cam.environment.ambient_light_color=Color("e3cbff")
 stage.cam.environment.ambient_light_energy=.53
 var t=clampf((f-44.)/5.,0,1)
 stage.actor.position=Vector3(-.43*(1.-t),0.,.51*(1.-t))
 stage.actor.basis=Basis.IDENTITY
 stage.cam.position+=stage.actor.position+Vector3.UP*.19*smoothstep(66.,67.,f)
 target.rotation.x=-.19*pulse(f,50)-.23*pulse(f,57)-.27*pulse(f,62)
func pulse(f,t):return exp(-abs(f-t)*.64)
var flash
var sweeps
func illuminate(stage,t,pose,hands):
 if not flash:
  sweeps=preload("res://flurry/sweeps.gd").new()
  add_child(sweeps)
  var layer=CanvasLayer.new()
  add_child(layer)
  flash=preload("res://flurry/impact.gd").new()
  layer.add_child(flash)
 sweeps.advance(stage,t,pose,hands)
 var enabled=hands.has(true) and not stage.side
 flash.visible=enabled
 if enabled:flash.advance(stage,t,pose,hands)
