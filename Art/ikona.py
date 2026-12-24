# Renders the Vireo icon.  blender -b -P Art/ikona.py -- Art
import bpy, bmesh, math, sys
from mathutils import Vector, noise

out = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def rgb(h):
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f((h >> 16 & 255) / 255), f((h >> 8 & 255) / 255), f((h & 255) / 255), 1)

def material(color, rough=0.5, coat=0.0, painted=False):
    m = bpy.data.materials.new("m"); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = rgb(color)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat
    if painted:
        a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = "c"
        nt.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m

def link(me, name="o"):
    ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob)
    return ob

def ball(center, size, rot=0.0, mat=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1)
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    ob = link(me); ob.location = center; ob.scale = size; ob.rotation_euler = (0, math.radians(-rot), 0)
    if mat: me.materials.append(mat)
    return ob

def apply(ob):
    deps = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(deps), depsgraph=deps)
    ob.modifiers.clear(); ob.data = me
    for p in me.polygons: p.use_smooth = True

def blend(parts, voxel=0.028, smooth=18):
    """Joins overlapping balls into one soft surface."""
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = parts[0]
    r = ob.modifiers.new("r", 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = voxel
    s = ob.modifiers.new("s", 'SMOOTH'); s.iterations = smooth; s.factor = 0.7
    apply(ob)
    return ob

def paint(ob, fn):
    attr = ob.data.color_attributes.new("c", 'FLOAT_COLOR', 'POINT')
    for i, v in enumerate(ob.data.vertices):
        p = ob.matrix_world @ v.co
        attr.data[i].color = fn(p)

def mix(a, b, t):
    t = min(max(t, 0), 1); t = t * t * (3 - 2 * t)
    return tuple(x + (y - x) * t for x, y in zip(a, b))

def tube(points, radii, mat, sides=24):
    verts, faces = [], []
    pts = [Vector(p) for p in points]
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = d.orthogonal().normalized() if abs(d.y) > 0.9 else d.cross(Vector((0, 1, 0))).normalized()
        w = d.cross(u)
        verts += [p + (u * math.cos(a) + w * math.sin(a)) * radii[i]
                  for a in (2 * math.pi * k / sides for k in range(sides))]
    for j in range(len(pts) - 1):
        for k in range(sides):
            a, b = j * sides + k, j * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces += [tuple(range(sides - 1, -1, -1)), tuple(range((len(pts) - 1) * sides, len(pts) * sides))]
    me = bpy.data.meshes.new("t"); me.from_pydata(verts, [], faces)
    for p in me.polygons: p.use_smooth = len(p.vertices) == 4
    me.materials.append(mat)
    return link(me)

# Bird faces right; camera looks along +Y, so smaller y is nearer.
feathers = material(0xFFFFFF, rough=0.68, painted=True)
body = blend([ball((-0.15, 0, -0.10), (1.22, 0.86, 0.90), 28),
              ball((0.55, 0, 0.55), (0.74, 0.66, 0.74)),
              ball((0.86, 0, 0.90), (0.66, 0.60, 0.62)),
              ball((-0.95, 0, -0.55), (0.62, 0.42, 0.36), 34)])
body.data.materials.clear(); body.data.materials.append(feathers)

olive, crown, belly, flank = rgb(0x7E9426), rgb(0x66756B), rgb(0xF3F0E0), rgb(0xE8C62E)
EYE = Vector((1.06, -0.55, 0.98))

def plumage(p):
    n = noise.noise(p * 7) * 0.07
    c = olive
    c = mix(c, crown, (p.z - 0.98 + n) / 0.3)
    line = 0.62 * (p.x - 0.7) + 0.42                      # border between back and belly
    under = mix(belly, flank, 1 - abs(p.z - line + 0.42 + n) / 0.42)
    c = mix(c, under, (line - p.z + n) / 0.16 + 0.5)
    # white "spectacles": ring around the eye and a stripe to the beak
    d = math.hypot(p.x - EYE.x, p.z - EYE.z)
    seg = max(0, min(1, (p.x - EYE.x) / 0.42))
    stripe = abs(p.z - (EYE.z + 0.04 * seg))
    if p.y < -0.1 or p.x > 1.2:
        ring = 1 - (d - 0.215) / 0.04
        if p.x > EYE.x: ring = max(ring, 1 - (stripe - 0.075) / 0.04)
        c = mix(c, belly, ring)
    return c
paint(body, plumage)

# wing: flat teardrop with two pale bars
wing = blend([ball((-0.22, -0.80, -0.02), (0.72, 0.15, 0.46), 20),
              ball((-0.78, -0.72, -0.32), (0.66, 0.11, 0.24), 30),
              ball((-1.30, -0.55, -0.66), (0.46, 0.07, 0.11), 34)], voxel=0.018, smooth=8)
wing.data.materials.clear(); wing.data.materials.append(feathers)
dark, pale = rgb(0x39461F), rgb(0xEDEBC9)

def wingpaint(p):
    u = (p.x + 0.22) * 0.87 + (p.z + 0.02) * 0.5           # along the wing
    w = -(p.x + 0.22) * 0.5 + (p.z + 0.02) * 0.87          # across it
    c = mix(rgb(0x71852A), dark, (-u - 0.35) / 0.4)
    for at in (0.02, -0.36):
        if w < 0.2: c = mix(c, pale, 1 - (abs(u - at + w * 0.35) - 0.045) / 0.025)
    if u < -0.5: c = mix(c, rgb(0x93A23C), math.sin(w * 46) * 1.6 - 0.6)
    return c
paint(wing, wingpaint)

tailmat, tailedge = material(0x48561F, rough=0.6), material(0x6F8230, rough=0.6)
for i, (dz, mat) in enumerate(((0.10, tailedge), (-0.03, tailmat), (-0.16, tailedge))):
    f = ball((-1.72, -0.06 * i + 0.06, -0.90 + dz), (0.72, 0.09, 0.10), 30 - i * 5, mat)

beaktop, beaklow = material(0x3B3F45, rough=0.32, coat=0.4), material(0xA8ABA8, rough=0.35, coat=0.3)
tube([(1.40, 0, 0.93), (1.62, 0, 0.94), (1.84, 0, 0.90), (1.98, 0, 0.83), (2.02, 0, 0.77)],
     [0.17, 0.12, 0.07, 0.035, 0.006], beaktop)
tube([(1.38, 0, 0.82), (1.62, 0, 0.82), (1.90, 0, 0.80)], [0.11, 0.07, 0.008], beaklow)

iris, pupil = material(0x6B2A12, rough=0.06, coat=1), material(0x050403, rough=0.03, coat=1)
ball((EYE.x, -0.53, EYE.z), (0.155, 0.10, 0.155), mat=iris)
ball((EYE.x + 0.01, -0.615, EYE.z), (0.098, 0.04, 0.098), mat=pupil)
ball((EYE.x + 0.052, -0.665, EYE.z + 0.052), (0.028, 0.014, 0.028), mat=material(0xFFFFFF, rough=0.1))

leg = material(0x5D6670, rough=0.45)
for x, y in ((-0.20, -0.42), (0.34, -0.30)):
    tube([(x + 0.02, y, -0.80), (x - 0.04, y, -1.14), (x + 0.06, y, -1.40)], [0.075, 0.055, 0.055], leg)
    for dx, dy in ((0.26, -0.20), (0.30, 0.02), (-0.24, -0.12)):
        tube([(x + 0.06, y, -1.40), (x + 0.06 + dx * 0.6, y + dy, -1.40),
              (x + 0.06 + dx, y + dy * 1.2, -1.56)], [0.05, 0.042, 0.008], leg)

wood = material(0x6E4527, rough=0.75)
tube([(-1.75, -0.25, -1.66), (-0.9, -0.32, -1.53), (0.1, -0.34, -1.54), (1.1, -0.30, -1.46), (1.95, -0.2, -1.30)],
     [0.15, 0.15, 0.135, 0.11, 0.075], wood)
tube([(1.05, -0.30, -1.46), (1.35, -0.34, -1.26), (1.50, -0.36, -1.08)], [0.055, 0.04, 0.022], wood)
leafmat = material(0x5E8C2A, rough=0.45, coat=0.2)
ball((1.66, -0.37, -0.93), (0.25, 0.035, 0.12), 48, leafmat)

subjects = list(scene.collection.objects)

def superellipse(half, n=256, k=5.0):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
        pts.append((half * math.copysign(abs(c) ** (2 / k), c), half * math.copysign(abs(s) ** (2 / k), s)))
    return pts
pts = superellipse(2.62); n = len(pts)
verts = [(x, 1.25, z) for x, z in pts] + [(x, 1.5, z) for x, z in pts]
faces = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
me = bpy.data.meshes.new("plate"); me.from_pydata(verts, [], faces)
me.materials.append(material(0xF1EBDA, rough=0.85))
plate = link(me)

cam = bpy.data.cameras.new("cam"); cam.type = 'ORTHO'
camo = link(cam); scene.camera = camo
camo.location = (0, -10, 0); camo.rotation_euler = (math.radians(90), 0, 0)

def area(loc, power, size, color=(1, 1, 1)):
    l = bpy.data.lights.new("a", 'AREA'); l.energy = power; l.size = size; l.color = color
    o = link(l); o.location = loc
    o.rotation_euler = (-Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
area((-4, -5, 4.5), 420, 3)
area((5, -4, 0.5), 110, 4, (0.85, 0.9, 1))
area((1, 1, 5), 220, 2, (1, 0.95, 0.8))
w = bpy.data.worlds.new("w"); scene.world = w; w.use_nodes = True
bg = w.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.7, 0.72, 0.75, 1); bg.inputs["Strength"].default_value = 0.5

scene.render.engine = 'CYCLES'; scene.cycles.samples = 128; scene.cycles.use_denoising = True
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = 1024
scene.view_settings.view_transform = 'Standard'

# app icon (with plate), then the bare bird for use inside the app
cam.ortho_scale = 6.15
scene.render.filepath = out + "/Icon.png"
bpy.ops.render.render(write_still=True)
bpy.data.objects.remove(plate)
cam.ortho_scale = 4.3; camo.location = (0.05, -10, -0.1)
scene.render.filepath = out + "/Logo.png"
bpy.ops.render.render(write_still=True)
