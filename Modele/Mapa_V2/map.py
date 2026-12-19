# Model w studach, układ Blendera X,Y,Z odpowiada X,-Z,Y w grze.
import bpy as b, math, random, json, os
from pathlib import Path
from mathutils import Vector as V,Matrix
from math import sin,cos,pi,radians as rad
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene;root=Path(__file__).parent.resolve()
rng=random.Random(144);R=rng.uniform;pick=rng.choice
P={'rock':'38404c','shelf':'636665','shade':'242438','blue':'344759','wall':'deb77e','plaster':'f5d399','oak':'714032','wood':'995239','board':'b7774c','beam':'412731','iron':'222337','brass':'d79b50','edge':'ffd990','roof':'20505b','tile':'32727a','red':'9e3836','scarlet':'de6842','moss':'59713e','grass':'87a747','fern':'adc553','leaf':'397659','deep':'1c5951','bark':'473039','vein':'704438','water':'2fabb3','foam':'bffff3','lamp':'ffac45','jade':'51fddd','cloth':'faddaa','dirt':'ad8457','violet':'8a609a'}
P.update(pine='164652',mint='65a55b',stone='9d9882',sand='947b62',dust='a98c6b',gold='ffda36',sky='56cefb',grass='71994a',moss='527938',leaf='287555',rock='455367',blue='405e78',deep='205660')
def linear(h):return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4]]
mats={}
for k,h in P.items():
 m=b.data.materials.new(k);m.use_nodes=True;col=(*linear(h),1);m.diffuse_color=col;bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=col
 bs.inputs['Roughness'].default_value=.79
 if k in ['lamp','jade','foam','gold','sky']:
  bs.inputs['Emission Color'].default_value=col;bs.inputs['Emission Strength'].default_value={'lamp':3.5,'jade':2,'foam':.4,'gold':.65,'sky':.65}[k]
 mats[k]=m
groups={};group='Brink'
def geo(v,f,k):
 a,g,c=groups.setdefault(group,([],[],[]));n=len(a);a.extend(v);g.extend([tuple(n+i for i in q) for q in f]);c.extend([k]*len(f))
def box(p,s,k,ang=0,M=None):
 if M is None:M=Matrix.Rotation(ang,3,'Z')
 geo([V(p)+M@V((x*s[0]*.5,y*s[1]*.5,z*s[2]*.5)) for z in [-1,1] for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],k)
def line(a,d,w,k,h=None):
 a,d=V(a),V(d);q=d-a;box((a+d)/2,(w,h or w,q.length),k,M=q.to_track_quat('Z','Y').to_matrix())
def rod(a,d,r,t,k,n=8):
 a,d=V(a),V(d);M=(d-a).to_track_quat('Z','Y').to_matrix()
 v=[p+M@V((s*cos(2*pi*i/n),s*sin(2*pi*i/n),0)) for p,s in [(a,r),(d,max(.001,t))] for i in range(n)]
 geo(v,[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],k)
def cyl(x,y,z,r,h,k,n=12,t=None):rod((x,y,z),(x,y,z+h),r,r if t is None else t,k,n)
def blob(p,s,k,n=7):
 v=[V(p)+V((s[0]*cos((i+j*.37)*2*pi/n)*rr,s[1]*sin((i+j*.37)*2*pi/n)*rr,s[2]*(z+R(-.12,.12)))) for j,(rr,z) in enumerate([(.54,-.74),(1,0),(.68,.6)]) for i in range(n)]
 v.extend([V(p)+V((0,0,s[2]*z)) for z in [-1,1]])
 f=[]
 for i in range(n):
  l=(i+1)%n;f.extend([(3*n,l,i),(3*n+1,i+2*n,l+2*n)])
  for j in [0,n]:f.extend([(i+j,l+j,i+j+n),(i+j+n,l+j,l+j+n)])
 geo(v,f,k)
def ring(p,r,w,k,vertical=False,n=24):
 def pt(i):
  a=2*pi*i/n
  return V(p)+V((cos(a)*r,0 if vertical else sin(a)*r,sin(a)*r if vertical else 0))
 for i in range(n):line(pt(i),pt(i+1),w,k)
