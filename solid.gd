extends RefCounted

static func curve(knots):
 var pts=PackedVector2Array()
 for j in knots.size():
  var a=knots[j]
  var b=knots[(j+1)%knots.size()]
  for i in 5:
   var p=Vector2(a[0],a[1]).bezier_interpolate(Vector2(a[4],a[5]),Vector2(b[2],b[3]),Vector2(b[0],b[1]),i*.2)
   if pts.is_empty() or pts[-1].distance_squared_to(p)>.0001:pts.append(p)
 return pts

static func make(paths,thickness,grid=null,colors=[]):
 var mesh=ArrayMesh.new()
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=0
 for path_id in paths.size():
  var path=paths[path_id]
  if path.size()<3:continue
  var p=curve(path)
  if Geometry2D.is_polygon_clockwise(p):p.reverse()
  var ids=Geometry2D.triangulate_polygon(p)
  if ids.is_empty():
   p.clear()
   for pt in path:p.append(Vector2(pt[0],pt[1]))
   if Geometry2D.is_polygon_clockwise(p):p.reverse()
   ids=Geometry2D.triangulate_polygon(p)
  if ids.is_empty():continue
  var n=p.size()
  var vertices=PackedVector3Array()
  var indices=PackedInt32Array()
  for side in [1,-1]:
   for pt in p:
    vertices.append(Vector3((pt.x-425.)/425.,(.5-pt.y/425.),side*thickness*.5))
  for i in range(0,ids.size(),3):
   var a=ids[i]
   var b=ids[i+1]
   var c=ids[i+2]
   indices.append_array(PackedInt32Array([a,b,c,c+n,b+n,a+n]))
  for i in n:
   var j=(i+1)%n
   indices.append_array(PackedInt32Array([i,i+n,j,j,i+n,j+n]))
   if grid:
    for k in [i,j,i+n,j+n,i,i+n]:grid.surface_add_vertex(vertices[k])
  for i in range(0,indices.size(),3):
   var a=vertices[indices[i]]
   var b=vertices[indices[i+1]]
   var c=vertices[indices[i+2]]
   var normal=(c-a).cross(b-a).normalized()
   for j in range(i,i+3):
    var k=indices[j]
    st.set_uv(p[k%n]/Vector2(850,425))
    if colors.size():st.set_color(Color(colors[path_id]))
    st.set_normal(normal)
    st.add_vertex(vertices[k])
  count+=indices.size()/3
 if not count:return null
 st.index()
 st.commit(mesh)
 return mesh
