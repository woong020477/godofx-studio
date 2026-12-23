extends SubViewport
var arc=MeshInstance3D.new()
var mat=StandardMaterial3D.new()
func setup(tex):
 size=Vector2i(1024,512)
 own_world_3d=true
 transparent_bg=true
 var camera=Camera3D.new()
 add_child(camera)
 camera.position.z=3
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=1.25
 add_child(arc)
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_texture=tex
 arc.material_override=mat

const N=128
const FORMS=["Ribbon","Blade","Wave","Tube","Ring","Spiral","Funnel","Sphere","Torus","Contour"]
var form=0
var sections=3
var map=ImageTexture.create_from_image(Image.create(N+1,1,false,Image.FORMAT_RGBAF))
var wire=MeshInstance3D.new()
var signature=[]
var driver=-1
func set_grid(state):
 if not wire.get_parent():
  arc.add_child(wire)
  var paint=StandardMaterial3D.new()
  paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  paint.albedo_color=Color("64e9df")
  paint.no_depth_test=true
  wire.material_override=paint
 wire.visible=state

# Resample at uniform arc length. Keep the same topology between keyframes.
func centerline(knots):
 var line=PackedVector2Array()
 var dist=PackedFloat32Array([0.])
 line.append(Vector2(knots[0][0],knots[0][1]))
 for j in range(1,knots.size()):
  var a=knots[j-1]
  var b=knots[j]
  var p=Vector2(a[0],a[1])
  for i in range(1,49):
   var q=p.bezier_interpolate(Vector2(a[4],a[5]),Vector2(b[2],b[3]),Vector2(b[0],b[1]),i/48.)
   var length=q.distance_to(line[-1])
   if length<.0001:continue
   line.append(q)
   dist.append(dist[-1]+length)
 var pts=PackedVector2Array()
 if dist[-1]<.1:return pts
 var idx=1
 for j in N+1:
  var d=dist[-1]*float(j)/N
  while idx<dist.size()-1 and dist[idx]<d:idx+=1
  pts.append(line[idx-1].lerp(line[idx],inverse_lerp(dist[idx-1],dist[idx],d)))
 return pts

