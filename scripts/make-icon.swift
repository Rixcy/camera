// Renders the 3D app icon into an .iconset directory for `iconutil`.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit
import Metal
import SceneKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

func srgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> NSColor {
    NSColor(srgbRed: r, green: g, blue: b, alpha: a)
}

func pbr(
    _ color: NSColor,
    roughness: CGFloat = 0.35,
    metalness: CGFloat = 0.0,
    clearCoat: CGFloat = 0.0
) -> SCNMaterial {
    let material = SCNMaterial()
    material.lightingModel = .physicallyBased
    material.diffuse.contents = color
    material.roughness.contents = roughness
    material.metalness.contents = metalness
    if clearCoat > 0 {
        material.clearCoat.contents = clearCoat
        material.clearCoatRoughness.contents = 0.08
    }
    return material
}

func smoothRoundedRect(_ rect: NSRect, radius: CGFloat) -> NSBezierPath {
    let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    path.flatness = 0.002
    return path
}

func makeStudioEnvironment() -> NSImage {
    NSImage(size: NSSize(width: 256, height: 128), flipped: false) { rect in
        NSGradient(colors: [
            srgb(0.06, 0.08, 0.12),
            srgb(0.16, 0.20, 0.28),
            srgb(0.46, 0.56, 0.70),
        ])!.draw(in: rect, angle: 90)
        srgb(1.0, 0.96, 0.92, 0.85).setFill()
        NSBezierPath(ovalIn: NSRect(x: 36, y: 74, width: 96, height: 32)).fill()
        srgb(0.62, 0.80, 1.0, 0.55).setFill()
        NSBezierPath(ovalIn: NSRect(x: 165, y: 80, width: 65, height: 24)).fill()
        return true
    }
}

func buildIconScene() -> (SCNScene, SCNNode) {
    let scene = SCNScene()
    scene.background.contents = NSColor.clear
    scene.lightingEnvironment.contents = makeStudioEnvironment()
    scene.lightingEnvironment.intensity = 1.4

    let iconGroup = SCNNode()
    iconGroup.eulerAngles = SCNVector3(-0.06, 0.08, 0)

    // Dark anodized aluminum squircle tile matching the macOS icon grid.
    let tileSize: CGFloat = 2.15
    let tilePath = smoothRoundedRect(
        NSRect(x: -tileSize / 2, y: -tileSize / 2, width: tileSize, height: tileSize),
        radius: tileSize * 0.225
    )
    let tileGeo = SCNShape(path: tilePath, extrusionDepth: 0.38)
    tileGeo.chamferRadius = 0.09
    tileGeo.chamferProfile = smoothRoundedRect(NSRect(x: 0, y: 0, width: 1, height: 1), radius: 0.45)
    tileGeo.firstMaterial = pbr(srgb(0.11, 0.13, 0.17), roughness: 0.26, metalness: 0.72, clearCoat: 0.55)
    iconGroup.addChildNode(SCNNode(geometry: tileGeo))

    // Sculpted satin-white camera body.
    let bodyMat = pbr(srgb(0.90, 0.92, 0.95), roughness: 0.28, metalness: 0.08, clearCoat: 0.6)
    let bodyPath = smoothRoundedRect(NSRect(x: -0.62, y: -0.44, width: 1.24, height: 0.84), radius: 0.18)
    let bodyGeo = SCNShape(path: bodyPath, extrusionDepth: 0.18)
    bodyGeo.chamferRadius = 0.045
    bodyGeo.firstMaterial = bodyMat
    let bodyNode = SCNNode(geometry: bodyGeo)
    bodyNode.position = SCNVector3(0, -0.04, 0.20)
    iconGroup.addChildNode(bodyNode)

    // Camera viewfinder hump.
    let humpPath = smoothRoundedRect(NSRect(x: -0.25, y: 0.30, width: 0.50, height: 0.26), radius: 0.09)
    let humpGeo = SCNShape(path: humpPath, extrusionDepth: 0.15)
    humpGeo.chamferRadius = 0.035
    humpGeo.firstMaterial = bodyMat
    let humpNode = SCNNode(geometry: humpGeo)
    humpNode.position = SCNVector3(0, -0.04, 0.19)
    iconGroup.addChildNode(humpNode)

    // Outer anodized lens barrel and chamfered chrome ring.
    let barrel = SCNNode(geometry: SCNCylinder(radius: 0.31, height: 0.15))
    barrel.geometry?.firstMaterial = pbr(srgb(0.16, 0.18, 0.23), roughness: 0.22, metalness: 0.88)
    barrel.eulerAngles.x = .pi / 2
    barrel.position = SCNVector3(0, -0.04, 0.32)
    iconGroup.addChildNode(barrel)

    let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.265, pipeRadius: 0.024))
    ring.geometry?.firstMaterial = pbr(srgb(0.76, 0.79, 0.85), roughness: 0.14, metalness: 0.95)
    ring.eulerAngles.x = .pi / 2
    ring.position = SCNVector3(0, -0.04, 0.39)
    iconGroup.addChildNode(ring)

    // Optical interior, aperture ring, and curved sapphire glass dome.
    let lensBack = SCNNode(geometry: SCNCylinder(radius: 0.24, height: 0.04))
    lensBack.geometry?.firstMaterial = pbr(srgb(0.02, 0.04, 0.09), roughness: 0.05, metalness: 0.25, clearCoat: 1.0)
    lensBack.eulerAngles.x = .pi / 2
    lensBack.position = SCNVector3(0, -0.04, 0.38)
    iconGroup.addChildNode(lensBack)

    let innerRing = SCNNode(geometry: SCNTorus(ringRadius: 0.14, pipeRadius: 0.012))
    innerRing.geometry?.firstMaterial = pbr(srgb(0.14, 0.24, 0.42), roughness: 0.12, metalness: 0.85)
    innerRing.eulerAngles.x = .pi / 2
    innerRing.position = SCNVector3(0, -0.04, 0.405)
    iconGroup.addChildNode(innerRing)

    let glassMat = pbr(srgb(0.09, 0.22, 0.48), roughness: 0.04, metalness: 0.15, clearCoat: 1.0)
    glassMat.transparency = 0.68
    let dome = SCNNode(geometry: SCNSphere(radius: 0.24))
    dome.scale = SCNVector3(1.0, 1.0, 0.30)
    dome.geometry?.firstMaterial = glassMat
    dome.position = SCNVector3(0, -0.04, 0.37)
    iconGroup.addChildNode(dome)

    // Optical coating highlight glints.
    let glint1 = SCNNode(geometry: SCNSphere(radius: 0.042))
    let glintMat1 = SCNMaterial()
    glintMat1.lightingModel = .constant
    glintMat1.diffuse.contents = srgb(0.65, 0.88, 1.0, 0.92)
    glint1.geometry?.firstMaterial = glintMat1
    glint1.position = SCNVector3(-0.08, 0.04, 0.442)
    iconGroup.addChildNode(glint1)

    let glint2 = SCNNode(geometry: SCNSphere(radius: 0.020))
    let glintMat2 = SCNMaterial()
    glintMat2.lightingModel = .constant
    glintMat2.diffuse.contents = srgb(0.62, 0.50, 1.0, 0.88)
    glint2.geometry?.firstMaterial = glintMat2
    glint2.position = SCNVector3(0.075, -0.10, 0.438)
    iconGroup.addChildNode(glint2)

    // Subtle emerald macOS camera-active indicator dot.
    let dot = SCNNode(geometry: SCNSphere(radius: 0.040))
    let dotMat = pbr(srgb(0.20, 0.86, 0.48), roughness: 0.15, clearCoat: 1.0)
    dotMat.emission.contents = srgb(0.14, 0.78, 0.40)
    dot.geometry?.firstMaterial = dotMat
    dot.position = SCNVector3(0.41, 0.18, 0.31)
    iconGroup.addChildNode(dot)

    scene.rootNode.addChildNode(iconGroup)

    let key = SCNNode()
    key.light = SCNLight()
    key.light?.type = .directional
    key.light?.color = srgb(1.0, 0.98, 0.96)
    key.light?.intensity = 1050
    key.position = SCNVector3(-2.5, 3.2, 3.5)
    key.look(at: SCNVector3Zero)
    scene.rootNode.addChildNode(key)

    let rim = SCNNode()
    rim.light = SCNLight()
    rim.light?.type = .directional
    rim.light?.color = srgb(0.58, 0.80, 1.0)
    rim.light?.intensity = 680
    rim.position = SCNVector3(2.8, -1.5, 2.2)
    rim.look(at: SCNVector3Zero)
    scene.rootNode.addChildNode(rim)

    let camera = SCNNode()
    camera.camera = SCNCamera()
    camera.camera?.fieldOfView = 32
    camera.camera?.wantsHDR = true
    camera.camera?.bloomIntensity = 0.12
    camera.position = SCNVector3(0, 0, 4.9)
    scene.rootNode.addChildNode(camera)

    return (scene, camera)
}

