"""Minimal, rock-solid GLTF 2.0 (.glb) binary builder for MITRA: A Day in My Life.
Supports:
  - Multi-material PBR meshes (positions, smooth normals, UVs, indices)
  - Optional skeletal skinning (joints, inverseBindMatrices, JOINTS_0, WEIGHTS_0)
  - Keyframe animations (translation & quaternion rotation samplers)
  - Clean geometry primitives (beveled box, tapered cylinder, uv sphere, capsule, lathe)
Coordinate system: glTF right-handed Y-up (matches Godot 4.x).
"""
import json
import math
import struct
import numpy as np


def quat_from_euler_xyz(rx: float, ry: float, rz: float):
    """Return quaternion (x, y, z, w) from Euler XYZ radians."""
    cx, sx = math.cos(rx * 0.5), math.sin(rx * 0.5)
    cy, sy = math.cos(ry * 0.5), math.sin(ry * 0.5)
    cz, sz = math.cos(rz * 0.5), math.sin(rz * 0.5)
    # R = Rx * Ry * Rz
    qw = cx * cy * cz + sx * sy * sz
    qx = sx * cy * cz - cx * sy * sz
    qy = cx * sy * cz + sx * cy * sz
    qz = cx * cy * sz - sx * sy * cz
    return [float(qx), float(qy), float(qz), float(qw)]


def mat4_translate(x, y, z):
    m = np.eye(4, dtype=np.float32)
    m[0, 3] = x
    m[1, 3] = y
    m[2, 3] = z
    return m


def mat4_from_trs(t=(0, 0, 0), r_quat=(0, 0, 0, 1), s=(1, 1, 1)):
    qx, qy, qz, qw = r_quat
    m = np.eye(4, dtype=np.float32)
    m[0, 0] = (1 - 2 * (qy * qy + qz * qz)) * s[0]
    m[0, 1] = (2 * (qx * qy - qz * qw)) * s[1]
    m[0, 2] = (2 * (qx * qz + qy * qw)) * s[2]
    m[1, 0] = (2 * (qx * qy + qz * qw)) * s[0]
    m[1, 1] = (1 - 2 * (qx * qx + qz * qz)) * s[1]
    m[1, 2] = (2 * (qy * qz - qx * qw)) * s[2]
    m[2, 0] = (2 * (qx * qz - qy * qw)) * s[0]
    m[2, 1] = (2 * (qy * qz + qx * qw)) * s[1]
    m[2, 2] = (1 - 2 * (qx * qx + qy * qy)) * s[2]
    m[0, 3], m[1, 3], m[2, 3] = t
    return m


class MeshPart:
    def __init__(self, material_idx: int, positions, normals, uvs, indices, joints=None, weights=None):
        self.material_idx = material_idx
        self.positions = np.asarray(positions, dtype=np.float32).reshape(-1, 3)
        self.normals = np.asarray(normals, dtype=np.float32).reshape(-1, 3)
        self.uvs = np.asarray(uvs, dtype=np.float32).reshape(-1, 2)
        self.indices = np.asarray(indices, dtype=np.uint32).reshape(-1)
        self.joints = None if joints is None else np.asarray(joints, dtype=np.uint16).reshape(-1, 4)
        self.weights = None if weights is None else np.asarray(weights, dtype=np.float32).reshape(-1, 4)


def transform_points(pts, mat):
    ones = np.ones((pts.shape[0], 1), dtype=np.float32)
    h = np.hstack([pts, ones])
    return (h @ mat.T)[:, :3]


def transform_normals(nrms, mat):
    rot = np.linalg.inv(mat[:3, :3]).T
    res = nrms @ rot.T
    lens = np.linalg.norm(res, axis=1, keepdims=True) + 1e-8
    return res / lens


