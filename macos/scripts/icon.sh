#!/bin/bash
# Makes Resources/AppIcon.icns from Resources/AppIcon.svg. Run it after changing the drawing.
set -euo pipefail
cd "$(dirname "$0")/../Resources"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/AppIcon.iconset"
cat > "$work/render.swift" <<'SWIFT'
import AppKit
let image = NSImage(contentsOfFile: CommandLine.arguments[1])!
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        image.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try! bitmap.representation(using: .png, properties: [:])!
            .write(to: URL(fileURLWithPath: CommandLine.arguments[2]).appending(path: name))
    }
}
SWIFT
swiftc "$work/render.swift" -o "$work/render"
"$work/render" AppIcon.svg "$work/AppIcon.iconset"
iconutil -c icns "$work/AppIcon.iconset" -o AppIcon.icns