def isle(x,y,z,r,top):
 cyl(x,y,z-55,r*.33,53,'rock',16,r*.98)
 cyl(x,y,z-3,r*.99,2.4,'shelf',20,r)
 cyl(x,y,z-.7,r,.7,top,24)
 for i in range(27):
  a=i*2*pi/27;u=x+cos(a)*r*.86;v=y+sin(a)*r*.86;h=R(18,64);s=R(.13,.22)*r
  rod((u*.76+x*.24,v*.76+y*.24,z-h),(u,v,z-R(1,5)),s*.38,s,pick(['rock','shade','blue']),6)
  if i%2==0:
   rod((u,v,z-6),(u,v,z-.8),s*.9,s*.91,top,7)
   for j in range(3):
    q=u+cos(a)*s*.92+j*.37;w=v+sin(a)*s*.92
    rod((q,w,z-2),(q+1,w,z-R(6,23)),.52,.07,'deep',5)
def crown(p,w,k):
 for j in range(4):
  u=R(-.26,.26);v=R(-.26,.26)
  box(p+V((u*w,v*w,j*w*.115)),(w*R(1.05,1.52),w*R(.92,1.41),w*.39),k if j<3 else pick(['mint','moss','leaf']),R(-.27,.27))
def tree(x,y,z,h,old=False):
 p=V((x,y,z));top=p+V((R(-.09,.09)*h,R(-.1,.1)*h,h*.76))
 rod(p,top,h*.102,h*.052,'bark',7)
 for j in range(5):
  a=j*pi*.4;d=V((cos(a),sin(a),0));m=p.lerp(top,.55+R(-.1,.15));q=top+d*h*R(.17,.28)+V((0,0,R(-.17,.08)*h))
  rod(m,q,h*.053,h*.026,'vein',5);rod(p+V((0,0,h*.27)),p+d*h*.19,h*.08,.24,'bark',5)
  crown(q,h*.32,pick(['deep','leaf','pine'] if old else ['leaf','moss','grass']))
  if j%2==0:
   for s in range(3):
    a=q+d*s*.65;rod(a,a-V((0,0,h*R(.16,.4))),.16,.06,'leaf',4)
 crown(top+V((0,0,h*.123)),h*.47,'leaf' if old else 'grass')
def pine(x,y,z,h):
 cyl(x,y,z,h*.05,h*.81,'bark',6,h*.022)
 for j in range(5):
  r=h*(.214-.029*j)
  cyl(x,y,z+h*(.22+.135*j),r,h*.27,['pine','deep','leaf','leaf','mint'][j],7,r*.13)
def beacon(x,y,z):
 cyl(x,y,z,.24,4.7,'beam',6);cyl(x,y,z+4.5,.51,.28,'brass',6);cyl(x,y,z+4.78,.44,1.05,'lamp',6);cyl(x,y,z+5.83,.77,.56,'iron',6,.08)
