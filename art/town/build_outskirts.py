"""Residential frontages on the far sides of the route and its connecting lanes."""

blocks = {
    "Garden Street": [
        ("Garden", 602,-37,46,(0,-1),6.6,6.9,1,True),
        ("Garden", 606,-22,51,(0,-1),7.4,6.2,2,True),
        ("Garden", 610,-7,46,(0,-1),6.4,6.8,1,False),
        ("Garden", 614,8,52,(0,-1),7.8,6.9,2,True),
        ("Garden", 618,28,47,(0,-1),6.6,6.3,1,True),
        ("Garden", 622,43,49,(0,-1),7.1,6.4,1,False),
        ("Garden", 626,62,52,(0,-1),7.8,7.3,2,True),
        ("Garden", 630,78,47,(0,-1),6.4,6.2,1,True),
        ("Garden", 634,96,49,(0,-1),7.3,6.0,2,False),
        ("Garden", 638,113,44,(0,-1),7.0,7.1,1,True),
        ("Garden", 607,-13,27.3,(0,1),6.0,5.8,1,False),
        ("Garden", 613,3,27.2,(0,1),6.3,5.1,1,True),
        ("Garden", 621,32.5,27,(0,1),6.5,5.7,1,False),
    ],
    "Railway and Pine": [
        ("Pine",401,66,20,(0,-1),6.6,6.0,1,True),
        ("Pine",405,79,25,(0,-1),7.1,7.6,2,True),
        ("Pine",409,94,19,(0,-1),6.8,6.4,1,False),
        ("Pine",413,107,22,(0,-1),6.5,6.2,1,True),
        ("Railway Ave",702,139,-23,(-1,0),6.1,6.8,1,True),
        ("Railway Ave",706,136,-10,(-1,0),6.7,6.1,2,False),
        ("Railway Ave",710,141,4,(-1,0),7.1,6.6,1,True),
        ("Railway Ave",714,137,17,(-1,0),6.4,6.3,1,True),
    ],
    "Oak railway cottages": [
        ("Oak",1110,27.6,-43,(0,1),6.5,6.4,1,True),
        ("Oak",1106,40,-45,(0,1),7.1,6.3,2,True),
        ("Oak",1102,55,-42.5,(0,1),6.5,5.8,1,False),
    ],
    "Birch and Foundry": [
        ("Birch",318,-32,-104,(0,1),7.5,6.4,1,True),
        ("Birch",314,-19,-101,(0,1),6.5,5.5,1,False),
        ("Birch",310,-5,-106,(0,1),6.8,6.1,2,True),
        ("Birch",302,10,-103,(0,1),7.3,6.3,1,True),
        ("Foundry Rd",802,47,-83,(-1,0),6.9,6.1,1,True),
        ("Foundry Rd",806,53,-70,(-1,0),7.0,7.2,2,True),
        ("Foundry Rd",801,28,-73,(1,0),6.4,6.1,1,False),
    ],
}
for block, lots in blocks.items():
    homes = Mesh(block + " homes")
    yard = Mesh(block + " gardens")
    for i, lot in enumerate(lots):
        build_street_lot(homes, yard, lot, i)
    homes.finish()
    yard.finish()

# At the outside of town the backyards meet fenced pasture and the rail woodlot.
# Staggered stands behind the rails break up the horizon from either direction.
margins = Mesh("Pasture, hedgerows and railway boundary")
edge_rng = random.Random(1939)
for name, a, b in [
    ("Pasture", (-94,58.9), (148,58.9)),
    ("NorthWoodlot", (-94,-118.9), (148,-118.9)),
    ("Railway", (147.9,-119), (147.9,59)),
    ("WestPasture", (-93.8,39), (-93.8,59)),
    ("WestRailway", (-93.8,-119), (-93.8,-49)),
]:
    p, q = Vector(a), Vector(b)
    cross = Vector((0,1)) if name=="Pasture" else (Vector((1,0)) if name=="Railway" else
            Vector((-1,0)) if name.startswith("West") else Vector((0,-1)))
    sections = math.ceil((q-p).length / 3.1)
    for i in range(sections+1):
        pos = p.lerp(q, i/sections)
        box(margins,pos.x,.59,pos.y,.16,1.32,.16,"83745d")
        if i < sections:
            nxt = p.lerp(q,(i+1)/sections)
            for h in (.40,.90):
                rod(margins,(pos.x,h,pos.y),(nxt.x,h,nxt.y),.05,"8c7f69",4)
        if i%4 in (0,1) and not name.startswith("West"):
            bush = pos + cross*edge_rng.uniform(1.6,3.9)
            tree(margins,bush.x,bush.y,edge_rng.uniform(3.0,6.8),i%3!=0)
    mid = (p+q)/2
    obstacle(name+"Rails", mid.x,.59,mid.y,max(.16,abs(q.x-p.x)),1.32,max(.16,abs(q.y-p.y)))
margins.finish()
