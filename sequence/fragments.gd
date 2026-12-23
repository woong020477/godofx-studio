extends MultiMeshInstance3D
# One convex, asymmetrical wedge with two ridges and six boundary vertices.
var rng=RandomNumberGenerator.new()
var shards=[]
var rocks=[]
func randf_in(a,b):return rng.randf_range(a,b)
func axis():
 return Vector3(randf_in(-1,1),randf_in(-1,1),randf_in(-1,1)).normalized()
func _ready():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var outline=[Vector3(-.96,.08,0),Vector3(-.46,.94,0),Vector3(.28,.66,0),Vector3(1.,-.15,0),Vector3(.04,-.87,0),Vector3(-.73,-.51,0)]
 for face in 12:
  var tri=[Vector3(.07,.02,1.) if face<6 else Vector3(-.22,.09,-.86),outline[face%6],outline[(face+1)%6]]
  for i in 3:
   st.set_color([Color.RED,Color.GREEN,Color.BLUE][i])
   st.set_uv(Vector2(face,0))
   st.add_vertex(tri[i])
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.use_custom_data=true
 multimesh.mesh=st.commit()
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://sequence/fragments.gdshader")
 material_override=mat
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 rng.seed=72412
 for branch in 5:
  var a=[.74,2.41,3.88,5.57,0.][branch]
  var reach=[.83,.55,.50,.87,.195][branch]
  for i in (38 if branch==4 else 47):
   var core=branch==4
   var debris=i>=19 or core
   var u=randf_in(.02,.97) if debris else (i+.5)/19.
   var angle=randf_in(0,TAU) if core else a+randf_in(-.055,.055)
   var dir=Vector3(cos(angle),-sin(angle),randf_in(-.33,.33) if debris else .09*sin(7*u+a))
   var jitter=Vector3(randf_in(-1,1),randf_in(-1,1),randf_in(-1,1))
   var pos=dir*u*reach+jitter*(.069 if debris else .023)
   if not core:pos+=Vector3(sin(angle),cos(angle),.21)*(.032*sin(17.*u+a)+.017*cos(38.*u-a))
   var length=randf_in(.032,.095) if debris else randf_in(.066,.116)
   var width=randf_in(.017,.063) if debris else randf_in(.04,.11)*(1.-.42*u)
   var size=Vector3(length,width,randf_in(.014,.054))
   var motion=(dir+jitter*.66)*randf_in(.05,.6)
   motion.z+=randf_in(-.33,.65)
   if core:motion*=.29
   elif not debris:motion*=.58
   shards.append([pos,size,angle,axis(),motion,randf_in(-2.8,2.8),randf_in(0,1),branch,u,debris])
 # Needle-shaped inclusions carry the bright seams out from the fractured core.
 for i in 72:
  var a=randf_in(0,TAU)
  var dir=Vector3(cos(a),-.72*sin(a),randf_in(-.44,.44))
  var vel=dir*randf_in(.19,.78)
  shards.append([dir*randf_in(.02,.21),Vector3(randf_in(.082,.247),.004,.007),a,axis(),vel,randf_in(-.31,.31),randf_in(0,1),5,0.,true])
 for i in 122:
  var radius=randf_in(.43,1.04)
  var size=randf_in(.018,.057) if i<10 else randf_in(.0018,.009)
  rocks.append([radius,randf_in(0,TAU),randf_in(.31,.63)/pow(radius,1.32),axis(),randf_in(-1.8,1.8),Vector3(size,size*randf_in(.55,1.1),size*.71),randf_in(-.37,.37)])
 multimesh.instance_count=shards.size()
 custom_aabb=AABB(Vector3(-6,-6,-6),Vector3(12,12,12))
func advance(f,enabled):
 visible=enabled and ((f>=270 and f<342) or f>=345)
 if not visible:return
 if f>=345:
  transform=Transform3D.IDENTITY
  orbit((f-346.)/30.)
  return
 var release=smoothstep(302.,329.,f)
 var settle=smoothstep(270.,281.,f)
 position=Vector3(1.22+.46*settle+.23*release,.86-.043*release-.061*(1.-settle),.19)
 rotation.y=-.26+.14*release
 var count=0
 for s in shards:
  var age=f-[273.,271.,269.4,268.7,269.,302.][s[7]]
  var growth=smoothstep(-.5,.45,age-s[8]*1.35)
  if growth<=0.:continue
  var seedval=s[6]
  var t=smoothstep(299.+seedval*6.,314.+seedval*17.,f)
  var burst=t+.16*smoothstep(326.,341.,f)
  var pt=s[0]+s[4]*burst
  if s[7]<4:
   var tangent=Vector3(sin(s[2]),cos(s[2]),0)
   var u=s[8]
   var kink=sin(u*10.+s[7]*3.)+.42*sin(u*24.+s[7])
   pt+=tangent*(kink*.043*u+(.32-seedval)*t*.16)
   # Fork the fracture in depth as the two faces separate.
   if s[9] and seedval>.49:
    pt+=tangent*(.16+t*.23)*maxf(0.,u-.24)
    pt.z+=u*.12
   pt+=tangent*t*.09*sin(s[7]*4.+u*8.)
   pt.x+=t*.075*cos(s[7]*5.+u*9.)
  pt.y*=1.-.32*t
  pt.x*=1.+.12*t
  if t>0. and s[7]<5:
   pt.z+=.051*t*sin(.21*age+seedval*15.)
   pt.x+=.062*t*sin(.13*age+seedval*8.)
  pt.y+=.019*sin(.14*age+seedval*19.)*t
  var size=s[1]*growth*(1.-.13*s[8])
  if s[7]<4 and seedval>.69:
   size.y*=1.+t*.94
   size.x*=1.+t*.46
  if s[9]:size*=.57+t*.72
  else:size*=1.-t*.39
  var basis3=Basis(s[3],s[5]*(.13+burst))*Basis(Vector3.BACK,-s[2])
  var hot=max(0.,1.-age*.171)*1.42+.009
  if s[7]==5:
   var sparkle=smoothstep(301.,311.,f)*(.5+.5*sin(.39*f+seedval*24.))
   size*=.06+1.04*sparkle
   hot=.22+sparkle*.75
  elif s[7]<4:
   hot+=.38*maxf(0.,1.-abs(age-9.)*.22)+.13*pow(maxf(0.,cos(age*.24+seedval*11.)),3.)
  hot+=t*.182*pow(maxf(0.,sin(age*.27+seedval*31)),5)
  if f>276 and f<336:
   hot*=lerpf(.94-.44*smoothstep(299.,307.,f),1.,smoothstep(.04,.37,pt.length()))
  multimesh.set_instance_transform(count,Transform3D(basis3.scaled_local(size),pt))
  multimesh.set_instance_custom_data(count,Color(hot,seedval,.08+t*.22,0))
  count+=1
 multimesh.visible_instance_count=count
func orbit(t):
 multimesh.visible_instance_count=rocks.size()
 for i in rocks.size():
  var r=rocks[i]
  var a=r[1]+t*r[2]
  var z=sin(a)
  var p=Vector3(cos(a)*r[0],.34*z*r[0]+r[6],z*r[0]).rotated(Vector3.BACK,.21)
  if i<10:
   p.y+=.165*sin(a)*smoothstep(.0,.25,p.z)
  var basis3=Basis(r[3],r[4]*t+r[1]).scaled_local(r[5])
  multimesh.set_instance_transform(i,Transform3D(basis3,p))
  multimesh.set_instance_custom_data(i,Color(0,0,.5+p.z*.5,1))
