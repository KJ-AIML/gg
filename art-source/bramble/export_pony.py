"""Build the original Bramble character. Run with Python, numpy and Pillow."""
import argparse
from pathlib import Path

from mesh import PonyMesh
from pony_rig import BONES, clips
import sculpt
import features
import hair
import saddlery


if __name__ == "__main__":
    default = Path(__file__).resolve().parents[2] / "art" / "pony" / "bramble.glb"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path,nargs="?",default=default)
    args = parser.parse_args()
    mesh = PonyMesh(BONES)
    sculpt.build(mesh)
    features.build(mesh)
    hair.build(mesh)
    saddlery.build(mesh)
    mesh.save(args.output,clips())