def house(x,y,w,d,h,col,stucco):
 z=0;roof=h+w*.37
 box((x,y,h/2),(w,d,h),stucco)
 box((x,y,1),(w+.34,d+.34,2),'shelf')
 for i in [-1,1]:
  for j in [-1,1]:box((x+i*w/2,y+j*d/2,h/2),(.56,.56,h+.3),'beam')
 for a in range(0,int(h)+1,7):box((x,y,a+.17),(w+.66,d+.66,.48),'oak')
 for j in range(round(h/7)):
  Z=j*7+3.8
  for i in [-1,0,1]:
   X=x+i*w*.315;Y=y-d/2-.23
   if i==0 and j==0:
    box((X,Y,2.72),(3.8,.46,5.44),'beam');box((X,Y-.24,2.56),(3.15,.22,5),'wood')
    for s in [-1,1]:box((X+s*1.72,Y-.19,2.7),(.26,.35,5.4),'brass')
    continue
   for xx,yy,ww,dd in [(X,Y,2.35,.27),(x+w/2+.18,y+i*d*.31,.27,2.35)]:
    box((xx,yy,Z),(ww+.48,dd+.48,3.8),'beam');box((xx,yy,Z),(ww+.58 if ww<1 else ww,dd+.58 if dd<1 else dd,3.16),'lamp')
    box((xx,yy,Z),(ww+.68 if ww<1 else .17,dd+.68 if dd<1 else .17,3.23),'oak');box((xx,yy,Z),(ww+.69,dd+.69,.21),'oak')
  for sign in [-1,1]:
   X=x+sign*w*.17;box((X,y-d/2-.16,Z),(.32,.43,7),'oak')
 for s in [-1,1]:
  Y=y+s*d*.5
  geo([(x-w/2,Y,h),(x+w/2,Y,h),(x,Y,roof)],[(0,1,2) if s<0 else (2,1,0)],stucco)
  line((x,Y,h),(x,Y,roof),.47,'beam')
  for i in [-1,1]:line((x,Y,h),(x+i*w*.28,Y,h+w*.155),.31,'oak')
 for side in [-1,1]:
  a=side*math.atan(.74);M=Matrix.Rotation(a,3,'Y')
  for j in range(6):
   u=(w/2+1.6)*(j+.5)/6
   box((x+side*u,y,roof-.74*u+.38),((w/2+1.6)*1.25/6+.22,d+3,.65),col if j%2==0 else ('tile' if col=='roof' else 'scarlet'),M=M)
  for s in [-1,1]:line((x,y+s*(d/2+1.55),roof+.63),(x+side*(w/2+1.7),y+s*(d/2+1.55),h-.54),.62,'brass')
 box((x,y,roof+.66),(.85,d+4,.85),'beam')
 box((x+w*.29,y+2,roof-1),(2,2,7),'rock');box((x+w*.29,y+2,roof+2.6),(2.65,2.65,.7),'brass')
def bridge(start,end,name):
 global group
 group=name
 a,d=V(start),V(end);f=(d-a).normalized();r=f.cross(V((0,0,1))).normalized();up=r.cross(f);M=Matrix((r,f,up)).transposed()
 count=math.ceil((d-a).length/1.53)
 for j in range(count):
  p=a.lerp(d,(j+.5)/count)
  box(p-up*.27,(11.5,(d-a).length/count+.022,.54),pick(['wood','board','board','oak']),M=M)
 for s in [-1,1]:
  delta=r*s*5.25
  line(a+delta-up*.75,d+delta-up*.75,.95,'beam')
  for j in range(9):
   t=j/8;p=a.lerp(d,t)+delta
   box(p+V((0,0,1.27)),(.6,.6,3.74),'oak')
   box(p+V((0,0,3.1)),(.84,.84,.35),'brass')
   if j%4==0:cyl(*p[:2],p.z+3.31,.31,.7,'lamp',6)
   if j>0:
    for H in [1.35,2.78]:
     v=V((0,0,H));mid=prev.lerp(p,.5)+v-V((0,0,.37))
     line(prev+v,mid,.17,'beam');line(mid,p+v,.17,'beam')
   prev=p
  for j in range(4):
   p=a.lerp(d,j*.25)+delta;q=a.lerp(d,(j+1)*.25)+delta
   w=p.lerp(q,.5)-up*4
   line(p,w,.53,'oak');line(w,q,.53,'oak')
isle(-48,0,0,31,'dirt')
# Plac gildii
for i in range(-4,5):
 for j in range(-2,3):
  box((-40+i*4,j*3,-.08),(3.94,2.95,.22),pick(['shelf','shelf','rock']))
for r in [6.4,5.25,2]:ring((-42,0,.088),r,.114,'brass')
for i in range(8):
 a=pi*i/4
 line((-42+2*cos(a),2*sin(a),.1),(-42+5.25*cos(a),5.25*sin(a),.1),.115,'edge')