func renderMasterIcon(size: Int) -> NSImage {
    if let device = MTLCreateSystemDefaultDevice() {
        let (scene, camera) = buildIconScene()
        let renderer = SCNRenderer(device: device, options: nil)
        renderer.scene = scene
        renderer.pointOfView = camera
        renderer.autoenablesDefaultLighting = false
        return renderer.snapshot(
            atTime: 0,
            with: CGSize(width: size, height: size),
            antialiasingMode: .multisampling4X
        )
    }

    // Fallback when Metal is unavailable (e.g. headless environments without a GPU).
    let edge = CGFloat(size)
    return NSImage(size: NSSize(width: edge, height: edge), flipped: false) { _ in
        let inset = edge * 0.1
        let tile = NSRect(x: inset, y: inset, width: edge - inset * 2, height: edge - inset * 2)
        let shape = NSBezierPath(roundedRect: tile, xRadius: tile.width * 0.225, yRadius: tile.width * 0.225)
        NSGradient(
            starting: srgb(0.20, 0.22, 0.26),
            ending: srgb(0.07, 0.08, 0.10)
        )!.draw(in: shape, angle: -90)
        let config = NSImage.SymbolConfiguration(pointSize: tile.width * 0.42, weight: .medium)
            .applying(.init(paletteColors: [.white]))
        if let symbol = NSImage(systemSymbolName: "camera.fill", accessibilityDescription: nil)?
            .withSymbolConfiguration(config) {
            let s = symbol.size
            symbol.draw(in: NSRect(x: tile.midX - s.width / 2, y: tile.midY - s.height / 2, width: s.width, height: s.height))
        }
        return true
    }
}

func pngData(from image: NSImage, pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    context.imageInterpolation = .high
    NSGraphicsContext.current = context
    image.draw(
        in: NSRect(x: 0, y: 0, width: pixels, height: pixels),
        from: .zero,
        operation: .copy,
        fraction: 1.0
    )
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let master = renderMasterIcon(size: 1024)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = scale == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
        try pngData(from: master, pixels: points * scale).write(to: output.appendingPathComponent(name))
    }
}
