extends RefCounted
static func run(a):
 var out=OS.get_environment("RIBBON_TEST")
 for i in 4:await RenderingServer.frame_post_draw
 a.set_view(2)
 assert(a.arc.driver==-1)
 await a.handle(out+"../Contours/contour.json","open")
 assert(a.arc.driver==0)
 a.seek(6)
 var first=a.arc.arc.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 a.seek(15)
 var second=a.arc.arc.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 assert(first[193].distance_to(second[193])>.1)
 a.seek(10)
 a.rows[0].mask=[]
 a.rows[0].tracks.erase("mask")
 a.change_mesh(.36,"depth")
 a.change_mesh(55.,"bank")
 a.change_mesh(.34,"span")
 a.assign(25.,"tilt")
 a.assign(-14.,"turn")
 a.mark_driver()
 a.toggle_grid()
 await a.handle(out+"ribbon.json","save")
 await a.handle(out+"ribbon.tres","mesh")
 var saved=ResourceLoader.load(out+"ribbon.tres","",ResourceLoader.CACHE_MODE_IGNORE)
 var arr=saved.surface_get_arrays(0)
 var verts=arr[Mesh.ARRAY_VERTEX]
 var uv=arr[Mesh.ARRAY_TEX_UV]
 assert(verts.size()==387 and arr[Mesh.ARRAY_INDEX].size()==1536)
 assert(abs(verts[193].z-.36)<.001)
 for i in verts.size():
  assert(verts[i].is_finite() and arr[Mesh.ARRAY_NORMAL][i].is_finite())
  assert(abs(uv[i].x-float(int(i/3))/128.)<.001)
 a.preset(0)
 await a.handle(out+"ribbon.json","open")
 assert(a.arc.arc.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==verts)
 await a.handle(out+"strip.png","png")
 for i in 3:await RenderingServer.frame_post_draw
 a.get_viewport().get_texture().get_image().save_png(out+"wire.png")
 a.toggle_grid()
 for i in 4:await RenderingServer.frame_post_draw
 a.arc.get_texture().get_image().save_png(out+"preview.png")
 print("RIBBON PASS ",verts.size()," vertices ",saved.get_aabb())
 a.get_tree().quit()
