"""Rebuild the Route 14 models with Blender in background mode."""
import bpy
import math
import random
from pathlib import Path
from mathutils import Vector

rng = random.Random(141991)
ROOT = Path(__file__).resolve().parents[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
palette = bpy.data.materials.new("Paint, cedar and tarmac")
palette.use_nodes = True
palette.use_backface_culling = False
bsdf = palette.node_tree.nodes.get("Principled BSDF")
vertex_color = palette.node_tree.nodes.new("ShaderNodeVertexColor")
vertex_color.layer_name = "Pigment"
palette.node_tree.links.new(vertex_color.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = .93

def rgb(hexcolor):
    if not isinstance(hexcolor, str):
        return hexcolor
    return tuple(int(hexcolor[i:i+2], 16) / 255. for i in (0, 2, 4))

def tint(c, k):
    return tuple(min(1,max(0,a*k)) for a in rgb(c))

def to_blender(p):
    return (p[0], -p[2], p[1])

class Mesh:
    def __init__(self, name, pivot=(0,0,0)):
        self.name, self.pivot = name, Vector(pivot)
        self.vertices, self.faces, self.colors = [], [], []

    def face(self, pts, color):
        idx = len(self.vertices)
        self.vertices.extend(to_blender(Vector(p)-self.pivot) for p in pts)
        self.faces.append(tuple(range(idx,idx+len(pts))))
        self.colors.append(rgb(color))

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        layer = mesh.color_attributes.new(name="Pigment", type="BYTE_COLOR", domain="CORNER")
        colors = []
        for poly, col in zip(mesh.polygons, self.colors):
            colors.extend([*col,1.] * poly.loop_total)
        layer.data.foreach_set("color_srgb", colors)
        obj = bpy.data.objects.new(self.name, mesh)
        scene.collection.objects.link(obj)
        mesh.materials.append(palette)
        obj.location = to_blender(self.pivot)
        return obj

def box(b,x,y,z,w,h,d,c):
    x1,x2=x-w/2,x+w/2
    y1,y2=y-h/2,y+h/2
    z1,z2=z-d/2,z+d/2
    b.face([(x1,y1,z2),(x2,y1,z2),(x2,y2,z2),(x1,y2,z2)],c)
    b.face([(x2,y1,z1),(x1,y1,z1),(x1,y2,z1),(x2,y2,z1)],tint(c,.95))
    b.face([(x1,y1,z1),(x1,y1,z2),(x1,y2,z2),(x1,y2,z1)],tint(c,.88))
    b.face([(x2,y1,z2),(x2,y1,z1),(x2,y2,z1),(x2,y2,z2)],tint(c,.94))
    b.face([(x1,y2,z2),(x2,y2,z2),(x2,y2,z1),(x1,y2,z1)],tint(c,1.035))
    b.face([(x1,y1,z1),(x2,y1,z1),(x2,y1,z2),(x1,y1,z2)],tint(c,.74))

def rod(b, p, q, r, c, n=6, end=None):
    p,q = Vector(p),Vector(q)
    axis=(q-p).normalized()
    side=axis.cross(Vector((0,1,0)) if abs(axis.y)<.9 else Vector((1,0,0))).normalized()
    ortho=axis.cross(side)
    circle=[side*math.cos(math.tau*i/n)+ortho*math.sin(math.tau*i/n) for i in range(n)]
    a=[p+r*v for v in circle]
    d=[q+(r if end is None else end)*v for v in circle]
    for i in range(n):
        j=(i+1)%n
        b.face([a[i],a[j],d[j],d[i]],c)
    b.face(d,c)
    b.face(a[::-1],c)

def rock(b,x,y,z,sw,sh,sd,c):
    rings=[]
    phase=rng.uniform(0,6)
    for yy, radius, off in [(-.8,.50,.16),(-.28,1,0),(.40,.85,.28),(.88,.34,.08)]:
        rings.append([(x+sw*radius*math.cos(phase+off+math.tau*i/7),y+sh*(yy+rng.uniform(-.12,.12)),z+sd*radius*math.sin(phase+off+math.tau*i/7)) for i in range(7)])
    for a,d in zip(rings,rings[1:]):
        for i in range(7):
            j=(i+1)%7
            b.face([a[j],a[i],d[i]],tint(c,rng.uniform(.86,1.08)))
            b.face([a[j],d[i],d[j]],tint(c,rng.uniform(.87,1.08)))
    b.face(rings[-1][::-1],c)

def fence(b,x1,z1,x2,z2,height=1.05,style="picket",col="97846a"):
    run=Vector((x2-x1,0,z2-z1))
    length=run.length
    if length<.3: return
    u=run/length
    def at(t,h=0):
        return (x1+t*u.x,h,z1+t*u.z)
    for i in range(1+math.ceil(length/2)):
        p=at(length*i/math.ceil(length/2),height*.52)
        box(b,*p,.13,height*1.04,.13,col)
    if style=="wire":
        rod(b,at(0,height*.94),at(length,height*.94),.032,col)
        # Woven diamond mesh, with top and bottom wire.
        for i in range(int((length+height)/.32)+1):
            t=i*.32-height
            for sign in [-1,1]:
                aa=max(0,t)
                bb=min(length,t+height)
                if bb<=aa:continue
                l1=aa-t;l2=bb-t
                if sign<0:l1=height-l1;l2=height-l2
                # Flat strips read as galvanized wire without tiny cylinders.
                p=Vector(at(aa,l1));q=Vector(at(bb,l2))
                b.face([p,q,q+Vector((0,.016,0)),p+Vector((0,.016,0))],col)
        return
    for hh in [.31,height*.73]:
        rod(b,at(0,hh),at(length,hh),.051,col,4)
    boards=max(1,int(length/(.23 if style=="picket" else .20)))
    for i in range(boards):
        t=length*(i+.5)/boards
        h=height*rng.uniform(.88,1)
        x,_,z=at(t)
        w=.133 if style=="picket" else .19
        color=tint(col,rng.uniform(.79,1.08))
        box(b,x,h/2,z,w*abs(u.x)+.042*abs(u.z),h,w*abs(u.z)+.042*abs(u.x),color)

def tree(b,x,z,h,evergreen=False,autumn=False):
    if evergreen:
        rod(b,(x,0,z),(x,h*.7,z),h*.032,"50473a",6,h*.011)
        for i in range(4):
            y=h*(.13+.15*i)
            rad=h*(.21-i*.025)
            rod(b,(x,y,z),(x,h*(.58+.14*i),z),rad,["43564a","4f6050","516151","576454"][i],9,0.02)
        return
    leanx=rng.uniform(-.07,.07)*h
    leanz=rng.uniform(-.05,.05)*h
    trunk=Vector((x,0,z))
    fork=trunk+Vector((leanx*.4,.38*h,leanz*.4))
    tip=trunk+Vector((leanx,.82*h,leanz))
    bark=rng.choice(["655849","625748","665746","594e41"])
    rod(b,trunk,fork,h*.031,bark,7,h*.021)
    rod(b,fork,tip,h*.022,bark,7,h*.006)
    def limb(p,yaw,l,r,level):
        rise=rng.uniform(.36,.84)
        q=p+Vector((math.cos(yaw)*l*(1-rise*.50),l*rise,math.sin(yaw)*l*(1-rise*.50)))
        rod(b,p,q,r,bark,5,max(.011,r*.43))
        if level:
            for k in (-1,1):
                limb(q,yaw+k*rng.uniform(.26,.96),l*rng.uniform(.49,.69),r*.48,level-1)
        elif autumn and rng.random()<.64:
            col=rng.choice(["9a663c","aa753e","927044","a57a4e","b1824e"])
            rock(b,q.x,q.y,q.z,h*.065,h*.04,h*.067,col)
    seed=rng.random()*6.2
    for i in range(10):
        f=i/12
        p=fork.lerp(tip,f)
        limb(p,seed+i*2.40,h*(.35-.14*f),h*(.015-.007*f),2)

def roof(b,x,y,z,w,d,rise,c,orientation="x"):
    # Gabled roof with ridge running along X or Z.
    if orientation=="z":
        a=(x-w/2,y,z-d/2); q=(x+w/2,y,z-d/2); e=(x,y+rise,z-d/2)
        aa=(a[0],y,z+d/2);qq=(q[0],y,z+d/2);ee=(x,e[1],z+d/2)
        b.face([aa,ee,e,a],c);b.face([ee,qq,q,e],tint(c,.9))
        for p,p2 in [(a,aa),(q,qq)]:rod(b,p,p2,.087,tint(c,.85),4)
        for ridge,edges in [(ee,[aa,qq]),(e,[a,q])]:
            for edge in edges:rod(b,edge,ridge,.085,"b9ac90",4)
    else:
        a=(x-w/2,y,z-d/2);q=(x-w/2,y,z+d/2);e=(x-w/2,y+rise,z)
        aa=(x+w/2,y,z-d/2);qq=(x+w/2,y,z+d/2);ee=(x+w/2,y+rise,z)
        b.face([q,qq,ee,e],c);b.face([e,ee,aa,a],tint(c,.92))
        for p,p2 in [(a,aa),(q,qq)]:rod(b,p,p2,.095,"c5bba2",4)
        for peak,edges in [(e,[a,q]),(ee,[aa,qq])]:
            for edge in edges:rod(b,edge,peak,.076,"b1a48f",4)
    rod(b,e,ee,.082,tint(c,1.05),5)

def window(b,x,y,z,w,h,side,trim,warm=False,shutters=True):
    pane=rng.choice(["796f58","6e7269","616b69","647473","77817d"]) if not warm else rng.choice(["e8bd78","edce8c","dfae69"])
    box(b,x,y,z,w+.16,h+.18,.13,trim)
    box(b,x,y,z+side*.077,w,h,.075,"454b43")
    box(b,x,y,z+side*.12,w-.12,h-.12,.016,pane)
    # Top-left reflected sky and a half-drawn shade.
    box(b,x,y+h*.32,z+side*.133,w-.13,h*.19,.009,tint(pane,1.15))
    box(b,x,y,z+side*.14,.044,h,.023,trim)
    box(b,x,y-.045,z+side*.143,w,.045,.022,trim)
    box(b,x,y-h*.52,z+side*.05,w+.25,.10,.25,trim)
    if shutters:
        for k in (-1,1):
            xx=x+k*(w*.5+.25)
            box(b,xx,y,z+.033*side,.29,h+.03,.10,"54635b")
            for i in range(5):
                box(b,xx,y+(i-2)*h*.145,z+.093*side,.25,.018,.018,"6e7868")

def house(b,x,z,w,d,wall,trim,roofcol,side=1,floors=1,porch=True,feature=False,roof_axis="x"):
    height=2.95+(floors-1)*1.94
    front=z+side*d/2
    box(b,x,.23,z,w+.05,.46,d+.06,"827e70")
    box(b,x,.46+(height-.46)/2,z,w,height-.46,d,wall)
    # Courses of lapped siding, on all exterior walls, just above their shadow lines.
    count=math.ceil((height-.48)/.22)
    for i in range(count):
        yy=.49+i*.22
        color=tint(wall,rng.uniform(.79,.94))
        for zz in (z-d/2,z+d/2):
            box(b,x,yy,zz,w,.026,.034,color)
        for xx in (x-w/2,x+w/2):
            box(b,xx,yy,z,.034,.025,d,color)
    for xx in (x-w/2+.045,x+w/2-.045):
        for zz in (z-d/2+.035,z+d/2-.035):box(b,xx,height*.55,zz,.14,height*.92,.14,trim)
    rise=max(1.4,d*.24)
    if roof_axis=="x":
        for xx in [x-w/2,x+w/2]:
            b.face([(xx,height,z-d/2),(xx,height+rise,z),(xx,height,z+d/2)],tint(wall,.90))
    else:
        for zz in [z-d/2,z+d/2]:
            b.face([(x-w/2,height,zz),(x,height+rise,zz),(x+w/2,height,zz)],tint(wall,.95))
            window(b,x,height+rise*.37,zz+(.03 if zz>z else -.03),.60,.65,1 if zz>z else -1,trim,False,False)
    roof(b,x,height+.06,z,w+.57,d+.52,rise,roofcol,roof_axis)
    # X-ridge roof tiles follow the slope, with alternating shingle courses.
    if roof_axis=="x" and feature:
        for k in range(1,10):
            f=k/10
            zz=z+side*(d+.52)/2*f; yy=height+.07+rise*(1-f)
            rod(b,(x-w/2-.18,yy,zz),(x+w/2+.18,yy,zz),.018,tint(roofcol,.76),4)
            for j in range(int(w/1.05)):
                xx=x-w/2+(j+.25+.38*(k%2))*1.03
                rod(b,(xx,yy,zz),(xx,yy+rise*.065,zz-side*(d+.52)*.0325),.01,tint(roofcol,.84),4)
    # Seamed brick stack with a chimney cap.
    cx=x-w*.25;cz=z-d*.18
    box(b,cx,height+rise*.63,cz,.58,1.80,.58,"945f48")
    for i in range(8):
        box(b,cx,height+rise*.63-.75+i*.20,cz,.60,.017,.60,"a5806b")
    box(b,cx,height+rise*.63+.89,cz,.72,.15,.69,"79746a")
    doorx=x-w*.12
    box(b,doorx,1.36,front,1.02,2.07,.14,trim)
    box(b,doorx,1.34,front+side*.087,.87,1.94,.08,"5c6b60")
    box(b,doorx,1.65,front+side*.14,.61,.79,.03,"998d72")
    for ii in (-.28,.28):box(b,doorx+ii,.80,front+.145*side,.06,.50,.035,"768073")
    rod(b,(doorx+.30,1.17,front+.14*side),(doorx+.30,1.17,front+.21*side),.049,"c6a064",8)
    for xx in (x-w*.34,x+w*(.18 if feature else .27)):
        # Leave the east corner of each foreground house clear for its meter.
        window(b,xx,1.76,front,.95 if feature else .87,1.22,side,trim,(xx<x)==(side>0))
    if floors>1:
        for xx in (x-w*.26,x+w*.26):
            window(b,xx,3.86,front,1,1.12,side,trim,(xx>x))
    for sx in (-1,1):
        for off in [-.23,.20]:
            wx=x+sx*(w/2+.02)
            box(b,wx,1.71,z+off*d,.13,1.33,1.05,trim)
            box(b,wx+sx*.083,1.71,z+off*d,.08,1.19,.91,"6b7772")
            box(b,wx+sx*.127,1.68,z+off*d,.03,.06,.93,trim)
    pw=3.15 if feature else 2.25
    if porch:
        box(b,doorx,.23,front+side*.71,pw,.46,1.40,"9e9380")
        box(b,doorx,2.54,front+side*.76,pw+.29,.15,1.73,"495449")
        box(b,doorx,2.45,front+side*1.58,pw+.25,.13,.13,trim)
        for xx in (doorx-pw*.46,doorx+pw*.46):
            box(b,xx,1.45,front+side*1.35,.12,2.05,.12,trim)
            box(b,xx,.84,front+side*1.35,.19,.76,.19,trim)
        for k in range(2):
            y=.10+.105*k
            box(b,doorx,y,front+side*(1.74-.23*k),1.0,y*2,.41,"aaa18d")
        box(b,doorx, .04,front+side*2.55,1.08,.08,1.65,"a49e8d")
    else:
        for k in range(3):
            y=.08+.07*k
            box(b,doorx,y,front+side*(.80-k*.20),1.27,y*2,.31,"aca795")
    # Porch lamp with separate fixture, warm bulb and brim.
    box(b,doorx+.72,1.94,front+side*.14,.21,.31,.23,"514d40")
    box(b,doorx+.72,1.94,front+side*.23,.145,.23,.16,"efd292")
    box(b,doorx+.72,2.11,front+side*.19,.27,.065,.27,"464b42")
    # Utility service: grounded conduit and a loop of service drop.
    for xx in [x+w*.47]:
        rod(b,(xx,.18,front+side*.09),(xx,height+.40,front+side*.09),.027,"7a8179")
    if feature:
        # Window boxes, weeds and a low evergreen at the foundation.
        for k in range(4):
            xx=x-w*.48+k*.32
            rock(b,xx,.25,front+side*.28,.34,.35,.30,rng.choice(["677252","626b4a","73734d"]))
        box(b,x-w*.34,.99,front+side*.20,1.25,.15,.33,"725e49")

def meter(b,x,y,z,s=1,kind="dial",digits=4):
    # Service enclosure, glass rim, ceramic switch and tamper seal.
    silver="a2a499"
    box(b,x,y,z-s*.10,.48,.66,.20,"707971")
    box(b,x,y,z-s*.005,.44,.61,.07,silver)
    rod(b,(x,y+.065,z),(x,y+.065,z+s*.065),.202,"515b59",20)
    rod(b,(x,y+.065,z+s*.062),(x,y+.065,z+s*.118),.177,"b7c3bc",20,.16)
    rod(b,(x,y+.065,z+s*.119),(x,y+.065,z+s*.125),.151,"d0d3ba",20)
    if kind=="odo":
        box(b,x,y+.087,z+s*.133,.23,.085,.016,"3d463f")
        for i in range(4):box(b,x+(i-1.5)*.053,y+.09,z+s*.144,.023,.039,.008,"d1d0b5")
    else:
        for i in range(digits):
            xx=x+(i-(digits-1)*.5)*(.265/digits)
            rod(b,(xx,y+.095,z+s*.133),(xx,y+.095,z+s*.14),.029,"626d62",9)
            rod(b,(xx,y+.095,z+s*.141),(xx+.012,y+.116,z+s*.144),.007,"d3d8ba",4)
    box(b,x,y-.017,z+s*.135,.22,.018,.014,"8b6547")
    box(b,x,y-.225,z+s*.048,.215,.085,.021,"d3c391")
    for xx in (-.18,.18):
        for yy in (-.24,.255):
            rod(b,(x+xx,y+yy,z+s*.029),(x+xx,y+yy,z+s*.045),.014,"505a52",6)
    rod(b,(x,y-.33,z-.05*s),(x,.15,z-.05*s),.052,"777e77",8)
    rod(b,(x+.16,y-.23,z+.04*s),(x+.20,y-.38,z+.09*s),.009,"8e8170",5)
    box(b,x+.195,y-.38,z+.09*s,.075,.08,.025,"ac8051")

def mailbox(b,x,z,body="53675c"):
    box(b,x,.54,z,.14,1.08,.14,"82705a")
    box(b,x,1.16,z,.32,.28,.48,body)
    box(b,x,1.30,z,.24,.07,.46,tint(body,1.10))
    box(b,x+.175,1.24,z,.025,.14,.045,"a7563c")
    box(b,x+.175,1.31,z+.032,.025,.052,.096,"ad6040")

def wheel(b,x,y,z,r):
    rod(b,(x-.11,y,z),(x+.11,y,z),r,"303632",12)
    for xx in (x-.116,x+.116):
        rod(b,(xx,y,z),(xx+.008,y,z),r*.58,"a2a397",10)
        rod(b,(xx-.001,y,z),(xx+.01,y,z),r*.27,"646963",8)

def car(b,x,z,color="a9a582",utility=False):
    # West/east windshield pillars, squared hood, roof rack, bumper guards.
    # Side profile of U.S. station wagon points east along the curb.
    for xx in [-1.54,1.43]:
        for zz in [-.81,.81]:
            rod(b,(x+xx,.45,z+zz-.13),(x+xx,.45,z+zz+.13),.40,"2e322e",14)
            outer=z+zz+math.copysign(.142,zz)
            rod(b,(x+xx,.45,outer),(x+xx,.45,outer+math.copysign(.014,zz)),.255,"92968d",12)
            rod(b,(x+xx,.45,outer),(x+xx,.45,outer+math.copysign(.021,zz)),.12,"c6c4b2",10)
    box(b,x,.72,z,4.62,.55,1.77,color)
    box(b,x,.98,z,4.48,.12,1.73,tint(color,1.08))
    # Cabin tapers above the belt line.
    profile=[(-2.02,1.03),(-1.85,1.62),(.69,1.62),(1.34,1.03)]
    for s in (-1,1):
        zz=z+s*.85
        b.face([(x+xx,y,zz) for xx,y in profile],"536769")
        for xx,yy,xx2,yy2 in [(-2.02,1.03,-1.84,1.63),(-1.0,1.04,-.96,1.61),(-.14,1.04,-.11,1.61),(.70,1.62,1.34,1.03)]:
            rod(b,(x+xx,yy,zz),(x+xx2,yy2,zz),.042,color,4)
        box(b,x-.52,1.03,zz,3.06,.065,.08,"b9b9a5")
        box(b,x,.70,zz+s*.045,4.5,.061,.03,"6c7666")
        for xx in (-.78,.12):
            box(b,x+xx,.94,zz+s*.046,.19,.045,.032,"bac0b3")
        for xx in (-1.82,-.83,.59):
            box(b,x+xx,.77,zz+s*.041,.015,.36,.013,tint(color,.69))
        box(b,x+.85,1.09,zz+s*.13,.20,.11,.18,color)
    b.face([(x-1.85,1.62,z-.85),(x-1.85,1.62,z+.85),(x+.69,1.62,z+.85),(x+.69,1.62,z-.85)],color)
    for a,c in [(0,1),(2,3)]:
        xx,y=profile[a]; xx2,y2=profile[c]
        b.face([(x+xx,y,z-.80),(x+xx,y,z+.80),(x+xx2,y2,z+.80),(x+xx2,y2,z-.80)],"667a79")
    for s in (-1,1):
        box(b,x+s*2.32,.55,z,.14,.16,1.86,"a6aa9d")
        for zz in (-.59,.59):
            box(b,x+s*2.316,.84,z+zz,.036,.15,.39,"d4cdb0" if s>0 else "975543")
    box(b,x+2.32,.80,z,.038,.23,.67,"566159")
    for k in range(3):box(b,x+2.34,.73+.063*k,z,.03,.022,.66,"aab0a0")
    for xx in (-1.43,.35):
        box(b,x+xx,1.70,z,.055,.07,1.37,"6a7064")
    for zz in (-.65,.65):
        box(b,x-.52,1.72,z+zz,2.04,.083,.065,"8e9586")
    if utility:
        for i in (-.14,.14):
            box(b,x-.5,1.85,z+i,2.80,.12,.065,"9f7850")
        for i in range(8):
            box(b,x-1.72+.34*i,1.84,z,.055,.055,.28,"b39a6d")

def dog_model(b,x,z):
    # Shepherd mix, face west toward the walk. Four offset legs, haunches, ruff and tapered muzzle.
    coat="a57a4b"; dark="514b40"; light="c39b60"
    for xx,zz,k in [(-.33,-.17,.08),(-.30,.16,-.06),(.36,-.17,.08),(.33,.16,-.07)]:
        rod(b,(x+xx,.56,z+zz),(x+xx+k,.22,z+zz),.075,coat,6,.052)
        rod(b,(x+xx+k,.23,z+zz),(x+xx+k-.055,.072,z+zz),.05,light,6,.04)
        rock(b,x+xx+k-.080,.065,z+zz,.092,.058,.055,"807052")
    rock(b,x,.58,z,.54,.23,.225,coat)
    rock(b,x+.08,.69,z,.42,.14,.214,dark)
    rock(b,x-.36,.73,z,.24,.28,.24,coat)
    rock(b,x-.49,.90,z,.226,.197,.164,coat)
    for zz in (-.09,.09):
        rod(b,(x-.43,.99,z+zz),(x-.41,1.23,z+zz*1.4),.088,dark,3,.009)
        rod(b,(x-.56,.936,z+math.copysign(.128,zz)),(x-.58,.936,z+math.copysign(.132,zz)),.026,"302d27",6)
    rock(b,x-.68,.864,z,.18,.088,.111,"705d47")
    rock(b,x-.804,.873,z,.061,.046,.091,"393b33")
    rod(b,(x+.39,.62,z),(x+.61,.70,z-.04),.086,coat,6,.066)
    rod(b,(x+.61,.70,z-.04),(x+.78,.63,z+.02),.068,light,6,.017)
    rod(b,(x-.35,.77,z),(x-.42,.83,z),.165,"935b3f",8)

def pole(b,x,z,h=7.9):
    rod(b,(x,0,z),(x,h,z),.143,"74604a",8,.105)
    box(b,x,h-.45,z,2.38,.14,.15,"7b6a53")
    for i in (-1,0,1):
        rod(b,(x+i*.93,h-.4,z),(x+i*.93,h-.15,z),.049,"494e45",8)
        rod(b,(x+i*.93,h-.33,z),(x+i*.93,h-.22,z),.085,"8e9b8c",8)
    box(b,x,.8,z+.13,.11,.37,.016,"c39e59")
    for k in range(4):
        box(b,x+(-.13 if k%2 else .13),2.2+k*.43,z,.21,.036,.065,"696b60")

def wire(b,p,q,sag=.46,r=.017):
    p,q=Vector(p),Vector(q)
    prv=p
    for j in range(1,8):
        t=j/7
        nxt=p.lerp(q,t)-Vector((0,sag*4*t*(1-t),0))
        rod(b,prv,nxt,r,"515448",4)
        prv=nxt

def signpost(b,x,z):
    rod(b,(x,0,z),(x,3.1,z),.05,"7c8b7f",7)
    box(b,x,2.61,z,1.61,.31,.064,"a4ad97")
    box(b,x,2.61,z,1.53,.255,.072,"456051")
    box(b,x,2.92,z,.068,.30,1.24,"adb39c")
    box(b,x,2.92,z,.074,.247,1.17,"456052")

def shed(b,x,z,w,d,c):
    box(b,x,1.03,z,w,2.06,d,c)
    roof(b,x,2.07,z,w+.38,d+.39,.70,"696b5f","z")
    box(b,x,.98,z+d/2+.04,w*.71,1.85,.10,"8a8070")
    for i in range(7):
        box(b,x,.18+i*.24,z+d/2+.098,w*.66,.022,.024,"6d6757")
    for xoff in [-.43,.43]:
        box(b,x+xoff*w,1,z+d/2+.04,.095,2.01,.12,"b0a68f")

grass=Mesh("DormantTurf")
# Four adjoining patches leave a real aperture through to the crawlspace.
for x1,x2,z1,z2 in [(-82,-3.68,-131.5,63.5),(-2.32,158,-131.5,63.5),
        (-3.68,-2.32,-131.5,-20.29),(-3.68,-2.32,-19.01,63.5)]:
    box(grass,(x1+x2)/2,-.20,(z1+z2)/2,x2-x1,.30,z2-z1,"7e805c")
# Dirt yards, bare seeded lawn and darker strips of well-trodden ground.
for x,z,w,d in [(-10,-3,13.3,14),(5,-3,13.7,14),(-11,-22,13,13),(5,-22,13,13)]:
    box(grass,x,-.04,z,w,.079,d,rng.choice(["86855e","89865f","83805b"]))
grass.finish()
road=Mesh("Survey - streets and verges")
for zz in [9,-32]:
    box(road,-1,-.017,zz,114,.045,5.88,"666a66")
    for s in (-1,1):
        box(road,-1,.037,zz+s*3.03,114,.116,.24,"aca793")
        box(road,-1,.026,zz+s*3.80,114,.092,1.42,"b9b39f")
        for i in range(-57,56,2):
            if abs(i-18)<3.3:continue
            box(road,i,.075,zz+s*3.80,.020,.009,1.40,"999782")
    for k in range(58):
        xx=rng.uniform(-60,60); zz2=zz+rng.uniform(-2.8,2.8)
        if abs(xx-18)<3:continue
        # Hairline cracks in the county's old asphalt.
        pts=[(xx,.012,zz2)]
        for j in range(rng.randint(2,4)):
            p=pts[-1]
            pts.append((p[0]+rng.uniform(.12,.50),.012,p[2]+rng.uniform(-.30,.30)))
        for p,q in zip(pts,pts[1:]):
            road.face([p,q,(q[0],.012,q[2]+.025),(p[0],.012,p[2]+.025)],"535953")
# East road ties both blocks together, including the sidewalk/curb interruptions at intersections.
box(road,18,.082,-11,5.9,.02,132,"666a65")
for xx in [14.29,21.71]:
    box(road,xx,.079,-11,1.41,.025,132,"b6b09b")
# Gravel shortcut.
box(road,0,-.008,-13,55,.064,3.14,"a19a7e")
for xx in [-24,-2.66,12]:
    if xx == -2.66:
        box(road,xx,.005,-5.66,1.33,.055,26.72,"a49b7d")
    else:
        box(road,xx,.005,-10,1.33,.055,35.4,"a49b7d")
for i in range(1250):
    xx=rng.uniform(-27,26);zz=rng.uniform(-14.54,-11.46)
    r=rng.uniform(.018,.10)
    road.face([(xx-r,.029,zz),(xx,.030,zz+r*.53),(xx+r*1.2,.029,zz+r*.1)],rng.choice(["b5ad90","8c876e","9b9276","b9b298"]))
# Fallen leaves drift into gutters and yard corners; mostly oak, maple, occasional birch.
for i in range(7900):
    xx=rng.uniform(-42,46); zz=rng.uniform(-48,21)
    # Keep the traffic lanes largely clear.
    if min(abs(zz-9),abs(zz+32),abs(xx-18))<2.6 and rng.random()<.93:continue
    if zz>13.7 or zz<-37 or xx>23:
        if rng.random()<.75:continue
    inside_sidewalk=min(abs(abs(zz-9)-3.8),abs(abs(zz+32)-3.8))<.74 or abs(abs(xx-18)-3.7)<.72
    y=.106 if inside_sidewalk or abs(xx-18)<3 else .036
    r=rng.uniform(.027,.12)
    col=rng.choice(["ac8856","8b7150","b39461","a77c51","a78452","777955"])
    road.face([(xx-r,y,zz),(xx-.2*r,y+.014,zz+r*.54),(xx+r*1.2,y,zz+r*.29),(xx+r*.22,y+.008,zz-r*.4)],col)
road.finish()

homes=Mesh("Elm and Oak - dwellings")
house(homes,-10,-2.72,6.85,6.42,"bec1a7","e2d8b9","706c56",1,1,True,True,"x")
house(homes,5,-2.72,7.08,6.42,"97a69b","e2d8bd","805c4b",1,2,True,True,"z")
house(homes,5,-23.25,7.00,6.62,"c8ae80","e0d3ae","555d50",-1,1,True,True,"z")
house(homes,-11,-23.1,6.90,6.94,"abb6ae","dacaad","786c58",-1,2,True,True,"x")
homes.finish()
surround=Mesh("Across the street and outer neighborhood")
for i,(x,z,w,d,wall,f,fac) in enumerate([
    (-26,-2,7.1,6.3,"a4a48b",2,1),(-25,-23.7,7.4,6,"b7a483",1,-1),
    (-38,-24,7,6.6,"a2aaa0",2,-1),(-39,-2,6.5,7.6,"bbae90",1,1),
    (-30,18,6.9,6,"b19c7d",2,-1),(-16,18,6.8,6.6,"a8b2a2",1,-1),
    (-2.1,19,7.3,6.8,"a4a6a2",2,-1),(10.2,19.1,6.9,7.6,"c8b49a",1,-1),
    (-27,-41,7.5,7,"a4afa2",1,1),(-13,-41,6.8,6.3,"b9a58b",2,1),
    (1,-40.2,7,6,"b2b69e",1,1),(11,-42.4,6.5,7.6,"a1adaa",2,1),
    (29,-24.0,7,7,"b5b399",2,-1),(30.8,19.2,6.7,7,"b2a683",2,-1),
    (44,18,7.3,6.4,"97a59c",1,-1),(43,-24,7.2,6.7,"b4aa91",1,-1)]):
    house(surround,x,z,w,d,wall,"d0c7a9",["686c5d","766a54","645e50"][i%3],fac,f,True,False,["x","z"][i%2])
surround.finish()

yards=Mesh("Porch, yard and alley furniture")
for x,z,s,c in [(-10,3.98,1,"547062"),(2.1,4.4,1,"9a927c"),(2.2,-28.4,-1,"6e786a"),(-13,-28.5,-1,"556457")]:
    mailbox(yards,x,z,c)
# 1207's low fence has a hinged section; low posts preserve sightline to the meter.
fence(yards,.8,4.48,7.13,4.48,1.01,"picket","afa791")
fence(yards,8.48,4.48,10.38,4.48,1.01,"picket","afa791")
fence(yards,.8,4.48,.8,-7.28,1.00,"picket","a09980")
fence(yards,10.38,4.48,10.38,-7.28,1.00,"picket","a59f86")
# Backyard fences, with a walkable grassy lane from the alley along each side.
for x1,x2 in [(-16.4,-11.5),(-9.8,-4.3),(.8,4.2),(5.75,10.4),(-16,-8)]:
    fence(yards,x1,-9.77,x2,-9.77,1.27,"board","897b60")
for xx in [-16.5,-4.1,.65,10.55]:
    fence(yards,xx,-9.8,xx,-6.8,1.14,"board","92836b")
fence(yards,-17.2,-16.35,-8,-16.35,1.27,"wire","889283")
fence(yards,.3,-16.0,6.6,-16.0,1.22,"board","8a7b60")
fence(yards,7.95,-16,10.4,-16,1.2,"board","8f8068")
for x,z,w,d in [(-16.4,-7.6,2.7,2.6),(8.9,-7.9,2.45,2.75),(-14.7,-18.2,2.7,2.4),(9.1,-18.5,2.8,2.6),(-25,-8,3,3),(-24,-18.9,3.4,3)]:
    shed(yards,x,z,w,d,rng.choice(["9b9880","a4a48c","938b76"]))
for x,z in [(-17,5.3),(10.8,4.4),(-15,-27.6),(-8.2,-8.1),(3.9,-28.4)]:
    size=rng.uniform(.5,.8)
    rock(yards,x,.28,z,size,.41,size*.8,"657253")
for x,z in [(-12,-8.9),(-11.36,-8.7),(6.3,-9.1),(-6.8,-17.35)]:
    rod(yards,(x,.03,z),(x,.84,z),.265,"6e776c",10,.31)
    rod(yards,(x,.81,z),(x,.87,z),.324,"697168",10)
    rod(yards,(x-.11,.89,z),(x+.11,.89,z),.026,"7c8274",5)
# An aluminum clothesline with the same towels all week.
for x in [-12,-7.6]:
    rod(yards,(x,.0,-18.55),(x,2.03,-18.55),.047,"818c83",6)
wire(yards,(-12,2.02,-18.55),(-7.6,2.02,-18.55),.09,.012)
for k in range(4):
    x=-11.65+k*.86
    col=["c5bdab","a09e84","ccbaa0","a6aca1"][k]
    yards.face([(x,1.94,-18.56),(x+.65,1.91,-18.56),(x+.62,1.21,-18.42),(x+.26,1.16,-18.49),(x+.04,1.18,-18.46)],col)
# Soft, flowerless late fall yard edges.
for k in range(780):
    x=rng.uniform(-37,38); z=rng.uniform(-36,15)
    if abs(z-9)<4.6 or abs(z+32)<4.65 or abs(x-18)<4.5 or abs(z+13)<1.57 or abs(x+2.67)<.71 or abs(x-12)<.71:continue
    if abs(x+3)<1.5 and -20.8<z<-14:continue
    col=rng.choice(["838456","92925e","a2915d","7a8157"])
    for j in range(3):
        xx=x+rng.uniform(-.12,.12);zz=z+rng.uniform(-.12,.12)
        yards.face([(xx-.016,.03,zz),(xx+.02,.03,zz),(xx+rng.uniform(-.06,.06),rng.uniform(.09,.27),zz+.05)],col)
# The lot grew wild where the foundation should be.
for i in range(48):
    x=rng.choice([-1,1])*rng.uniform(.92,2.44)-3.2; z=rng.uniform(-25.5,-15.0)
    if x<-4.7 and z<-19.1: continue
    hh=rng.uniform(.42,1.28)
    rock(yards,x,hh*.46,z,rng.uniform(.22,.57),hh*.55,rng.uniform(.23,.49),rng.choice(["73784e","797a4e","7e8255","8e784b"]))
    rod(yards,(x,.02,z),(x+.10,hh*1.22,z+.04),.025,"766548",5,.01)
    if i%3==0:rock(yards,x+.10,hh*1.23,z+.04,.058,.14,.059,"9e6548")

# The residents leave recognizable things on their stoops.
for x,z,s in [(-11.91,1.28,1),(5.28,-27.43,-1)]:
    col="8e8972" if s>0 else "687e70"
    for dx in [-.23,.23]:
        for dz in [-.20,.20]:
            rod(yards,(x+dx,.46,z+dz),(x+dx*.83,.89,z+dz*.75),.035,col,5)
        rod(yards,(x+dx,.83,z-.17*s),(x+dx,1.52,z-.31*s),.038,col,6)
        box(yards,x+dx,1.06,z,.069,.066,.48,col)
    for i in range(5):box(yards,x,.87,z+(i-2)*.083,.49,.051,.070,col)
    for i in range(4):box(yards,x,1.15+i*.088,z-(.24+i*.016)*s,.49,.061,.055,col)
for x,z,ss in [(-9.74,1.58,.175),(-9.44,1.56,.128),(-13.41,.90,.205)]:
    rock(yards,x,.46+ss*.89 if x>-12 else ss*.87,z,ss,ss*.90,ss*.94,"b6743b")
    yy=(.46 if x>-12 else 0)+ss*1.57
    rod(yards,(x,yy,z),(x-.022,yy+.084,z+.006),.027,"776f48",5,.016)
# A red tricycle beside the first reader's porch.
x,z=-12.88,1.58
for zz,xx,r in [(z-.27,x-.26,.11),(z+.27,x-.26,.11),(z,x+.29,.175)]:
    rod(yards,(xx,r+.03,zz-.029),(xx,r+.03,zz+.029),r,"50544a",12)
    rod(yards,(xx,r+.03,zz-.032),(xx,r+.03,zz+.032),r*.59,"8c8d79",9)
rod(yards,(x-.28,.14,z),(x+.17,.34,z),.035,"a34e3c",6)
rod(yards,(x+.29,.19,z),(x+.19,.62,z),.028,"969d8f",6)
rod(yards,(x+.19,.62,z-.17),(x+.19,.62,z+.17),.023,"747c6c",6)
box(yards,x-.18,.29,z,.23,.056,.16,"6b6050")
# Biscuit has an old army blanket in a cedar doghouse.
box(yards,2.15,.37,2.53,.94,.70,.95,"9e7957")
roof(yards,2.15,.73,2.53,1.1,1.13,.34,"79694f","z")
box(yards,2.15,.36,3.012,.46,.60,.019,"544d3d")
box(yards,2.15,.08,3.065,.43,.073,.32,"72795b")
rod(yards,(2.94,.04,2.91),(2.94,.165,2.91),.16,"93998c",11,.22)
rod(yards,(2.94,.167,2.91),(2.94,.169,2.91),.17,"607170",11)
# A split firewood stack and an axe-free bucking stand along the east back lot.
for i in range(4):
    for j in range(3-i//2):
        xx=9.85; zz=-8.99+i*.23
        rod(yards,(xx-.32,.14+j*.20,zz),(xx+.32,.14+j*.20,zz+.024),.112,"8c7050",7)
        rod(yards,(xx+.321,.14+j*.20,zz+.024),(xx+.330,.14+j*.20,zz+.024),.091,"b69c73",7)
yards.finish()

wagon=Mesh("FleetWagon",(-17,0,8.30))
car(wagon,-17,8.30,"bbbca1",True)
wagon.finish()
vehicles=Mesh("Parked vehicles")
car(vehicles,-22,-31.1,"7e8f8b")
car(vehicles,6.8,14.9,"965f4e")
car(vehicles,27.0,-29.4,"88867c")
vehicles.finish()
biscuit=Mesh("Biscuit",(6.4,.0,3.45))
dog_model(biscuit,6.4,3.45)
biscuit.finish()
gate=Mesh("LatchGate",(7.13,0,4.48))
fence(gate,7.13,4.48,8.43,4.48,.95,"picket","b6ab8e")
rod(gate,(7.21,.22,4.43),(8.38,.77,4.43),.035,"8a816a",4)
box(gate,8.34,.75,4.54,.22,.047,.041,"535a51")
gate.finish()

service=Mesh("Route equipment and poles")
for x,y,z,s,kind in [(-7.5,1.45,.71,1,"odo"),(7.8,1.45,.71,1,"dial"),(7.5,1.45,-26.79,-1,"dial")]:
    meter(service,x,y,z,s,kind)
for xx in [-46,-26,-5,13.2,35,55]:
    pole(service,xx,-11.10)
for aa,bb in zip([-46,-26,-5,13.2,35],[-26,-5,13.2,35,55]):
    for k in (-.93,.0,.93):
        wire(service,(aa+k,7.68,-11.10),(bb+k,7.68,-11.10),.52,.020)
for px,hx,hz,hy in [(-5,-10,-5.7,3.15),(13.2,8.1,-5.4,5.10),(-5,-8,-20.1,5.1),(13.2,7.9,-20.1,3.31),(-26,-23,-5.2,5.1)]:
    wire(service,(px,7.40,-11.10),(hx,hy,hz),.45,.019)
for xx in [-32,-14,13.0,32,51]:
    pole(service,xx,5.09,7.7)
for aa,bb in zip([-32,-14,13,32],[-14,13,32,51]):
    for k in (-.9,.9):
        wire(service,(aa+k,7.52,5.09),(bb+k,7.52,5.09),.50,.02)
for xx in [-14,13]:
    # Curved sodium-vapor luminaire over the roadside.
    rod(service,(xx,6.1,5.10),(xx+.15,6.92,6.44),.051,"838a7e",7)
    rod(service,(xx+.15,6.92,6.44),(xx+.23,6.99,7.21),.051,"838a7e",7)
    rock(service,xx+.23,6.91,7.26,.23,.13,.34,"8e9389")
    rock(service,xx+.23,6.83,7.28,.17,.082,.27,"ddbd80")
# Meter-post power drop disappears into sumac. The service head is there on both shifts.
rod(service,(-3,0,-16.61),(-3,3.5,-16.61),.133,"706044",6,.119)
rod(service,(-2.91,.31,-16.48),(-2.91,3.49,-16.48),.036,"818778",7)
wire(service,(-5,7.60,-11.10),(-3,3.49,-16.61),.64,.021)
signpost(service,13.81,4.76);signpost(service,13.80,-27.61)
# Lettering sits just proud of these painted property-number plaques.
for x,y,z,s in [(-10.82,2.46,2.09,1),(4.15,2.46,2.09,1),(4.16,2.46,-28.16,-1),(-11.83,2.46,-28.16,-1)]:
    box(service,x,y,z+.037*s,.81,.30,.085,"e2d6b9")
service.finish()
secret=Mesh("PoleRegister")
meter(secret,-3,1.48,-16.42,1,"dial")
secret.finish()
trap=Mesh("CellarLid",(-3,.12,-20.26))
for i in range(8):
    box(trap,-3+(i-3.5)*.166,.125,-19.65,.156,.125,1.22,tint("81704f",rng.uniform(.83,1.04)))
for z in [-19.97,-19.34]:
    box(trap,-3,.197,z,1.24,.04,.077,"686952")
for x in [-3.45,-2.56]:
    box(trap,x,.218,-20.11,.13,.05,.30,"666951")
box(trap,-3,.23,-19.12,.24,.049,.06,"4f5547")
trap.finish()
trapwell=Mesh("Under the cellar lid")
# Rough-stone foundation, buried service conduit and the cut faces of floor joists.
for level in range(10):
    for side in [-1,1]:
        x=-3+side*.69
        z=-19.65+side*.655
        box(trapwell,x,-.12-.19*level,-19.65,.09,.19,1.35,tint("8d8875",1-.05*level))
        box(trapwell,-3,-.12-.19*level,z,1.41,.19,.08,tint("8f876f",1-.05*level))
        for j in range(2):
            box(trapwell,x-side*.048,-.13-.19*level,-20.09+.45*j+(level%2)*.17,
                .01,.16,.015,"645f51")
for x in [-3.66,-2.34]:box(trapwell,x,.055,-19.65,.09,.13,1.30,"897a60")
for z in [-20.29,-19.01]:box(trapwell,-3,.055,z,1.4,.13,.09,"897a60")
box(trapwell,-3,-2.0,-19.65,1.36,.18,1.31,"272f2a")
rod(trapwell,(-3.57,-1.76,-20.08),(-3.57,-.12,-20.08),.027,"91988b",7)
trapwell.finish()

store=Mesh("Kroll's grocery - closed for the season")
box(store,28,1.93,-2.20,8.90,3.86,7.52,"9c7159")
for k in range(19):
    y=.13+k*.202
    box(store,28,y,1.568,8.90,.018,.036,"b29178")
    box(store,23.54,y,-2.20,.036,.018,7.52,"ad8b72")
    for j in range(13):
        x=23.63+(j+.5*(k%2))*.67
        box(store,x,y+.093,1.568,.019,.169,.034,"b08b71")
box(store,28,3.94,-2.20,9.07,.20,7.69,"827c68")
box(store,28,3.98,1.62,9.00,.27,.22,"676f5d")
box(store,28,3.33,1.65,8.69,.68,.23,"d0bd94")
box(store,28,2.86,1.77,8.93,.12,.38,"535e54")
for x in [25.37,30.63]:
    box(store,x,1.63,1.62,3.02,1.62,.16,"dacaab")
    box(store,x,1.64,1.73,2.85,1.47,.09,"6c7871")
    box(store,x,1.83,1.80,2.83,1.02,.03,"8c8d75")
    for dx in [-.63,.63]:box(store,x+dx,1.62,1.82,.062,1.48,.055,"b4ae94")
    box(store,x,.73,1.75,3.16,.13,.30,"726f5a")
box(store,28,1.33,1.68,1.24,2.56,.20,"b9b198")
box(store,28,1.28,1.81,1.07,2.40,.08,"59685d")
box(store,28,1.73,1.87,.83,1.08,.048,"8c9a88")
store.finish()


wet=Mesh("OvernightRain")
for x,z,rx,rz in [(-8.6,-13.37,1.24,.32),(-3.59,-12.52,.70,.24),(4.35,-13.72,1.03,.26),
        (9.13,-12.58,.81,.31),(-18.44,-13.35,1.24,.22),(11.87,-7.92,.32,.69),(-2.52,-4.91,.24,.55),
        (-15.22,6.32,1.17,.29),(-3.25,11.68,.85,.18),(8.15,-29.33,1.19,.17)]:
    polygon=[]
    for i in range(15):
        angle=math.tau*i/15
        r=rng.uniform(.82,1.12)
        polygon.append((x+rx*r*math.cos(angle),.044,z+rz*r*math.sin(angle)))
    wet.face(polygon[::-1],"8e9995")
    for j in range(3):
        xx=x+rx*rng.uniform(-.38,.38); zz=z+rz*rng.uniform(-.45,.45)
        wet.face([(xx-rx*.19,.046,zz),(xx+rx*.11,.0461,zz+.015),(xx+rx*.23,.046,zz+.032),(xx-rx*.08,.046,zz+.023)],"a9b0a5")
wet.finish()

landmarks=Mesh("The Ashby tank, elevator, rail spur and outbuildings")
# The old municipal water tank anchors the sky beyond Oak.
tx,tz=-29,-47
for k in range(4):
    a=math.pi*.25+k*math.pi*.5
    fx,fz=tx+math.cos(a)*1.94,tz+math.sin(a)*1.94
    ex,ez=tx+math.cos(a)*1.22,tz+math.sin(a)*1.22
    rod(landmarks,(fx,.1,fz),(ex,10.32,ez),.12,"9d9f91",7)
    a2=a+math.pi*.5
    for off in [0,3.65,7.1]:
        rod(landmarks,(tx+math.cos(a)*1.62,off+.70,tz+math.sin(a)*1.62),(tx+math.cos(a2)*1.53,off+3.40,tz+math.sin(a2)*1.53),.045,"879180",5)
rod(landmarks,(tx,9.8,tz),(tx,11.25,tz),.43,"a5aca0",18,2.36)
rod(landmarks,(tx,11.24,tz),(tx,14.17,tz),2.36,"b8bdac",24)
for yy in [11.3,12.0,13.55,14.13]:
    rod(landmarks,(tx,yy,tz),(tx,yy+.064,tz),2.42,"929e91",24)
rod(landmarks,(tx,14.15,tz),(tx,15.07,tz),2.48,"969d8f",24,.17)
rod(landmarks,(tx,14.93,tz),(tx,15.24,tz),.16,"8c988b",8)
# Rough concrete grain elevator and two galvanized bins.
box(landmarks,-43,4.1,-42,5.0,8.20,5.2,"a1a28f")
box(landmarks,-43,9.02,-42,3.3,1.7,4.6,"999d90")
roof(landmarks,-43,9.90,-42,3.7,4.99,1.04,"747f73","z")
for xx in [-49,-54.75]:
    rod(landmarks,(xx,0,-42),(xx,5.8,-42),2.49,"9da496",20)
    rod(landmarks,(xx,5.8,-42),(xx,7.04,-42),2.57,"899386",20,.19)
    for i in range(7):rod(landmarks,(xx,.79+i*.70,-42),(xx,.83+i*.70,-42),2.52,"899587",20)
for z in [-52.6,-51.15]:
    box(landmarks,0,.18,z,139,.13,.096,"6f6957")
for x in range(-60,60):box(landmarks,x,.08,-51.87,.23,.14,2.18,"716a55")
for xx in [-36,36]:
    box(landmarks,xx,.99,-49.4,.70,1.90,.73,"838c7e")
    box(landmarks,xx,1.99,-49.4,.83,.13,.83,"717b6e")
landmarks.finish()
# Tree groups break up rooflines, but do not cover a meter or intersect the principal walking paths.
trees=Mesh("Street trees - maple, larch and spruce")
for x,z,h,ever,aut in [
    (-17.7,2.43,7.35,0,1),(-3.74,2.65,6.6,0,0),(11.42,2.05,7.7,0,1),
    (-13.7,-6.4,6.72,1,0),(-4.9,-8.1,6.68,0,1),(1.34,-8,6.85,0,0),
    (11.1,-10,6.67,1,0),(-18.7,-8.4,7.4,0,0),(-20,-18,7.5,1,0),
    (-7.0,-17.8,6.1,0,0),(-.31,-24.45,4.9,0,0),(-.34,-27.6,6.5,0,1),
    (-17.1,-27.1,8.3,0,1),(11.4,-26.96,6.9,0,0),(-2,-38.24,6.8,1,0),
    (-18.7,-37.5,9.4,0,1),(-35.0,-37.7,8.2,1,0),(23.45,-29.5,7.6,0,1),
    (24.0,4.05,8.2,0,0),(-7.4,15.28,7.9,0,1),(2.56,15.50,7.48,0,0),
    (11.47,14.85,7.77,0,1),(34.72,3.09,8.3,0,1),(-34.8,3.08,7.8,1,0),
    (-31,-27.41,7.4,0,1),(32.39,-18.11,8.4,1,0),(-40.3,15.1,6.7,0,1)]:
    tree(trees,x,z,h,ever,aut)
trees.finish()
back=Mesh("Ravine and distant treeline")
for i in range(200):
    side=i%4
    if side in (0,1):
        x=rng.uniform(-65,142); z=rng.uniform(-124,-101) if side==0 else rng.uniform(36,61)
    else:
        z=rng.uniform(-102,36);x=rng.uniform(-80,-59) if side==2 else rng.uniform(134,158)
    tree(back,x,z,rng.uniform(4.5,10.6),True,False)
for k in range(14):
    x=-59+k*.43;z=-6-k*1.7
    rock(back,x,.50,z,3.3,1.0,3.9,"74785c")
back.finish()

# Build the additional service districts with the same authored model kit.
import runpy
runpy.run_path(str(ROOT / "art/town/build_districts.py"), init_globals=globals())

# Keep the source useful in Blender: all meshes are named and one material carries
# the vertex-painted palette. The game receives only glTF mesh data.
scene.render.engine="BLENDER_EEVEE"
scene.world = bpy.data.worlds.new("November overcast")
scene.world.color=(.60,.64,.61)
for area in bpy.context.screen.areas:
    if area.type=="VIEW_3D":
        area.spaces.active.shading.color_type="VERTEX"
        area.spaces.active.region_3d.view_distance=48
        area.spaces.active.region_3d.view_location=(0,11,0)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"art"/"town"/"Ashby.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/"assets"/"models"/"town_ashby.glb"),export_format="GLB",export_yup=True,export_cameras=False,export_lights=False,export_animations=False,export_texcoords=False,export_normals=True,export_vertex_color="MATERIAL")
