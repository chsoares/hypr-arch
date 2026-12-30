#!/usr/bin/env python3
"""
Keep the Material palette consistent across the shell and legacy consumers.

matugen (colors.json) is the source of truth for all Material 3 tokens.
The legacy Python generator (material_colors.scss) still provides the
terminal ANSI palette (`term0..15`), `success*`, and `darkmode`; this script
overwrites its Material tokens with the matugen values and derives the
custom `accent` token (a hue-rotated accent with the same tone and chroma as
primary) used by both Quickshell and Hyprland.

Usage: sync_matugen_palette.py <colors.json> <material_colors.scss>
"""
import json
import re
import sys
from pathlib import Path

try:
    from materialyoucolor.hct import Hct
except Exception:  # pragma: no cover - fallback when venv is unavailable
    Hct = None


def camel_case(snake: str) -> str:
    parts = snake.split("_")
    return parts[0] + "".join(p[:1].upper() + p[1:] for p in parts[1:])


def hex_to_argb(value: str) -> int:
    hex_value = value.lstrip("#")
    return 0xFF000000 | int(hex_value, 16)


def argb_to_hex(argb: int) -> str:
    return "#%06x" % (argb & 0xFFFFFF)


def derive_accent(primary_hex: str) -> str:
    if Hct is not None:
        primary = Hct.from_int(hex_to_argb(primary_hex))
        accent = Hct.from_hct(
            (primary.hue - 90.0) % 360.0,
            primary.chroma,
            primary.tone,
        ).to_int()
        return argb_to_hex(accent)

    # Fallback: HSV hue rotation (keeps saturation/value, close enough
    # for environments without materialyoucolor installed).
    import colorsys

    value = primary_hex.lstrip("#")
    r, g, b = (int(value[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    r, g, b = colorsys.hsv_to_rgb((h - 0.25) % 1.0, s, v)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    colors_path = Path(sys.argv[1])
    scss_path = Path(sys.argv[2])
    if not colors_path.exists() or not scss_path.exists():
        return 0

    colors = json.loads(colors_path.read_text())

    # A real contrasting accent instead of a desaturated copy of primary:
    # rotate the primary hue by -90 degrees while keeping its chroma and
    # tone, so it sits at the same visual level and stays harmonized.
    if isinstance(colors.get("primary"), str):
        colors["accent"] = derive_accent(colors["primary"])

    colors_path.write_text(json.dumps(colors, indent=2, sort_keys=True) + "\n")

    updates = {}
    for key, value in colors.items():
        if not isinstance(value, str) or not value.startswith("#"):
            continue
        scss_key = "primary_paletteKeyColor" if key == "source_color" else camel_case(key)
        if len(value.lstrip("#")) == 6:
            updates[scss_key] = value.upper()

    lines = scss_path.read_text().splitlines(keepends=True)
    seen = set()
    line_re = re.compile(r"^(\$[A-Za-z0-9_]+):\s*(#[0-9A-Fa-f]{6});")
    out = []
    for line in lines:
        match = line_re.match(line.strip())
        if match and match.group(1)[1:] in updates:
            key = match.group(1)[1:]
            seen.add(key)
            out.append(f"${key}: {updates[key]};\n")
        else:
            out.append(line)

    # Append any token that the Python generator did not already emit
    # (e.g. the custom accent, or new Material tokens).
    missing = [key for key in updates if key not in seen]
    if missing:
        insert_at = len(out)
        for i, line in enumerate(out):
            if line.startswith("$term0:"):
                insert_at = i
                break
        additions = [f"${key}: {updates[key]};\n" for key in missing]
        out[insert_at:insert_at] = additions

    scss_path.write_text("".join(out))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
