"""Cedar and Willow form the two inhabited blocks beyond the original west verges."""
from mathutils import Matrix

streets = json.loads((ROOT / "data/streets.json").read_text())

class FacingStreet:
    """Let the standard house and its numbered plate share a frontage direction."""
    def __init__(self, builder, x, z, facing):
        self.builder = builder
        self.position = Vector((x,0,z))
        self.front = Vector((facing[0],0,facing[1]))
        self.right = Vector((self.front.z,0,-self.front.x))

    def point(self, px, py, pz):
        return self.position + self.right*px + Vector((0,py,0)) + self.front*pz

    def face(self, points, color):
        self.builder.face([self.point(*p) for p in points],color)


# Odd on the west, even on the east, climbing south from Oak to Elm.
# The frontages on the older Elm and Oak streets continue their original sequence.
west_lots = [
    ("Cedar",100,-43.4,-13.6,(-1,0),6.2,5.55,1,True),
    ("Cedar",104,-45.6,-3.5,(-1,0),5.8,4.6,1,False),
    ("Cedar",101,-62.6,-23.8,(1,0),6.0,5.5,1,True),
    ("Cedar",103,-65.6,-14.0,(1,0),6.6,5.6,2,True),
    ("Cedar",105,-64.2,-4.6,(1,0),7.0,5.6,1,True),
    ("Willow",202,-69.6,-23.1,(-1,0),5.5,4.9,1,False),
    ("Willow",204,-69.5,2.4,(-1,0),5.45,4.95,1,True),
    ("Willow",201,-89.8,-25.7,(1,0),6.2,5.5,1,False),
    ("Willow",203,-88.7,-16.0,(1,0),6.60,5.2,2,True),
    ("Willow",205,-90.1,-5.5,(1,0),6.1,5.5,1,True),
    ("Willow",207,-89.0,4.1,(1,0),7.0,5.1,1,True),
    ("Elm",1194,-63.0,20.6,(0,-1),7.2,5.9,1,True),
    ("Elm",1190,-75.1,22.8,(0,-1),6.5,6.0,2,True),
    ("Oak",1132,-62.4,-42.4,(0,1),6.8,5.8,1,True),
    ("Oak",1136,-74.6,-44.8,(0,1),7.1,5.4,2,False),
]
walls = ["a7ad94","b49b82","a6aaa5","b7aa92","9fa69b","b89b80","a09d8a"]


def build_street_lot(homes, garden, lot, index):
    street,number,x,z,facing,w,d,floors,porch = lot
    frontage = FacingStreet(homes,x,z,facing)
    existing = set(scene.objects)
    house(frontage,0,0,w,d,walls[index%len(walls)],"d5cbb3",roof_paint[index%5],
          1,floors,porch,False,"z" if index%3==0 else "x",address=(number,street))
    facing_angle = math.atan2(facing[0],facing[1])
    for plate in set(scene.objects)-existing:
        # house() places its address survey marker in the same local coordinates as the sign.
        plate.location = Matrix.Rotation(facing_angle,3,"Z") @ plate.location + Vector(to_blender((x,0,z)))
        plate.rotation_euler.z += facing_angle
    crosswise = facing[0] != 0
    def lot_solid(suffix,px,py,pz,width,height,depth):
        wx,wy,wz = frontage.point(px,py,pz)
        obstacle(street+str(number)+suffix,wx,wy,wz,depth if crosswise else width,height,
                 width if crosswise else depth)
    lot_solid("Home",0,2,0,w+.06,4,d+.06)
    if porch:
        lot_solid("Porch",-w*.12,.23,d*.5+.71,2.25,.46,1.40)
    furn = FacingStreet(garden,x,z,facing)
    # Walk each individual path all the way to the public footway.
    door = furn.point(-w*.12,0,0)
    segments = []
    for road in streets:
        if street not in (road["name"], road["name"].rsplit(" ",1)[0]):
            continue
        for a,b in zip(road["points"],road["points"][1:]):
            va,vb = Vector((a[0],0,a[1])),Vector((b[0],0,b[1]))
            along = vb-va
            on_road = va+along*max(0,min(1,(door-va).dot(along)/along.length_squared))
            segments.append(((on_road-door).length,on_road,road["width"]))
    _, centerline, width = min(segments,key=lambda item:item[0])
    outward = (door-centerline).normalized()
    walk_end = centerline + outward*(width*.5+1.46)
    boundary = (walk_end-door).dot(furn.front)
    if index%3==1:
        # A simple garden trellis with clipped vines on the side of the cottage.
        for u in [-w*.52,-w*.36]:
            box(furn,u,.56,d*.5+.61,.072,1.12,.072,"887a61")
        for y in [.29,.58,.86]:
            box(furn,-w*.44,y,d*.5+.61,w*.18,.043,.049,"99896c")
    for j in range(3):
        rock(furn,w*.36-j*.32,.20+j*.045,d*.5+.39,.34,.27,.28,
             ["667458","73805f","6b765b"][j])
    if boundary>d*.5+2:
        mailbox(furn,w*.41,boundary-.50,["757b69","7d6855","65766b"][index%3])


