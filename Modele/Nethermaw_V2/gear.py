from pathlib import Path
import bpy, math, mathutils,os
from mathutils import Vector
b=bpy
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
out=Path('Modele/Nethermaw_V2/Gear').resolve()
out.mkdir(exist_ok=True)
src=Path('Modele/Relikty_Popiolu_II/GLB')
def imp(p,x,y,z,s):
 b.ops.import_scene.gltf(filepath=str(p.resolve()))
 o=b.context.selected_objects[0]
 o.location=(x,-z,y);o.scale=(s,)*3
 return o
def mat(name,c):
 m=b.data.materials.new(name);m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=(*c,1)
 return m

from math import radians
root=out.parent
mats=[mat(n,c) for n,c in [('Dark',(.034,.021,.024)),('Hide',(.17,.067,.039)),('Brass',(.62,.32,.11)),('Canvas',(.087,.15,.123)),('Steel',(.32,.43,.52)),('Glass',(.035,.38,.35)),('Linen',(.35,.25,.14)),('Skin',(.52,.28,.16)),('Hair',(.09,.047,.034))]]
def block(name,p,s,k,bev=.025,rot=0):
 b.ops.mesh.primitive_cube_add(size=1,location=p)
 o=b.context.object;o.name=name;o.scale=s;b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.rotation_euler.y=radians(rot);o.data.materials.append(mats[k])
 if bev:mod=o.modifiers.new('Kant','BEVEL');mod.width=bev;mod.segments=1
 return o
def cyl(name,p,r,d,k,side=False):
 b.ops.mesh.primitive_cylinder_add(vertices=10,radius=r,depth=d,location=p)
 o=b.context.object;o.name=name;o.data.materials.append(mats[k])
 if side:o.rotation_euler.y=math.pi/2
 return o
def gear(wing=False):
 before=set(sc.objects)
 block('Pack',(0,-.81,.12),(1.54,.63,1.56),3,.11)
 block('Lid',(0,-1.13,.53),(1.56,.15,.58),1,.08)
 block('Pouch',(0,-1.18,-.21),(1.14,.24,.63),1,.07)
 block('Fold',(0,-1.32,-.06),(1.13,.06,.22),0)
 cyl('Roll',(0,-.91,.99),.24,1.83,6,True)
 for s in [-1,1]:
  cyl('Tie',(s*.5,-.91,.99),.254,.13,0,True)
  block('Strap',(s*.49,-1.26,.42),(.13,.12,.99),0)
  block('Buckle',(s*.49,-1.34,.32),(.19,.035,.16),2)
  block('Side',(s*.771,-.79,.02),(.12,.47,.86),1)
 block('Seal',(0,-1.38,-.14),(.19,.055,.19),2,.024,45)
 block('Gem',(0,-1.42,-.14),(.1,.04,.1),5,.015,45)
 if wing:
  for ob in set(sc.objects)-before:b.data.objects.remove(ob,do_unlink=True)
  block('Satchel',(-.48,-.77,-1.34),(.83,.43,.69),1,.06)
  block('Flap',(-.48,-1.01,-1.23),(.86,.06,.36),0)
  block('Clasp',(-.48,-1.08,-1.36),(.17,.05,.17),2,.01,45)
  block('Loop',(-.48,-.59,-.98),(.38,.19,.28),1)
 # Miecz w pochwie poprowadzony przy biodrze
 for n,t,w,d,h,k in [('Sheath',0,.23,.21,2.4,0),('Tip',-1.17,.25,.23,.18,2),('Guard',1.22,.71,.22,.11,2),('Grip',1.6,.15,.155,.67,1),('Pommel',1.98,.2,.2,.17,2)]:
  block(n,(-1.28+.259*t,-.66,-1.70+.966*t),(w,d,h),k,.025,15)
 block('BeltLoop',(-1.02,-.56,-.88),(.28,.29,.26),1,.035,15)
 block('FlaskLoop',(.93,-.53,-.89),(.19,.24,.38),1)
 flask=cyl('Flask',(1.12,-.67,-1.38),.39,.31,1);flask.rotation_euler.x=math.pi/2
 disk=cyl('Enamel',(1.12,-.842,-1.38),.29,.047,5);disk.rotation_euler.x=math.pi/2
 block('Strap',(1.12,-.89,-1.38),(.105,.049,.76),0)
 cyl('Mouth',(1.12,-.67,-.97),.13,.19,2);cyl('Cork',(1.12,-.67,-.83),.09,.12,6)
gear()
b.ops.object.select_all(action='SELECT')
for o in sc.objects:o.location*=.28;o.scale*=.28
b.ops.export_scene.gltf(filepath=str(out/'Equipment.glb'),export_format='GLB',use_selection=True,export_apply=True)
b.ops.object.delete()
gear(True)
b.ops.object.select_all(action='SELECT')
for o in sc.objects:o.location*=.28;o.scale*=.28
b.ops.export_scene.gltf(filepath=str(out/'Equipment_Wings.glb'),export_format='GLB',use_selection=True,export_apply=True)
b.ops.object.delete()
def dressed(x,y,female,wing):
 old=set(sc.objects)
 for s in (-1,1):
  block('Arm',(s*1.5,0,0),(.99,1,2),3,.035)
  block('Leg',(s*.5,0,-2),(.98,.99,2),0,.035)
  block('Boot',(s*.5,0,-2.62),(1,1.01,.77),1,.035)
 if not female:block('Torso',(0,0,0),(2,1,2),3,.04)
 else:
  verts=[(x*w,y*d,z) for z,w,d in [(-1,.98,.495),(-.39,.78,.41),(.56,.99,.5),(1,.95,.46)] for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]]
  mesh=b.data.meshes.new('Approx');mesh.from_pydata(verts,[],[(i+j,i+(j+1)%4,i+(j+1)%4+4,i+j+4) for i in [0,4,8] for j in range(4)]+[(3,2,1,0),(12,13,14,15)]);mesh.materials.append(mats[3]);sc.collection.objects.link(b.data.objects.new('Approx',mesh))
 block('Head',(0,0,1.5),(1.16,1.16,1.18),7,.22)
 o=imp(root/'Hair/hair_Messy.glb',0,1.5,0,1);o.data.materials.clear();o.data.materials.append(mats[8])
 gear(wing)
 if wing:imp(next((root/'Traits').glob('06*/*BodyBack*')),0,0,.5,1/.28)
 parent=b.data.objects.new('R6',None);sc.collection.objects.link(parent)
 for o in set(sc.objects)-old-{parent}:o.parent=parent
 parent.rotation_euler.z=radians(27 if not female else -29);parent.location=(x,0,y)
for row in [0,1]:
 for col in [0,1]:dressed(3.65*(2*col-1),3.1*(1-2*row),col,row)
for pos,power in [((4,-6,6),4),((-4,-3,3),2),((0,3,4),3)]:
 b.ops.object.light_add(type='SUN',location=pos);o=b.context.object;o.data.energy=power;o.data.angle=.3;o.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
sc.world=b.data.worlds.new('Tlo');sc.world.color=(.045,.055,.079)
b.ops.object.camera_add(location=(0,-30,2))
cam=b.context.object;cam.rotation_euler=Vector((0,30,-2.4)).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=14.7;sc.camera=cam
sc.render.engine='CYCLES';sc.cycles.samples=4;sc.cycles.use_denoising=True;sc.render.resolution_x=1100;sc.render.resolution_y=1100;sc.render.resolution_percentage=100
sc.render.filepath=str(out/'Fit.png');b.ops.render.render(write_still=True)