func rebuild(knots,bend,tilt,turn,depth,bank,span):
 arc.rotation_degrees=Vector3(tilt,turn,0)
 var key=[knots,bend,depth,bank,span,form]
 if signature==key:return
 signature=key.duplicate(true)
 sections=17 if form in [3,8] else (25 if form==7 else (9 if form==6 else 3))
 var pts=centerline(knots) if form<4 and knots.size()>1 else PackedVector2Array()
 var free=not pts.is_empty()
 if not free:
  var r=.77/sin(bend)
  for i in N+1:
   var a=(2.*i/N-1.)*bend
   pts.append(Vector2(425,212.5)+425.*Vector2(r*sin(a),r*cos(a)-r*cos(bend)-.385*tan(.5*bend)))
 var normals=PackedVector2Array()
 for i in N+1:
  var d=(pts[mini(N,i+1)]-pts[maxi(0,i-1)]).normalized()
  var n=Vector2(-d.y,d.x)
  if n.is_zero_approx():n=normals[-1] if i else Vector2.DOWN
  if i and normals[-1].dot(n)<0.:n=-n
  normals.append(n)
 var verts=PackedVector3Array()
 var tex=PackedVector2Array()
 var indices=PackedInt32Array()
 var img=Image.create(N+1,1,false,Image.FORMAT_RGBAF)
 var grid=ImmediateMesh.new()
 grid.surface_begin(Mesh.PRIMITIVE_LINES)
 for i in N+1:
  var u=float(i)/N
  var n=normals[i]
  var wide=span*.5
  if free and i>0 and i<N:
   # Limit inner-edge folding at tight turns.
   var dn=normals[i+1]-normals[i-1]
   var radius=pts[i+1].distance_to(pts[i-1])/maxf(.000001,dn.length())/425.
   wide=minf(wide,maxf(.002,radius*.84))
  var p=(pts[i]-Vector2(425,212.5))/425.
  var z=depth*sin(PI*u)
  var center=Vector3(p.x,-p.y,z)
  var step=pts[mini(i+1,N)].distance_to(pts[maxi(0,i-1)])/(1. if i==0 or i==N else 2.)
  var slope=depth*PI*cos(u*PI)*425./(N*maxf(.001,step))
  var axis=Vector3(n.y,n.x,slope).normalized()
  var across=Vector3(n.x,-n.y,0).rotated(axis,deg_to_rad(bank)*(2.*u-1.))*wide
  img.set_pixel(i,0,Color(pts[i].x,pts[i].y,n.x*wide*425.,n.y*wide*425.))
  var radial=Vector3(cos(TAU*u),sin(TAU*u),0.)
  var normal3=across.normalized()
  var height_axis=axis.cross(normal3).normalized()
  for j in sections:
   var v=float(j)/(sections-1)
   var side=2.*v-1.
   var vertex=center+across*side
   var angle=TAU*v
   match form:
    1:vertex=center+across*side*(.015+.985*pow(maxf(0.,sin(PI*u)),.72)*(1.32-.78*u))
    2:vertex+=normal3*.07*sin(4.*TAU*u)+height_axis*.13*cos(3.*TAU*u+side)
    3:vertex=center+wide*.63*(normal3*cos(angle)+height_axis*sin(angle))
    4:vertex=radial*(.405+side*span*.14)+Vector3.BACK*(depth*sin(2.*TAU*u)*.37+side*bank*.0007)
    5:
     var a=TAU*u*2.35
     vertex=Vector3(cos(a),sin(a),0)*(.11+.409*u+side*span*.079)+Vector3.BACK*(u-.5)*(.65+depth)
    6:vertex=radial*(.09+.39*pow(v,1.5))+Vector3.BACK*(side*span*.6+depth*v*v)
    7:
     var lat=side*PI*.5
     vertex=radial*.48*cos(lat)+Vector3.BACK*sin(lat)*(.19+span*.46)
    8:vertex=radial*(.39+span*.148*cos(angle))+Vector3.BACK*(span*.148*sin(angle)+depth*.16*sin(3.*TAU*u))
   verts.append(vertex)
   tex.append(Vector2(u,v))
  var k=i*sections
  for j in sections:
   if i%4==0 and j>0:
    grid.surface_add_vertex(verts[k+j-1])
    grid.surface_add_vertex(verts[k+j])
   if i==0:continue
   grid.surface_add_vertex(verts[k+j-sections])
   grid.surface_add_vertex(verts[k+j])
   if j==sections-1:continue
   var v=k+j-sections
   indices.append_array(PackedInt32Array([v,v+sections,v+1,v+1,v+sections,v+sections+1]))
 grid.surface_end()
 wire.mesh=grid
 map.update(img)
 var mesh=ArrayMesh.new()
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 var shading=PackedVector3Array()
 var tangents=PackedFloat32Array()
 for i in verts.size():
  var base=i-i%sections
  var tangent=(verts[mini(i+sections,N*sections+i%sections)]-verts[maxi(i-sections,i%sections)]).normalized()
  if tangent.is_zero_approx():tangent=Vector3.RIGHT
  var crosswise=verts[mini(i+1,base+sections-1)]-verts[maxi(i-1,base)]
  var normal=crosswise.cross(tangent).normalized()
  if normal.is_zero_approx():normal=Vector3.BACK
  shading.append(normal)
  tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,-1.]))
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_NORMAL]=shading
 arrays[Mesh.ARRAY_TANGENT]=tangents
 arrays[Mesh.ARRAY_TEX_UV]=tex
 arrays[Mesh.ARRAY_INDEX]=indices
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 arc.mesh=mesh