group='Guild'
house(-51,16,19,12,21,'roof','plaster')
house(-33,15,13,11,14,'red','wall')
house(-66,5,12,15,14,'roof','wall')
house(-60,-14,14,12,7,'red','plaster')
group='BellTower'
for h,r,t,k in [(0,5,5,'rock'),(17,5.6,5.6,'brass'),(18,4.6,4.2,'wall'),(26,5.3,5.3,'oak'),(27,4.5,4.5,'roof'),(34,6.6,.38,'roof')]:
 cyl(-22,8,h,r,{0:17,17:1,18:8,26:1,27:7,34:11}[h],k,8,t)
for i in range(8):
 a=i*pi/4
 cyl(-22+cos(a)*4.46,8+sin(a)*4.46,18,.27,16,'beam',6)
 cyl(-22+cos(a)*4.01,8+sin(a)*4.01,28,.69,4.2,'lamp',6)
cyl(-22,8,44,.16,6,'brass');box((-19.4,8,48),(5,.21,2.1),'red')
ring((-22,3.54,21.8),3,.46,'brass',True,16)
for a in [1.32,3.65]:line((-22,3.25,21.8),(-22+cos(a)*2.3,3.25,21.8+sin(a)*2.3),.25,'beam')
group='Market'
for x,y in [(-43,-14),(-30,-12),(-66,-6)]:
 for i in [-1,1]:
  for j in [-1,1]:cyl(x+i*4.4,y+j*2.7,0,.19,7.5,'beam',6)
 box((x,y+1.9,1.34),(9,2,2.68),'oak')
 for j in range(7):
  k='red' if j%2==0 else 'cloth'
  box((x+(j-3)*1.48,y,7.55),(1.49,7,.35),k,M=Matrix.Rotation(-.19,3,'X'))
  box((x+(j-3)*1.48,y+3.45,6.37),(1.49,.18,1.1),k)
  cyl(x+(j-3)*1.1,y+1.8,2.7,.37,R(.42,1.38),pick(['jade','brass','iron']),6)
for x,y in [(-52,6),(-25,-6),(-23,6),(-57,-6),(-34,6)]:beacon(x,y,0)
group='Quay'
for i in range(24):
 a=pi+.15+i*.118
 x,y=-48+29.7*cos(a),29.7*sin(a)
 cyl(x,y,0,.32,3.55,'oak',6)
 cyl(x,y,3.5,.4,.3,'brass',6)
 if i%4==0:cyl(x,y,3.8,.29,.88,'lamp',6)
 if i:
  for h in [1.4,2.9]:line((X,Y,h),(x,y,h),.23,'beam')
 X,Y=x,y
for x in [-56,-46]:
 box((x,9.3,12),(2.6,.24,7),'red')
 for s in [-1,1]:
  for t in [-1,1]:line((x,9.12,12+t*1.72),(x+s*.92,9.12,12),.17,'brass')
for x,y in [(-31,-7),(-34,-7),(-38,6),(-59,-6),(-47,-8)]:
 box((x,y,1.21),(2.6,2.5,2.42),'wood')
 for z in [.26,2.21]:box((x,y,z),(2.73,2.65,.24),'iron')
 line((x-1.2,y+1.3,.27),(x+1.2,y+1.3,2.17),.25,'oak')
group='WeighStation'
isle(45,0,-18,12,'shelf')
for r in [7.6,6.6,3]:ring((45,0,-17.88),r,.2,'brass')
for i in range(4):
 a=i*pi/2
 line((45+6.6*cos(a),6.6*sin(a),-17.86),(45+6.6*cos(a+pi/2),6.6*sin(a+pi/2),-17.86),.14,'jade')
 cyl(45+7*cos(a),7*sin(a),-17.8,.55,.09,'brass',6)
for x in [36,54]:
 cyl(x,5,-18,1.4,24,'iron',8,1)
 for z in [-17,-14,-2,4,6]:cyl(x,5,z,1.64,.7,'brass',8)
 line((x,5,-2),(45,5,7),.76,'oak')
box((45,5,6),(26,2,1.9),'beam');box((45,5,6.92),(26,2.1,.35),'brass')
for r in [5,4.25,2.32]:ring((45,3,6),r,.51,'brass' if r!=2.32 else 'jade',True)
for i in range(12):
 a=i*pi/6
 line((45+2.32*cos(a),3,6+2.32*sin(a)),(45+5.7*cos(a),3,6+5.7*sin(a)),.3,'brass')