west_houses = Mesh("Cedar and Willow homes")
garden = Mesh("West Ashby gardens and fences")
for i,lot in enumerate(west_lots):
    build_street_lot(west_houses,garden,lot,i)
west_houses.finish()

# Woodlot fences across the backs of the west-facing block have a real rail
# at the playable edge. The road loops back around well before reaching it.
for i in range(36):
    x = -93.8
    a = -49 + i*2.45
    z = a+2.45
    box(garden,x,.57,a,.18,1.24,.19,"786d56")
    for h in [.41,.89]:
        rod(garden,(x,h,a),(x,h+.06*math.sin(i),z),.084,"8c7c5e",4)
obstacle("WestWoodlotFence",-93.8,.57,-4.9,.19,1.24,88.2)
for along,x,z,cross in [("Elm St",-48.4,4.3,"Cedar St"),("Oak St",-75.15,-28.45,"Willow St")]:
    intersection_sign(garden,x,z,along,cross)

# Small, irregular stands sit at the ends of the long Elm and Oak views.
for i,(x,z,h,ever) in enumerate([
        (-73.65,-2.6,6.8,True),(-83.9,12.9,8.4,False),(-82.5,17.6,6.4,True),
        (-85.7,-36.8,8.5,True),(-82.9,-39,7.4,True),(-82.3,-43.7,6.5,False),
        (-49.1,-12.3,5.7,False),(-72.0,-13.3,4.8,True),(-59.7,2.5,5.9,False),
        (-68.9,23.7,6,True),(-67.3,-42.1,6.1,True)]):
    yard_tree(garden,x,z,h,ever,not ever and i%2==1)
garden.finish()

ridge = Mesh("Western wooded rise")
woods_rng = random.Random(9472)
# Adjacent slopes share their crest heights, so there is no daylight between them.
crests = [2.25+.90*math.sin(i*.54)+woods_rng.uniform(-.20,.20) for i in range(29)]
for i,(depth,next_depth) in enumerate(zip(crests,crests[1:])):
    z = -61+i*4.0
    ridge.face([(-94.9,-.06,z),(-94.9,-.06,z+4),(-100.5,next_depth,z+4),
                (-100.5,depth,z)],"817f60")
    ridge.face([(-100.5,depth,z),(-100.5,next_depth,z+4),(-108,-.06,z+4),(-108,-.06,z)],"74785c")
    for fraction in (.36,1.0):
        along = woods_rng.uniform(.12,.86)
        crest_height = depth+(next_depth-depth)*along
        slope = FacingStreet(ridge,-94.9-5.6*fraction,z+4*along,(0,1))
        slope.position.y = -.06+(crest_height+.06)*fraction-.035
        tree(slope,0,0,woods_rng.uniform(4.8,8.5),True)
ridge.finish()
