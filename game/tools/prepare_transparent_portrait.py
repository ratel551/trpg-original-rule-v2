#!/usr/bin/env python3
"""Prepare a transparent character master without changing its identity.

This production helper removes a baked backdrop with rembg and optionally
normalizes the result onto a fixed transparent canvas. It intentionally does
not repaint, relight, or generate character details.
"""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image
from rembg import new_session, remove


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--model", default="isnet-general-use")
    parser.add_argument("--width", type=int)
    parser.add_argument("--height", type=int)
    parser.add_argument(
        "--anchor",
        choices=("center", "bottom"),
        default="center",
        help="Placement when a fixed canvas is requested.",
    )
    parser.add_argument(
        "--skip-removal",
        action="store_true",
        help="Keep existing alpha and only normalize the canvas.",
    )
    parser.add_argument(
        "--alpha-matting",
        action="store_true",
        help="Use rembg alpha matting for difficult photographic edges.",
    )
    parser.add_argument(
        "--opaque-threshold",
        type=int,
        default=0,
        help="Promote alpha values at or above this value to fully opaque.",
    )
    return parser.parse_args()


def normalize_canvas(
    image: Image.Image, width: int, height: int, anchor: str
) -> Image.Image:
    image = image.convert("RGBA")
    image.thumbnail((width, height), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    x = (width - image.width) // 2
    y = height - image.height if anchor == "bottom" else (height - image.height) // 2
    canvas.alpha_composite(image, (x, y))
    return canvas


def main() -> int:
    args = parse_args()
    source = Image.open(args.input).convert("RGBA")
    if not args.skip_removal:
        session = new_session(args.model)
        source = remove(source, session=session, alpha_matting=args.alpha_matting)
    if args.width and args.height:
        source = normalize_canvas(source, args.width, args.height, args.anchor)
    elif args.width or args.height:
        raise SystemExit("--width and --height must be supplied together")
    if args.opaque_threshold:
        if not 1 <= args.opaque_threshold <= 255:
            raise SystemExit("--opaque-threshold must be between 1 and 255")
        alpha = source.getchannel("A")
        alpha = alpha.point(
            lambda value: 255 if value >= args.opaque_threshold else value
        )
        source.putalpha(alpha)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    source.save(args.output, "PNG", optimize=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
