#!/usr/bin/env python3
"""
Generate a minimal Adwaita icon theme overlay with matugen-tinted folder icons.

Adwaita's folder SVGs hardcode blue colors. This script rewrites those SVGs
(and renders the matching 16px PNGs) into a small overlay theme that inherits
Adwaita, so only folder icons are recolored while everything else falls back
to the system theme.

The folder palette keeps Adwaita's tone/chroma structure, taking hue and
chroma from the theme's `primary` token.

Usage: generate_gtk_icons.py <colors.json>
Output: $XDG_DATA_HOME/icons/Adwaita-Matugen (default ~/.local/share/icons)
"""
import colorsys
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

THEME_NAME = "Adwaita-Matugen"

# Adwaita's blue folder palette.
REFERENCE_BASE = "#62a0ea"
REFERENCE_COLORS = [
    "#62a0ea",  # back/base
    "#438de6",  # darker edge
    "#a4caee",  # front body
    "#afd4ff",  # highlight
    "#c0d5ea",  # second highlight
]

# Icons that use the folder palette (relative to the theme root).
ICON_FILES = [
    "scalable/places/folder.svg",
    "scalable/places/folder-documents.svg",
    "scalable/places/folder-download.svg",
    "scalable/places/folder-drag-accept.svg",
    "scalable/places/folder-music.svg",
    "scalable/places/folder-pictures.svg",
    "scalable/places/folder-projects.svg",
    "scalable/places/folder-publicshare.svg",
    "scalable/places/folder-remote.svg",
    "scalable/places/folder-templates.svg",
    "scalable/places/folder-videos.svg",
    "scalable/places/user-home.svg",
    "scalable/places/user-desktop.svg",
    "scalable/places/user-bookmarks.svg",
    "scalable/status/folder-open.svg",
    "scalable/mimetypes/inode-directory.svg",
]

# Fixed-size PNGs shipped by Adwaita for these scalable icons.
PNG_SIZES = [(16, "16x16")]

DIRECTORY_INFO = {
    "16x16/places": ("Places", "Fixed", 16),
    "16x16/mimetypes": ("MimeTypes", "Fixed", 16),
    "scalable/places": ("Places", "Scalable", 16),
    "scalable/status": ("Status", "Scalable", 16),
    "scalable/mimetypes": ("MimeTypes", "Scalable", 16),
}


def hex_to_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i : i + 2], 16) / 255.0 for i in (0, 2, 4))


def rgb_to_hex(r, g, b):
    return "#%02x%02x%02x" % (
        max(0, min(255, round(r * 255))),
        max(0, min(255, round(g * 255))),
        max(0, min(255, round(b * 255))),
    )


def compute_palette(primary_hex):
    """Map the reference blue folder palette onto the primary hue/chroma."""
    mapping = {}
    try:
        from materialyoucolor.hct import Hct

        primary = Hct.from_int(0xFF000000 | int(primary_hex.lstrip("#"), 16))
        ref_base = Hct.from_int(
            0xFF000000 | int(REFERENCE_BASE.lstrip("#"), 16)
        )
        for ref in REFERENCE_COLORS:
            hct = Hct.from_int(0xFF000000 | int(ref.lstrip("#"), 16))
            chroma = primary.chroma * (hct.chroma / ref_base.chroma)
            color = Hct.from_hct(primary.hue, chroma, hct.tone)
            mapping[ref] = "#%06x" % (color.to_int() & 0xFFFFFF)
        return mapping
    except Exception:
        pass

    # Fallback without materialyoucolor: preserve Adwaita lightness with the
    # primary hue/saturation scaled by the reference palette relationships.
    p_h, p_l, p_s = colorsys.rgb_to_hls(*hex_to_rgb(primary_hex))
    base_h, base_l, base_s = colorsys.rgb_to_hls(*hex_to_rgb(REFERENCE_BASE))
    for ref in REFERENCE_COLORS:
        ref_h, ref_l, ref_s = colorsys.rgb_to_hls(*hex_to_rgb(ref))
        saturation = p_s * (ref_s / base_s) if base_s else p_s
        rgb = colorsys.hls_to_rgb(p_h, ref_l, max(0.0, min(1.0, saturation)))
        mapping[ref] = rgb_to_hex(*rgb)
    return mapping