def make_box(sx, sy, sz, center=(0, 0, 0), rot=(0, 0, 0)):
    hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    faces = [
        # +Z
        ([(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)], (0, 0, 1)),
        # -Z
        ([(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)], (0, 0, -1)),
        # +X
        ([(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)], (1, 0, 0)),
        # -X
        ([(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)], (-1, 0, 0)),
        # +Y
        ([(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)], (0, 1, 0)),
        # -Y
        ([(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)], (0, -1, 0)),
    ]
    pos, nrm, uvs, idx = [], [], [], []
    for verts, n in faces:
        base = len(pos)
        pos.extend(verts)
        nrm.extend([n] * 4)
        uvs.extend([(0, 0), (1, 0), (1, 1), (0, 1)])
        idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])
    pos = np.array(pos, dtype=np.float32)
    nrm = np.array(nrm, dtype=np.float32)
    m = mat4_from_trs(center, quat_from_euler_xyz(*rot))
    return transform_points(pos, m), transform_normals(nrm, m), np.array(uvs, dtype=np.float32), np.array(idx, dtype=np.uint32)


def make_uv_sphere(rx, ry, rz, center=(0, 0, 0), rot=(0, 0, 0), segs=16, rings=12):
    pos, nrm, uvs, idx = [], [], [], []
    for r in range(rings + 1):
        v = r / rings
        phi = v * math.pi
        sp, cp = math.sin(phi), math.cos(phi)
        for s in range(segs + 1):
            u = s / segs
            theta = u * 2.0 * math.pi
            st, ct = math.sin(theta), math.cos(theta)
            nx, ny, nz = sp * ct, cp, sp * st
            pos.append((nx * rx, ny * ry, nz * rz))
            # proper ellipsoid normal
            gnx, gny, gnz = nx / max(rx, 1e-5), ny / max(ry, 1e-5), nz / max(rz, 1e-5)
            ln = math.sqrt(gnx * gnx + gny * gny + gnz * gnz) + 1e-8
            nrm.append((gnx / ln, gny / ln, gnz / ln))
            uvs.append((u, 1.0 - v))
    stride = segs + 1
    for r in range(rings):
        for s in range(segs):
            a = r * stride + s
            b = a + 1
            c = a + stride
            d = c + 1
            idx.extend([a, b, d, a, d, c])
    pos = np.array(pos, dtype=np.float32)
    nrm = np.array(nrm, dtype=np.float32)
    m = mat4_from_trs(center, quat_from_euler_xyz(*rot))
    return transform_points(pos, m), transform_normals(nrm, m), np.array(uvs, dtype=np.float32), np.array(idx, dtype=np.uint32)


def make_cylinder(r_bot, r_top, height, center=(0, 0, 0), rot=(0, 0, 0), segs=14, cap_ends=True):
    """Y-axis tapered cylinder centered at `center`."""
    pos, nrm, uvs, idx = [], [], [], []
    hy = height * 0.5
    slope = (r_bot - r_top) / max(height, 1e-5)
    for ring_i, (y, rad, v) in enumerate([(-hy, r_bot, 0.0), (hy, r_top, 1.0)]):
        for s in range(segs + 1):
            u = s / segs
            th = u * 2.0 * math.pi
            ct, st = math.cos(th), math.sin(th)
            pos.append((ct * rad, y, st * rad))
            ln = math.sqrt(1.0 + slope * slope)
            nrm.append((ct / ln, slope / ln, st / ln))
            uvs.append((u, v))
    stride = segs + 1
    for s in range(segs):
        a = s
        b = s + 1
        c = stride + s
        d = stride + s + 1
        idx.extend([a, c, d, a, d, b])
    if cap_ends:
        # bottom cap
        if r_bot > 1e-4:
            bc = len(pos)
            pos.append((0, -hy, 0)); nrm.append((0, -1, 0)); uvs.append((0.5, 0.5))
            ring0 = len(pos)
            for s in range(segs + 1):
                th = (s / segs) * 2.0 * math.pi
                pos.append((math.cos(th) * r_bot, -hy, math.sin(th) * r_bot))
                nrm.append((0, -1, 0)); uvs.append((0.5 + 0.5 * math.cos(th), 0.5 + 0.5 * math.sin(th)))
            for s in range(segs):
                idx.extend([bc, ring0 + s, ring0 + s + 1])
        # top cap
        if r_top > 1e-4:
            tc = len(pos)
            pos.append((0, hy, 0)); nrm.append((0, 1, 0)); uvs.append((0.5, 0.5))
            ring1 = len(pos)
            for s in range(segs + 1):
                th = (s / segs) * 2.0 * math.pi
                pos.append((math.cos(th) * r_top, hy, math.sin(th) * r_top))
                nrm.append((0, 1, 0)); uvs.append((0.5 + 0.5 * math.cos(th), 0.5 + 0.5 * math.sin(th)))
            for s in range(segs):
                idx.extend([tc, ring1 + s + 1, ring1 + s])
    pos = np.array(pos, dtype=np.float32)
    nrm = np.array(nrm, dtype=np.float32)
    m = mat4_from_trs(center, quat_from_euler_xyz(*rot))
    return transform_points(pos, m), transform_normals(nrm, m), np.array(uvs, dtype=np.float32), np.array(idx, dtype=np.uint32)