for x,z in [(33,-9),(57,-5)]:
 for s in [-1,1]:line((x,5,6),(x+s*2.55,5,z),.14,'iron')
 cyl(x,5,z-1.6,1.32,1.6,'brass',10,3);cyl(x,5,z,2.48,.3,'jade',10)
 for j in [-1,0,1]:rod((x+j,5,z),(x+j*1.6,5,z+R(2,5)),.81,.02,'jade',5)
for x in [38,52]:beacon(x,-6,-18)
bridge((-18,0,0),(34,0,-18),'WestBridge')
bridge((45,-11,-18),(45,-57,-36),'GroveBridge')
group='Brightgrove'
isle(45,-82,-36,26,'grass')
for i in range(9):box((45+.8*sin(i),-58-i*3,-36.15),(8.2,3.1,.42),'dirt')
for x,y,h in [(32,-68,23),(26,-70,24),(27,-92,18),(48,-101,9),(55,-65,28),(66,-76,24),(62,-97,13)]:tree(x,y,-36,h)
for i in range(86):
 a=R(0,2*pi);r=R(14,24);x=45+r*cos(a);y=-82+r*sin(a)
 if (x<46 and -87<y<-73) or abs(x-45)<6 or abs(x-60)<4:continue
 for j in range(3):rod((x+j*.4,y,-36),(x+j*.55+R(-.7,.7),y+.32,-36+R(.45,2)),.36,.015,pick(['fern','leaf','moss']),4)
group='Spring'
for j in range(6):
 p=(59+R(-2,2),-69+R(-2,3),-34)
 blob(p,(4,4,R(4,8)),'rock')
for i in range(4):
 x=58+i*1.24
 rod((x,-69,-29.4),(x,-74,-35.62),.59,.88,'foam' if i==0 else 'water',6)
 box((x,-88,-35.77),(1.28,29,.28),'water')
 rod((x,-102,-35.85),(x+R(-2,2),-106,-109),.77,.32,'foam' if i==2 else 'water',6)
for i in range(21):blob((R(57,62),R(-76,-73),-35.43),(.49,.65,R(.22,.74)),'foam',5)
group='Camp'
for i in range(10):
 a=i*pi/5;blob((39+cos(a)*2.2,-83+sin(a)*2.2,-35.61),(.79,.66,.68),'shelf',5)
for i in range(5):rod((39+cos(i),-83+sin(i),-35.9),(39+.4*cos(i),-83+.4*sin(i),R(-34,-32)),.7,.01,'lamp',5)
for x,y in [(33,-89),(50,-92)]:
 for s in [-1,1]:
  box((x+s*2.45,y,-32.95),(.33,10,7.95),'cloth' if x==33 else 'red',M=Matrix.Rotation(-s*.676,3,'Y'))
  for j in [5,-5]:line((x+s*5,y+j,-36),(x,y+j,-29.4),.29,'oak')
 box((x,y,-29.6),(.4,12,.44),'beam')
for x,y in [(39,-62),(51,-62),(34,-86),(50,-84)]:beacon(x,y,-36)
# Korzenie schodzące w głąb
group='Understory'
for x,y,z,d in [(-46,0,-10,1),(45,0,-28,-1),(44,-84,-47,-1)]:
 for i in range(7):
  p=V((x,y,z));u=R(-1,1);length=R(23,67)
  for j in range(5):
   q=p+V((d*length*(.31-.063*j),u*12,-3-j*3+R(-3,3)))
   rod(p,q,5-j,4.2-j,'bark' if i%2 else 'vein',7);p=q
group='DistantRim'
for i in range(21):
 a=-.42+i*.18;x=12+cos(a)*R(106,122);y=-19+sin(a)*R(112,132);z=R(-40,16)
 if x>74 and y<-29:continue
 r=R(14,24)
 rod((x,y,-146),(x,y,z),r*.63,r,pick(['blue','rock','shade']),8)
 cyl(x,y,z,r,1.8,'moss',8)
 if i%2:tree(x,y,z,R(42,84),True)
 for j in range(4):rod((x,y,z),(x*.57+R(-10,10),y*.62,z-40-j*9),4,.08,'bark',6)