def find_adwaita_dir():
    data_home = os.environ.get("XDG_DATA_HOME", str(Path.home() / ".local/share"))
    data_dirs = os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share")
    candidates = [data_home] + [d for d in data_dirs.split(":") if d]
    for base in candidates:
        theme = Path(base) / "icons" / "Adwaita"
        if (theme / "scalable" / "places" / "folder.svg").is_file():
            return theme
    return None


def tint_svg(text, mapping):
    def replace(match):
        return mapping.get(match.group(0).lower(), match.group(0))

    return re.sub(r"#[0-9a-fA-F]{6}", replace, text)


def write_index(theme_dir, rel_files, png_files):
    dirs = {Path(rel).parent.as_posix() for rel in rel_files}
    dirs.update(Path(rel).parent.as_posix() for rel in png_files)
    ordered = [d for d in DIRECTORY_INFO if d in dirs]

    lines = [
        "[Icon Theme]",
        f"Name={THEME_NAME}",
        "Comment=Adwaita with matugen-tinted folder icons",
        "Example=folder",
        "Inherits=Adwaita",
        "Hidden=false",
        "",
        "Directories=" + ",".join(ordered),
    ]
    for directory in ordered:
        context, kind, size = DIRECTORY_INFO[directory]
        lines.extend(["", f"[{directory}]", f"Context={context}", f"Size={size}"])
        if kind == "Scalable":
            lines.extend(["MinSize=8", "MaxSize=512", "Type=Scalable"])
        else:
            lines.append("Type=Fixed")
    (theme_dir / "index.theme").write_text("\n".join(lines) + "\n")


def main():
    if len(sys.argv) < 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    colors_path = Path(sys.argv[1])
    if not colors_path.is_file():
        print(f"[generate_gtk_icons] missing colors file: {colors_path}", file=sys.stderr)
        return 0

    source_theme = find_adwaita_dir()
    if source_theme is None:
        print("[generate_gtk_icons] Adwaita icon theme not found", file=sys.stderr)
        return 0

    try:
        colors = json.loads(colors_path.read_text())
    except Exception as exc:
        print(f"[generate_gtk_icons] invalid colors.json: {exc}", file=sys.stderr)
        return 0

    primary = colors.get("primary")
    if not isinstance(primary, str) or not primary.startswith("#"):
        print("[generate_gtk_icons] missing primary color", file=sys.stderr)
        return 0

    mapping = compute_palette(primary)
    if not mapping:
        return 0

    data_home = os.environ.get("XDG_DATA_HOME", str(Path.home() / ".local/share"))
    theme_dir = Path(data_home) / "icons" / THEME_NAME
    if theme_dir.exists():
        shutil.rmtree(theme_dir)

    written = []
    for rel in ICON_FILES:
        source = source_theme / rel
        if not source.is_file():
            continue
        destination = theme_dir / rel
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_text(tint_svg(source.read_text(), mapping))
        written.append(rel)

    pngs = []
    rsvg = shutil.which("rsvg-convert")
    if rsvg:
        for rel in written:
            rel_path = Path(rel)
            base = rel_path.stem
            context_dir = Path(*rel_path.parts[1:-1])
            for size, folder in PNG_SIZES:
                if not (source_theme / folder / context_dir / f"{base}.png").is_file():
                    continue
                out = theme_dir / folder / context_dir / f"{base}.png"
                out.parent.mkdir(parents=True, exist_ok=True)
                result = subprocess.run(
                    [
                        rsvg,
                        "--width",
                        str(size),
                        "--height",
                        str(size),
                        "--output",
                        str(out),
                        str(theme_dir / rel),
                    ],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                if result.returncode == 0:
                    pngs.append(out.relative_to(theme_dir).as_posix())

    write_index(theme_dir, written, pngs)

    updater = shutil.which("gtk-update-icon-cache")
    if updater:
        subprocess.run(
            [updater, "-f", "-t", "-q", str(theme_dir)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
