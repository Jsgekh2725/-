"""Upscale the Apple emoji images an edit needs (64px from emoji-datasource-apple) to 256px with Real-ESRGAN.

Usage (torch env): /opt/vtools/bin/python scripts/apple_emoji.py
Reads public/emoji/needed.txt (written by build_from_config.py) and writes public/emoji/apple/<code>.png.
"""
import os

import cv2
from realesrgan import RealESRGANer
from realesrgan.archs.srvgg_arch import SRVGGNetCompact

SRC = "node_modules/emoji-datasource-apple/img/apple/64"
OUT = "public/emoji/apple"
os.makedirs(OUT, exist_ok=True)
model = SRVGGNetCompact(num_in_ch=3, num_out_ch=3, num_feat=64, num_conv=32, upscale=4, act_type="prelu")
up = RealESRGANer(scale=4, model_path="/opt/models/realesr-general-x4v3.pth", model=model, half=False, device="cpu")
for code in filter(None, open("public/emoji/needed.txt").read().split()):
    dst = f"{OUT}/{code}.png"
    if os.path.exists(dst):
        continue
    img = cv2.imread(f"{SRC}/{code}.png", cv2.IMREAD_UNCHANGED)  # BGRA; RealESRGANer upscales alpha too
    out, _ = up.enhance(img, outscale=4)
    cv2.imwrite(dst, out)
    print(code, img.shape, "->", out.shape)