def make_lathe(profile_ry, center=(0, 0, 0), rot=(0, 0, 0), segs=16, scale_xz=(1.0, 1.0)):
    """Revolve a list of (radius, y) points around Y axis. Supports elliptical XZ scale."""
    pos, nrm, uvs, idx = [], [], [], []
    n_p = len(profile_ry)
    sx, sz = scale_xz
    for i, (r, y) in enumerate(profile_ry):
        # Compute tangent along profile for smooth normal
        r0, y0 = profile_ry[max(0, i - 1)]
        r1, y1 = profile_ry[min(n_p - 1, i + 1)]
        dr, dy = r1 - r0, y1 - y0
        # Outward radial normal is (dy, -dr)
        nr, ny = dy, -dr
        l = math.sqrt(nr * nr + ny * ny) + 1e-8
        nr, ny = nr / l, ny / l
        v = i / max(1, n_p - 1)
        for s in range(segs + 1):
            u = s / segs
            th = u * 2.0 * math.pi
            ct, st = math.cos(th), math.sin(th)
            pos.append((ct * r * sx, y, st * r * sz))
            gnx, gny, gnz = ct * nr / sx, ny, st * nr / sz
            ln = math.sqrt(gnx * gnx + gny * gny + gnz * gnz) + 1e-8
            nrm.append((gnx / ln, gny / ln, gnz / ln))
            uvs.append((u, v))
    stride = segs + 1
    for i in range(n_p - 1):
        for s in range(segs):
            a = i * stride + s
            b = a + 1
            c = a + stride
            d = c + 1
            idx.extend([a, c, d, a, d, b])
    pos = np.array(pos, dtype=np.float32)
    nrm = np.array(nrm, dtype=np.float32)
    m = mat4_from_trs(center, quat_from_euler_xyz(*rot))
    return transform_points(pos, m), transform_normals(nrm, m), np.array(uvs, dtype=np.float32), np.array(idx, dtype=np.uint32)


def merge_parts(parts):
    """Merge list of MeshPart with same material_idx into one MeshPart."""
    if not parts:
        return None
    pos = np.vstack([p.positions for p in parts])
    nrm = np.vstack([p.normals for p in parts])
    uvs = np.vstack([p.uvs for p in parts])
    idxs = []
    offset = 0
    for p in parts:
        idxs.append(p.indices + offset)
        offset += p.positions.shape[0]
    idx = np.concatenate(idxs)
    jnts = None
    wgts = None
    if all(p.joints is not None for p in parts):
        jnts = np.vstack([p.joints for p in parts])
        wgts = np.vstack([p.weights for p in parts])
    return MeshPart(parts[0].material_idx, pos, nrm, uvs, idx, jnts, wgts)