for x,y,z,h in [(-74,23,0,51),(-82,-19,-7,44),(42,43,-17,58),(8,62,-4,52)]:
 rod((x,y,-143),(x,y,z),11,15,'rock');tree(x,y,z,h,True)
group='Depth'
cyl(0,0,-154,700,2,'deep',32)
for j in range(35):
 x,y=R(-82,100),R(-114,89)
 rod((x,y,-151),(x,y,R(-129,-88)),7,.32,'blue',6)

group='FarCliffs'
for i in range(32):
 a=i*pi/16
 x=182*cos(a);y=173*sin(a)-22
 if y<-85 and x>-55:continue
 rod((x,y,-155),(x,y,R(-17,58)),29,28,pick(['shade','blue','rock']),7)
for i in range(8):
 x=-27+i*14;y=-152-R(0,20)
 rod((x,y,-154),(x,y,R(-50,-23)),16,12,'blue',7)
group='CampSupplies'
for x,y in [(35,-85),(37,-86),(43,-88),(44,-90),(42,-92),(34,-73)]:
 cyl(x,y,-36,1,2.38,'wood',9)
 for z in [-35.74,-34.06]:cyl(x,y,z,1.05,.21,'iron',9)
for i in range(32):
 x=R(29,55);y=R(-101,-95)
 if (x-45)**2+(y+82)**2>24**2:continue
 for j in range(5):rod((x,y,-36),(x+R(-1,1),y+R(-1,1),R(-35.3,-33.5)),.47,.02,pick(['fern','leaf','moss']),4)
# Zachodnia polana
group='Terraces'
for i in range(-6,4):
 x=i*10+5;w=R(25,36)
 box((x,-83,-94.4),(10.05,2*w,114),'blue')
 box((x,-83,-36.87),(10.06,2*w,1.46),'grass')
 for s in [-1,1]:
  y=-83+s*(w-5);h=R(3,10)
  box((x,y,-43+h/2),(10.1,14,14+h),'rock')
  box((x,y,-36+h),(10.24,14.4,1.1),'moss')
  pine(x,y,-35.5+h,R(14,32))
  for j in range(3):
   u=x+R(-4,4);v=y-s*R(6,10);H=R(.35,3.8)
   box((u,v,-36.6+H*.5),(R(3,7),6,H+1),'shelf',.07)
   box((u,v,-36.1+H),(6,6.1,.45),'moss',.07)
for x,y,h in [(-45,-68,37),(-32,-99,25),(-8,-65,30),(16,-101,23),(24,-68,21)]:
 tree(x,y,-36.2,h,False)
for i in range(6):pine(-56,-104+i*8,-36,R(22,40))
group='Trail'
for i in range(20):
 x=-57+i*5;cy=-83+min(6,max(0,(x-21)*.67))
 box((x,cy+sin(i*.6)*.68,-36.11+i*.003),(5.4,R(7.6,9.3),.25),'sand',R(-.05,.05))
 for j in range(4):
  box((x+R(-2,2),cy+R(-3.2,3.2),-35.912+i*.003),(R(.28,1.8),R(.25,.95),.05),pick(['dirt','dust','dust']),R(-.44,.44))
for i in range(185):
 x=R(-54,23);s=pick([-1,1]);y=-83+s*R(6.6,17)
 box((x,y,-36.17),(R(1,6),R(1,3.2),R(.15,.55)),pick(['grass','mint','moss','grass']),R(-.12,.12))
group='SunGate'
for x,z,r in [(1,-25,12),(1,-25,10.6)]:
 for j in range(24):
  if j in [5,6,16,17,18,19]:continue
  def pt(a):return (x,-83+r*cos(a),z+r*sin(a))
  line(pt(j*pi/12+.009),pt((j+1)*pi/12-.009),1.85 if r==12 else .48,'stone' if r==12 else 'brass')
