"""Crea los 64 animales en Blender y los exporta a export/fbx/<Id>.fbx (una malla por grupo animado, con color por vértice).
Con Blender:   blender -b -P exportar_fbx.py
Sin Blender:   pip install bpy && python3 exportar_fbx.py [desde] [hasta]"""
import math, os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import bpy  # antes que bmesh
import bmesh
from mathutils import Euler, Matrix, Vector
import biomas_1_4, biomas_5_8, dsl, poderes  # noqa: E401,F401
SAL = os.path.join(AQUI, "..", "export", "fbx")
os.makedirs(SAL, exist_ok=True)
# Roblox (X, Y arriba, mira a -Z) -> Blender (X, Z arriba, mira a +Y)
M = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def rgb(h):
    h = h.lstrip("#")
    h = "".join(c * 2 for c in h) if len(h) == 3 else h
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1,)


def animal(a):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = bpy.data.materials.new("Plastico")
    e, grupos = dsl.ESCALA[a.biome], {}
    for p in a.parts:
        grupos.setdefault(p["g"], []).append(p)
    raiz = bpy.data.objects.new(a.id, None)
    bpy.context.collection.objects.link(raiz)
    tris = 0
    for g, ps in grupos.items():
        bm = bmesh.new()
        capa = bm.loops.layers.color.new("Col")
        for p in ps:
            rx, ry, rz = (math.radians(v) for v in p["rot"])
            R = Matrix.Rotation(rx, 4, "X") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rz, 4, "Z")
            T = M @ Matrix.Translation(Vector(p["pos"]) * e) @ R @ Matrix.Diagonal((*[v * e for v in p["size"]], 1))
            q = bmesh.new()
            if p["kind"] == "stud":
                bmesh.ops.create_cone(q, cap_ends=True, segments=10, radius1=.5, radius2=.5, depth=1, matrix=Matrix.Rotation(math.pi / 2, 4, "X"))
                q.transform(T)
            else:
                bmesh.ops.create_cube(q, size=1)
                q.transform(T)
                bmesh.ops.bevel(q, geom=q.edges[:], offset=min(.1, min(p["size"]) * .2) * e, segments=1, affect="EDGES", profile=.7)
            tmp = bpy.data.meshes.new("t")
            q.to_mesh(tmp)
            q.free()
            n0 = len(bm.faces)
            bm.from_mesh(tmp)
            bm.faces.ensure_lookup_table()
            for f in bm.faces[n0:]:
                for l in f.loops:
                    l[capa] = rgb(p["col"])
            bpy.data.meshes.remove(tmp)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        tris += len(bm.faces)
        me = bpy.data.meshes.new(g)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(mat)
        o = bpy.data.objects.new(g, me)
        o.parent = raiz
        bpy.context.collection.objects.link(o)
    bpy.ops.export_scene.fbx(filepath=os.path.join(SAL, a.id + ".fbx"), axis_forward="-Z", axis_up="Y", colors_type="SRGB", bake_anim=False, add_leaf_bones=False)
    return tris


ar = [int(x) for x in sys.argv[1:] if x.isdigit()]
lote = dsl.ALL[ar[0]:ar[1]] if len(ar) == 2 else dsl.ALL
t = [animal(a) for a in lote]
print("FBX:", len(t), "| triángulos: media", sum(t) // len(t), "máximo", max(t))
