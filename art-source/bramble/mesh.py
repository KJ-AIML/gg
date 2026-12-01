"""Small glTF 2.0 authoring helpers. Geometry is authored in absolute bind coordinates."""
import io
import json
import struct
from collections import defaultdict
from copy import deepcopy
from pathlib import Path

import numpy as np
from PIL import Image


def unit(vector):
    vector = np.asarray(vector, dtype=float)
    return vector / np.maximum(np.linalg.norm(vector, axis=-1, keepdims=True), 1e-12)


def linear(srgb):
    c = np.asarray(srgb, dtype=float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def color(hex_color):
    hex_color = hex_color.lstrip("#")
    return np.array([int(hex_color[i:i+2], 16) for i in (0, 2, 4)]) / 255


class PonyMesh:
    def __init__(self, bones):
        self.bones = bones
        self.joint_ids = {name: i for i, (name, _, _) in enumerate(bones)}
        self.materials = {}
        self.parts = defaultdict(list)
        self.images = {}

    def material(self, name, hex_color, roughness=0.65, metallic=0.0):
        self.materials[name] = {
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": [*linear(color(hex_color)).tolist(), 1.0],
                "metallicFactor": metallic, "roughnessFactor": roughness,
            },
        }
        return name

    def texture(self, material, name, rgb, normal=False):
        data = io.BytesIO()
        Image.fromarray(np.asarray(rgb, dtype=np.uint8)).save(data, format="PNG", optimize=True)
        index = len(self.images)
        self.images[name] = data.getvalue()
        if normal:
            self.materials[material]["normalTexture"] = {"index": index, "scale": 0.15}
        else:
            self.materials[material]["pbrMetallicRoughness"]["baseColorTexture"] = {"index": index}

    def part(self, name, material, vertices, triangles, bone="Body", colors=None, uv=None, normals=None):
        v = np.asarray(vertices, dtype=np.float32)
        t = np.asarray(triangles, dtype=np.int32).reshape(-1, 3)
        if not len(v) or not len(t):
            return
        assert v.ndim == 2 and v.shape[1] == 3 and np.isfinite(v).all(), name
        assert t.min() >= 0 and t.max() < len(v) and material in self.materials, name
        if normals is None:
            normals = np.zeros_like(v)
            area = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
            for corner in t.T:
                np.add.at(normals, corner, area)
            normals = unit(normals)
        normals = np.asarray(normals, np.float32)
        normals[np.linalg.norm(normals, axis=1) < 0.1] = [0, 1, 0]
        col = np.ones((len(v), 4), dtype=np.uint8) * 255
        if colors is not None:
            cs = np.asarray(colors, dtype=float)
            col[:, :3] = np.round(np.clip(linear(cs[..., :3]), 0, 1) * 255).astype("u1")
        if uv is None:
            uv = np.column_stack((v[:, 2] * 1.61 + v[:, 0] * .37, v[:, 1] * 1.9 + v[:, 0] * .71))
        joints = np.zeros((len(v), 4), dtype="u1")
        weights = np.zeros((len(v), 4), dtype="<f4")
        if isinstance(bone, str):
            joints[:, 0] = self.joint_ids[bone]
            weights[:, 0] = 1
        elif isinstance(bone, tuple) and len(bone) == 2 and isinstance(bone[0], np.ndarray):
            joints, weights = bone
        else:
            for i, mapping in enumerate(bone):
                pairs = sorted(mapping.items(), key=lambda pair: -pair[1])[:4]
                total = sum(weight for _, weight in pairs)
                for j, (joint, weight) in enumerate(pairs):
                    joints[i, j] = self.joint_ids[joint]
                    weights[i, j] = weight / total
        self.parts[material].append((v, normals, col, np.asarray(uv, "<f4"), joints, weights, t))

    def ellipsoid(self, name, material, center, radii, bone="Body", segments=16, rings=10):
        x, y, z = center
        rx, ry, rz = radii
        v, t = [(x, y-ry, z)], []
        for i in range(1, rings):
            elev = np.pi * i / rings - np.pi / 2
            for j in range(segments):
                a = 2 * np.pi * j / segments
                v.append((x + rx*np.cos(a)*np.cos(elev), y + ry*np.sin(elev), z + rz*np.sin(a)*np.cos(elev)))
        v.append((x, y+ry, z))
        for j in range(segments):
            k = (j+1) % segments
            t.append((0, 1+j, 1+k))
            for i in range(rings-2):
                a = 1 + i*segments
                t.extend(((a+j, a+segments+j, a+segments+k), (a+j, a+segments+k, a+k)))
            a = 1+(rings-2)*segments
            t.append((a+j,len(v)-1,a+k))
        self.part(name, material, v, t, bone)

    def tube(self, name, material, points, radii, bone="Body", sides=8):
        path = np.asarray(points, dtype=float)
        if len(path) < 2:
            return
        radii = np.broadcast_to(radii, len(path))
        tangent = unit(np.gradient(path, axis=0))
        helper = [0,1,0] if abs(tangent[0,1]) < .88 else [0,0,1]
        axis = unit(np.cross(tangent[0], helper))
        v, normals, triangles = [], [], []
        for i, (ctr, d) in enumerate(zip(path, tangent)):
            axis = unit(axis - d * np.dot(axis, d))
            b = np.cross(d, axis)
            for j in range(sides):
                a = 2*np.pi*j/sides
                n = np.cos(a)*axis + np.sin(a)*b
                v.append(ctr+n*radii[i])
                normals.append(n)
                if i:
                    lo, hi, k = (i-1)*sides, i*sides, (j+1)%sides
                    triangles.extend(((lo+j,lo+k,hi+k), (lo+j,hi+k,hi+j)))
        v.extend((path[0],path[-1]))
        normals.extend((-tangent[0],tangent[-1]))
        for j in range(sides):
            k = (j+1)%sides
            hi = (len(path)-1)*sides
            triangles.extend(((len(v)-2,k,j), (len(v)-1,hi+j,hi+k)))
        self.part(name, material, v, triangles, bone, normals=normals)

    def save(self, filename, clips):
        data = bytearray()
        doc = {"asset":{"version":"2.0","generator":"Gallery Haul / Alderwick character workshop"},
               "scene":0, "scenes":[{"name":"Bramble","nodes":[0]}], "nodes":[],
               "skins":[], "meshes":[], "materials":deepcopy(list(self.materials.values())),
               "animations":[], "buffers":[], "bufferViews":[], "accessors":[]}
        doc["extensionsUsed"] = ["KHR_materials_specular"]
        for mat in doc["materials"]:
            surface = mat["name"]
            sheen = {"Chestnut coat":.16,"Flaxen hair":.23,"Hoof horn":.27,
                     "Facial skin":.19,"Muzzle umber":.20,"Lip seam":.22}.get(surface)
            if sheen is not None:
                mat["extensions"] = {"KHR_materials_specular":{"specularFactor":sheen}}

        def view(payload, target=None):
            while len(data) % 4:
                data.append(0)
            out = {"buffer":0,"byteOffset":len(data),"byteLength":len(payload)}
            if target:
                out["target"] = target
            doc["bufferViews"].append(out)
            data.extend(payload)
            return len(doc["bufferViews"])-1

        def accessor(values, kind, size, component, fmt, target=None, bounds=False, normalized=False):
            values = np.ascontiguousarray(values, dtype=fmt).reshape(-1, size)
            record = {"bufferView":view(values.tobytes(),target),"componentType":component,"count":len(values),"type":kind}
            if bounds:
                record["min"] = values.min(0).tolist()
                record["max"] = values.max(0).tolist()
            if normalized:
                record["normalized"] = True
            doc["accessors"].append(record)
            return len(doc["accessors"])-1

        if self.images:
            doc["samplers"] = [{"magFilter":9729,"minFilter":9987,"wrapS":10497,"wrapT":10497}]
            doc["images"] = [{"name":name,"mimeType":"image/png","bufferView":view(buf)} for name,buf in self.images.items()]
            doc["textures"] = [{"sampler":0,"source":i} for i in range(len(self.images))]
        doc["nodes"] = [{"name":"Bramble","children":[1,len(self.bones)+1]}]
        positions = {name:np.asarray(pos,float) for name,_,pos in self.bones}
        inverse_bind = []
        for name,parent,pos in self.bones:
            translation = positions[name] - (positions[parent] if parent else 0)
            node = {"name":name,"translation":translation.tolist()}
            children = [i+1 for i,(_,p,_) in enumerate(self.bones) if p == name]
            if children:
                node["children"] = children
            doc["nodes"].append(node)
            mat = np.eye(4)
            mat[:3,3] = -positions[name]
            inverse_bind.append(mat.T.reshape(-1))
        doc["nodes"].append({"name":"Bramble_Coat_and_Saddlery","mesh":0,"skin":0})
        doc["skins"] = [{"name":"Bramble_Rig","skeleton":1,"joints":list(range(1,len(self.bones)+1)),
                         "inverseBindMatrices":accessor(inverse_bind,"MAT4",16,5126,"<f4")}]
        primitives = []
        for i, material in enumerate(self.materials):
            parts = self.parts[material]
            if not parts:
                continue
            pos,nor,col,uv,joints,weights = [np.concatenate([p[k] for p in parts]) for k in range(6)]
            # A single pigment path keeps colored fibers, stitching and the
            # adjoining coat on the same transfer curve in Compatibility.
            props = doc["materials"][i]["pbrMetallicRoughness"]
            factor = np.array(props["baseColorFactor"][:3])
            col[:,:3] = np.round(col[:,:3]*factor).astype("u1")
            props["baseColorFactor"] = [1.,1.,1.,1.]
            offset = np.cumsum([0]+[len(p[0]) for p in parts[:-1]])
            tri = np.concatenate([p[-1]+o for p,o in zip(parts,offset)]).ravel()
            assert np.allclose(weights.sum(1),1,atol=0.001), material
            attrs = {"POSITION":accessor(pos,"VEC3",3,5126,"<f4",34962,True),
                     "NORMAL":accessor(nor,"VEC3",3,5126,"<f4",34962),
                     "COLOR_0":accessor(col,"VEC4",4,5121,"u1",34962,normalized=True),
                     "TEXCOORD_0":accessor(uv,"VEC2",2,5126,"<f4",34962),
                     "JOINTS_0":accessor(joints,"VEC4",4,5121,"u1",34962),
                     "WEIGHTS_0":accessor(weights,"VEC4",4,5126,"<f4",34962)}
            index = accessor(tri,"SCALAR",1,5123 if len(pos)<65536 else 5125,"<u2" if len(pos)<65536 else "<u4",34963)
            primitives.append({"attributes":attrs,"material":i,"indices":index})
        doc["meshes"].append({"name":"Bramble, flaxen chestnut","primitives":primitives})
        for name, channels in clips.items():
            animation = {"name":name,"samplers":[],"channels":[]}
            for bone,path,times,values in channels:
                count = 4 if path == "rotation" else 3
                sid = len(animation["samplers"])
                animation["samplers"].append({"input":accessor(times,"SCALAR",1,5126,"<f4",bounds=True),
                                               "output":accessor(values,f"VEC{count}",count,5126,"<f4"),"interpolation":"LINEAR"})
                animation["channels"].append({"sampler":sid,"target":{"node":1+self.joint_ids[bone],"path":path}})
            doc["animations"].append(animation)
        while len(data) % 4:
            data.append(0)
        doc["buffers"] = [{"byteLength":len(data)}]
        js = json.dumps(doc,separators=(",",":"),allow_nan=False).encode("utf8")
        js += b" "*(-len(js)%4)
        out = struct.pack("<4sII",b"glTF",2,12+8+len(js)+8+len(data)) + struct.pack("<I4s",len(js),b"JSON")+js
        out += struct.pack("<I4s",len(data),b"BIN\0") + data
        path = Path(filename)
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(out)
        print(f"{path.name}: {len(out):,} bytes, {sum(len(a[-1]) for p in self.parts.values() for a in p):,} triangles, {len(primitives)} material surfaces, {len(self.bones)} joints, {list(clips)}")
