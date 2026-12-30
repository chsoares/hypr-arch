#!/usr/bin/env python3
"""
Keep the Material palette consistent across the shell and legacy consumers.

matugen (colors.json) is the source of truth for all Material 3 tokens.
The legacy Python generator (material_colors.scss) still provides the
terminal ANSI palette (`term0..15`), `success*`, and `darkmode`; this script
overwrites its Material tokens with the matugen values and derives the
custom three-color analogous family (primary, accent at +60 deg, tertiary at
-45 deg), all at the same tone/chroma level.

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


ACCENT_SHIFT = 60.0
TERTIARY_SHIFT = -45.0


def shift_hue(value: str, delta: float) -> str:
    if not isinstance(value, str) or not value.startswith("#"):
        return value

    if Hct is not None:
        hct = Hct.from_int(hex_to_argb(value))
        shifted = Hct.from_hct(
            (hct.hue + delta) % 360.0,
            hct.chroma,
            hct.tone,
        ).to_int()
        return argb_to_hex(shifted)

    # Fallback: HSV hue rotation (keeps saturation/value, close enough
    # for environments without materialyoucolor installed).
    import colorsys

    color = value.lstrip("#")
    r, g, b = (int(color[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    r, g, b = colorsys.hsv_to_rgb((h + delta / 360.0) % 1.0, s, v)
    return "#%02x%02x%02x" % (round(r * 255), round(g * 255), round(b * 255))


# Explicit source -> target pairs for the three color families:
# primary (base), accent (+60 deg, the most distinct), tertiary (-45 deg,
# closer companion).
FAMILY_MAP = {
    "primary": [
        ("primary", "primary"),
        ("on_primary", "on_primary"),
        ("primary_container", "primary_container"),
        ("on_primary_container", "on_primary_container"),
        ("primary_fixed", "primary_fixed"),
        ("primary_fixed_dim", "primary_fixed_dim"),
        ("on_primary_fixed", "on_primary_fixed"),
        ("on_primary_fixed_variant", "on_primary_fixed_variant"),
    ],
    "accent": [
        ("primary", "accent"),
        ("on_primary", "on_accent"),
        ("primary_container", "accent_container"),
        ("on_primary_container", "on_accent_container"),
        ("primary_fixed", "accent_fixed"),
        ("primary_fixed_dim", "accent_fixed_dim"),
        ("on_primary_fixed", "on_accent_fixed"),
        ("on_primary_fixed_variant", "on_accent_fixed_variant"),
    ],
    "tertiary": [
        ("primary", "tertiary"),
        ("on_primary", "on_tertiary"),
        ("primary_container", "tertiary_container"),
        ("on_primary_container", "on_tertiary_container"),
        ("primary_fixed", "tertiary_fixed"),
        ("primary_fixed_dim", "tertiary_fixed_dim"),
        ("on_primary_fixed", "on_tertiary_fixed"),
        ("on_primary_fixed_variant", "on_tertiary_fixed_variant"),
    ],
}


def build_analogous_families(colors: dict) -> None:
    primary_snapshot = dict(colors)

    for source_key, target_key in FAMILY_MAP["accent"]:
        if source_key in primary_snapshot:
            colors[target_key] = shift_hue(primary_snapshot[source_key], ACCENT_SHIFT)

    for source_key, target_key in FAMILY_MAP["tertiary"]:
        if source_key in primary_snapshot:
            colors[target_key] = shift_hue(primary_snapshot[source_key], TERTIARY_SHIFT)


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    colors_path = Path(sys.argv[1])
    scss_path = Path(sys.argv[2])
    if not colors_path.exists() or not scss_path.exists():
        return 0

    colors = json.loads(colors_path.read_text())

    # Three-color analogous family: primary stays primary, the second hue
    # (+60 deg) becomes accent, and the third hue (-45 deg) replaces tertiary.
    # Tone and chroma are kept from the corresponding primary roles so all
    # three stay at the same visual level.
    if isinstance(colors.get("primary"), str):
        build_analogous_families(colors)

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
