"""Clearance from the finished public footway, including the full curb returns."""
from mathutils.bvhtree import BVHTree

# Interior edges occur twice in the ruled street triangulation. The remaining
# edges bound the walk, oriented away from the triangle on their public side.
points = street_mesh["positions"]
public_triangles = [tri for tri, parents in zip(street_mesh["triangles"],street_mesh["sources"]) if parents]
edges = {}
for triangle in public_triangles:
    for i in range(3):
        a,b,c = triangle[i],triangle[(i+1)%3],triangle[(i+2)%3]
        edge = tuple(sorted((a,b)))
        if edge in edges:
            del edges[edge]
        else:
            edges[edge] = c

public_ground = BVHTree.FromPolygons([(p.x,0,p.y) for p in points],public_triangles,all_triangles=True)
uprights, quads, outward_normals = [], [], []
for (a,b),c in edges.items():
    p,q = points[a],points[b]
    first = len(uprights)
    uprights.extend([(p.x,-1,p.y),(q.x,-1,q.y),(q.x,1,q.y),(p.x,1,p.y)])
    quads.append(tuple(range(first,first+4)))
    normal = Vector((q.y-p.y,0,p.x-q.x)).normalized()
    toward_public = Vector((points[c].x-p.x,0,points[c].y-p.y))
    outward_normals.append(-normal if toward_public.dot(normal)>0 else normal)
verges = BVHTree.FromPolygons(uprights,quads)


def public_edge(x, z):
    """Signed metres to public paving (positive on the lawn) and nearest edge point."""
    spot = Vector((x,0,z))
    nearest,_,_,distance = verges.find_nearest(spot)
    on_road = public_ground.ray_cast(spot+Vector((0,1,0)), Vector((0,-1,0)),2)[0]
    return (-distance if on_road is not None else distance), nearest


def verge_point(x, z, clearance):
    """Keep the entire requested footprint on the lawn side of the sidewalk."""
    original = Vector((x,0,z))
    spot = original.copy()
    for _ in range(6):
        distance, edge = public_edge(spot.x,spot.z)
        if distance >= clearance:
            return spot.x,spot.z
        away = (spot-edge) if distance>0 else (edge-spot)
        if away.length_squared < 1e-9:
            _,_,index,_ = verges.find_nearest(spot)
            away = outward_normals[index]
        spot = edge+away.normalized()*(clearance+.028)
    raise ValueError("No public verge clearance at %s (%.2f m)" % (tuple(original),clearance))