class GLBWriter:
    def __init__(self, name="Asset"):
        self.name = name
        self.materials = []
        self.parts = []  # list of MeshPart
        self.bones = []  # list of dict: {name, parent, local_pos}
        self.animations = []  # list of dict: {name, channels: [{bone, path, times, values}]}
        self._buf = bytearray()
        self._views = []
        self._accessors = []

    def add_material(self, name: str, rgba=(0.8, 0.8, 0.8, 1.0), roughness=0.7, metallic=0.0, double_sided=False):
        mat = {
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": [float(c) for c in rgba],
                "metallicFactor": float(metallic),
                "roughnessFactor": float(roughness),
            },
        }
        if rgba[3] < 0.99:
            mat["alphaMode"] = "BLEND"
        if double_sided:
            mat["doubleSided"] = True
        self.materials.append(mat)
        return len(self.materials) - 1

    def add_geom(self, material_idx: int, geom_tuple, bone_idx: int = -1, bone_weights=None):
        pos, nrm, uvs, idx = geom_tuple
        n = pos.shape[0]
        jnts = None
        wgts = None
        if bone_weights is not None:
            jnts, wgts = bone_weights
        elif bone_idx >= 0:
            jnts = np.zeros((n, 4), dtype=np.uint16)
            wgts = np.zeros((n, 4), dtype=np.float32)
            jnts[:, 0] = bone_idx
            wgts[:, 0] = 1.0
        self.parts.append(MeshPart(material_idx, pos, nrm, uvs, idx, jnts, wgts))

    def _align4(self):
        pad = (4 - (len(self._buf) % 4)) % 4
        if pad:
            self._buf.extend(b"\x00" * pad)

    def _push_bytes(self, data: bytes, target=None) -> int:
        self._align4()
        offset = len(self._buf)
        self._buf.extend(data)
        view = {"buffer": 0, "byteOffset": offset, "byteLength": len(data)}
        if target is not None:
            view["target"] = target
        self._views.append(view)
        return len(self._views) - 1

    def _add_accessor(self, arr: np.ndarray, comp_type: int, acc_type: str, target=None, include_minmax=False):
        bv = self._push_bytes(arr.tobytes(), target=target)
        acc = {
            "bufferView": bv,
            "componentType": comp_type,
            "count": int(arr.shape[0]),
            "type": acc_type,
        }
        if include_minmax:
            if arr.ndim == 1:
                acc["min"] = [float(arr.min())]
                acc["max"] = [float(arr.max())]
            else:
                acc["min"] = [float(x) for x in arr.min(axis=0)]
                acc["max"] = [float(x) for x in arr.max(axis=0)]
        self._accessors.append(acc)
        return len(self._accessors) - 1

    def write(self, filepath: str):
        # Group parts by material index so we emit compact primitives
        by_mat = {}
        for p in self.parts:
            by_mat.setdefault(p.material_idx, []).append(p)
        primitives = []
        use_skin = len(self.bones) > 0
        for midx, plist in sorted(by_mat.items()):
            mp = merge_parts(plist)
            attrs = {
                "POSITION": self._add_accessor(mp.positions.astype(np.float32), 5126, "VEC3", 34962, True),
                "NORMAL": self._add_accessor(mp.normals.astype(np.float32), 5126, "VEC3", 34962, False),
                "TEXCOORD_0": self._add_accessor(mp.uvs.astype(np.float32), 5126, "VEC2", 34962, False),
            }
            if use_skin and mp.joints is not None:
                attrs["JOINTS_0"] = self._add_accessor(mp.joints.astype(np.uint16), 5123, "VEC4", 34962, False)
                attrs["WEIGHTS_0"] = self._add_accessor(mp.weights.astype(np.float32), 5126, "VEC4", 34962, False)
            idx_acc = self._add_accessor(mp.indices.astype(np.uint32), 5125, "SCALAR", 34963, False)
            primitives.append({
                "attributes": attrs,
                "indices": idx_acc,
                "material": midx,
                "mode": 4,
            })

        nodes = []
        gltf = {
            "asset": {"version": "2.0", "generator": "MITRA Procedural GLB Builder"},
            "scene": 0,
            "scenes": [{"name": self.name, "nodes": []}],
            "nodes": nodes,
            "materials": self.materials,
            "meshes": [{"name": f"{self.name}_Mesh", "primitives": primitives}],
        }

        if use_skin:
            # Compute global rest positions & inverse bind matrices (column-major!)
            world_mats = []
            bone_node_indices = []
            for bi, b in enumerate(self.bones):
                ni = len(nodes)
                bone_node_indices.append(ni)
                node = {"name": b["name"], "translation": [float(v) for v in b["local_pos"]]}
                node["children"] = []
                nodes.append(node)
                local_m = mat4_translate(*b["local_pos"])
                if b["parent"] < 0:
                    world_mats.append(local_m)
                else:
                    world_mats.append(world_mats[b["parent"]] @ local_m)
                    nodes[bone_node_indices[b["parent"]]]["children"].append(ni)
            # Clean empty children arrays
            for n in nodes:
                if not n["children"]:
                    del n["children"]

            # Inverse bind matrices stored column-major (transpose of numpy row-major)
            ibms = np.stack([np.linalg.inv(m).T for m in world_mats], axis=0).astype(np.float32)
            ibm_acc = self._add_accessor(ibms.reshape(len(self.bones), 16), 5126, "MAT4", None, False)

            mesh_node_idx = len(nodes)
            nodes.append({"name": f"{self.name}_MeshNode", "mesh": 0, "skin": 0})
            gltf["skins"] = [{
                "name": f"{self.name}_Skin",
                "joints": bone_node_indices,
                "inverseBindMatrices": ibm_acc,
                "skeleton": bone_node_indices[0],
            }]
            root_children = [mesh_node_idx] + [bone_node_indices[i] for i, b in enumerate(self.bones) if b["parent"] < 0]
            gltf["scenes"][0]["nodes"] = root_children

            # Animations
            if self.animations:
                gltf_anims = []
                for anim in self.animations:
                    samplers = []
                    channels = []
                    for ch in anim["channels"]:
                        times = np.asarray(ch["times"], dtype=np.float32)
                        vals = np.asarray(ch["values"], dtype=np.float32)
                        t_acc = self._add_accessor(times, 5126, "SCALAR", None, True)
                        vtype = "VEC4" if ch["path"] == "rotation" else "VEC3"
                        # Note: _add_accessor uses shape[0] as count, so reshape properly
                        v_arr = vals.reshape(-1, 4 if vtype == "VEC4" else 3)
                        v_acc = self._add_accessor(v_arr, 5126, vtype, None, False)
                        s_idx = len(samplers)
                        samplers.append({"input": t_acc, "interpolation": ch.get("interp", "LINEAR"), "output": v_acc})
                        channels.append({
                            "sampler": s_idx,
                            "target": {"node": bone_node_indices[ch["bone"]], "path": ch["path"]},
                        })
                    gltf_anims.append({"name": anim["name"], "samplers": samplers, "channels": channels})
                gltf["animations"] = gltf_anims
        else:
            nodes.append({"name": self.name, "mesh": 0})
            gltf["scenes"][0]["nodes"] = [0]

        gltf["bufferViews"] = self._views
        gltf["accessors"] = self._accessors
        self._align4()
        bin_bytes = bytes(self._buf)
        gltf["buffers"] = [{"byteLength": len(bin_bytes)}]

        json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
        jpad = (4 - (len(json_bytes) % 4)) % 4
        json_bytes += b" " * jpad

        total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_bytes)
        with open(filepath, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, total_len))
            f.write(struct.pack("<II", len(json_bytes), 0x4E4F534A))
            f.write(json_bytes)
            f.write(struct.pack("<II", len(bin_bytes), 0x004E4942))
            f.write(bin_bytes)
        print(f"  [GLB] {filepath} ({total_len/1024:.1f} KB, bones={len(self.bones)}, anims={len(self.animations)})")