for s in [-1,1]:
 y=-83+s*11.6
 for z,w,h,k in [(-36,6,2,'rock'),(-34,4.7,1,'brass'),(-33,4,10,'stone'),(-23,4.4,.8,'brass'),(-22.2,5,1.2,'rock')]:
  box((1,y,z+h*.5),(w,w,h),k)
 for x in [-1.08,3.08]:
  box((x,y,-28),(.16,2.1,8),'pine')
  for t in [-1,1]:
   for u in [-1,1]:line((x+(.12 if x>1 else -.12),y,-28+u*2.7),(x+(.12 if x>1 else -.12),y+t*.89,-28),.19,'jade')
 for j in range(5):
  box((1,y+s*R(2,5),-35.3),(R(1,3),2,R(1,3)),'stone',R(-1,1))
for z,r,t in [(-18,.02,1.42),(-15,1.42,.02)]:rod((1,-83,z),(1,-83,z+3),r,t,'jade',5)
group='Flowers'
for i in range(155):
 x=R(-52,21);y=-83+pick([-1,1])*R(5.5,15)
 if abs(x-1)<3:continue
 for j in range(6):
  p=V((x+R(-1,1),y+R(-1,1),-36.16))
  q=p+V((R(-.9,.9),R(-.9,.9),R(.65,1.65)))
  rod(p,q,.24,.005,pick(['leaf','fern','moss']),3)
 if i%3==0:
  for j in range(3):
   p=V((x+R(-1,1),y+R(-1,1),-36.14));q=p+V((R(-.48,.48),0,R(1,2.1)))
   rod(p,q,.06,.05,'leaf',4)
   for t in range(4):
    a=t*pi*.5;rod(q,q+V((.47*cos(a),.47*sin(a),.48)),.07,.32,'gold' if i%2 else 'sky',4)
group='Pollen'
for i in range(68):
 x=R(-40,28);y=R(-99,-67);z=R(-33,-17);w=R(.044,.12)
 for s in [-1,1]:rod((x,y,z),(x,y,z+s*w*2),w,.001,'lamp',4)

group='GrassTufts'
for i in range(510):
 x=R(-54,24);y=-83+pick([-1,1])*R(4.5,15)
 for j in range(4):
  a=R(-pi,pi);u=x+R(-.44,.44);v=y+R(-.44,.44)
  geo([(u-.14,v,-36.18),(u+.14,v+.18,-36.18),(u+.51*cos(a),v+.44*sin(a),-36+R(.2,.8))],[(0,1,2)],pick(['grass','mint','fern','moss']))
group='Talus'
for i in range(27):
 x=-56+3*i;y=-108-R(0,8);z=R(-53,-43)
 rod((x+R(-8,8),y+9,-142),(x,y,z),3,R(4,9),pick(['rock','shade','blue']),6)
 cyl(x,y,z,4,.65,'moss',6)
 for j in range(3):rod((x+j,y-4,z),(x+j+1,y-5,z-R(4,21)),.44,.03,'leaf',4)

# Skala sceny 1 jednostka = 0,28 metra.
sc.unit_settings.system='METRIC';sc.unit_settings.scale_length=.28
objects={}
for name,(verts,faces,colors) in groups.items():
 mesh=b.data.meshes.new(name);mesh.from_pydata(verts,[],faces);assert not mesh.validate()
 ks=list(dict.fromkeys(colors))
 for k in ks:mesh.materials.append(mats[k])
 for p,k in zip(mesh.polygons,colors):p.material_index=ks.index(k)
 o=b.data.objects.new(name,mesh);sc.collection.objects.link(o);objects[name]=o
 mesh.calc_loop_triangles();print(name,len(mesh.loop_triangles))
