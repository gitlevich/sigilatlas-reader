#!/usr/bin/env swift

import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: make-icon.swift <output.icns>\n".utf8))
    exit(64)
}

let outputURL = URL(fileURLWithPath: CommandLine.arguments[1])
let workingDirectory = outputURL.deletingLastPathComponent()
let iconsetURL = workingDirectory.appendingPathComponent("MarkupIcon.iconset")
let fileManager = FileManager.default

try? fileManager.removeItem(at: iconsetURL)
try fileManager.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

struct IconSlot {
    let points: Int
    let scale: Int

    var pixels: Int { points * scale }
    var filename: String {
        scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
    }
}

let slots = [
    IconSlot(points: 16, scale: 1),
    IconSlot(points: 16, scale: 2),
    IconSlot(points: 32, scale: 1),
    IconSlot(points: 32, scale: 2),
    IconSlot(points: 128, scale: 1),
    IconSlot(points: 128, scale: 2),
    IconSlot(points: 256, scale: 1),
    IconSlot(points: 256, scale: 2),
    IconSlot(points: 512, scale: 1),
    IconSlot(points: 512, scale: 2)
]

for slot in slots {
    let image = drawIcon(size: CGFloat(slot.pixels))
    let destination = iconsetURL.appendingPathComponent(slot.filename)
    try writePNG(image, to: destination)
}

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", "-o", outputURL.path, iconsetURL.path]
try process.run()
process.waitUntilExit()

guard process.terminationStatus == 0 else {
    FileHandle.standardError.write(Data("iconutil failed\n".utf8))
    exit(Int32(process.terminationStatus))
}

try? fileManager.removeItem(at: iconsetURL)

func drawIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    NSColor.clear.setFill()
    rect.fill()

    let radius = size * 0.2
    let inset = size * 0.07
    let tile = NSBezierPath(
        roundedRect: rect.insetBy(dx: inset, dy: inset),
        xRadius: radius,
        yRadius: radius
    )

    NSColor(calibratedRed: 0.96, green: 0.95, blue: 0.91, alpha: 1).setFill()
    tile.fill()

    NSColor(calibratedRed: 0.14, green: 0.42, blue: 0.54, alpha: 1).setStroke()
    tile.lineWidth = max(1, size * 0.018)
    tile.stroke()

    let foldSize = size * 0.22
    let fold = NSBezierPath()
    fold.move(to: NSPoint(x: size - inset - foldSize, y: size - inset))
    fold.line(to: NSPoint(x: size - inset, y: size - inset))
    fold.line(to: NSPoint(x: size - inset, y: size - inset - foldSize))
    fold.close()
    NSColor(calibratedRed: 0.79, green: 0.86, blue: 0.86, alpha: 1).setFill()
    fold.fill()

    let markRect = rect.insetBy(dx: size * 0.22, dy: size * 0.24)
    let paragraphStyle = NSMutableParagraphStyle()
    paragraphStyle.alignment = .center
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size * 0.42, weight: .semibold),
        .foregroundColor: NSColor(calibratedRed: 0.12, green: 0.16, blue: 0.17, alpha: 1),
        .paragraphStyle: paragraphStyle
    ]
    "M".draw(in: markRect, withAttributes: attributes)

    image.unlockFocus()
    return image
}

func writePNG(_ image: NSImage, to url: URL) throws {
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let data = bitmap.representation(using: .png, properties: [:])
    else {
        throw NSError(domain: "MarkupIcon", code: 1)
    }

    try data.write(to: url)
}