b.context.view_layer.update()
path=[(-55,0,0),(-18,0,0),(34,0,-18),(45,0,-18),(45,-11,-18),(45,-57,-36),(45,-83,-36),(45,-77,-36),(30,-77,-36),(21,-83,-36),(-48,-83,-36)]
dg=b.context.evaluated_depsgraph_get()
errors=[];count=0
for start,end in zip(path,path[1:]):
 a,d=V(start),V(end);r=(d-a).cross(V((0,0,1))).normalized();steps=math.ceil((d-a).length*2)
 for j in range(steps+1):
  for i in [-2,0,2]:
   p=a.lerp(d,j/steps)+r*i
   hit,pt,_,_,o,_=sc.ray_cast(dg,p+V((0,0,6)),(0,0,-1),distance=7)
   count+=1
   if not hit or abs(pt.z-p.z)>.45:errors.append((list(p),o.name if hit else 'gap',pt.z))
print('ROUTE',count,len(errors),errors[:4]);assert not errors
(root/'Route.json').write_text(json.dumps({'studMeters':.28,'xyzStuds':[[x,z,-y] for x,y,z in path],'samples':count,'issues':errors},indent=2))
# Plik wymiany w metrach, lokalna scena Blendera w studach.
for o in objects.values():o.scale=(.28,)*3
b.ops.export_scene.gltf(filepath=str(root/'Brink.glb'),export_format='GLB',export_apply=True,export_yup=True)
for o in objects.values():o.scale=(1,1,1)
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,c in [((-10,-5,118),5.2,(1,.9,.72)),((35,55,33),1.85,(.45,.87,1))]:
 b.ops.object.light_add(type='SUN',location=xyz);o=b.context.object;o.data.energy=power;o.data.angle=.13;o.data.color=c;aim(o,(0,0,0))
for p,k,power in [((-21,-84,-21),(.49,.81,1),4800),((4,-84,-16),(.57,.86,1),6300),((29,-83,-21),(.53,.8,1),4200),((39,-83,-32),(1,.31,.06),800),((0,-24,-74),(.04,1,.84),155000),((45,0,-11),(.07,1,.82),780),((-36,-4,8),(1,.5,.16),1600)]:
 b.ops.object.light_add(type='POINT',location=p);o=b.context.object;o.data.energy=power;o.data.color=k;o.data.shadow_soft_size=6
sc.world=b.data.worlds.new('Morning');sc.world.color=(.48,.77,1.14)
# Lekka mgła zatrzymana w obrębie kotliny.
b.ops.mesh.primitive_cube_add(size=2,location=(0,0,-43));mist=b.context.object;mist.name='Mist_preview';mist.scale=(168,167,134);mist.display_type='WIRE'
m=b.data.materials.new('Mist');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();out=nt.nodes.new('ShaderNodeOutputMaterial');fog=nt.nodes.new('ShaderNodeVolumeScatter');fog.inputs['Density'].default_value=.0048;fog.inputs['Color'].default_value=(.24,.62,1,1);nt.links.new(fog.outputs[0],out.inputs['Volume']);mist.data.materials.append(m)
sc.render.engine='CYCLES';sc.cycles.samples=9;sc.cycles.use_denoising=True;sc.cycles.max_bounces=3;sc.cycles.volume_bounces=1
sc.render.resolution_x=1440;sc.render.resolution_y=900;sc.render.resolution_percentage=100
sc.view_settings.look='AgX - Medium High Contrast'
cams=[]
for name,loc,at,lens in [('Meadow',(-31,-85,-29),(5,-82,-27),19),('Panorama',(71,-291,187),(0,-42,-13),37),('Passage',(28,-80,-30),(-5,-85,-26),18),('CampView',(44,-70,-30),(39,-86,-33),20),('Plan',(0,-32,255),(0,-32,-20),0)]:
 b.ops.object.camera_add(location=loc);cam=b.context.object;cam.name=name;aim(cam,at);cams.append(cam)
 if lens:cam.data.lens=lens
 else:cam.data.type='ORTHO';cam.data.ortho_scale=315
sc.camera=cams[0]
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.overlay.show_overlays=False;a.spaces.active.shading.color_type='MATERIAL'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(root/'Brink.blend'))
for cam in cams:
 mist.hide_render=False
 fog.inputs['Density'].default_value=.0014 if cam.name=='Panorama' else .0048
 sc.camera=cam;mist.hide_render=cam.name=='Plan'
 sc.render.filepath=str(root/(cam.name+'.png'));b.ops.render.render(write_still=True)

