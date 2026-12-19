#if DEBUG
import AppKit
import Metal
import SceneKit

/// A native 3D studio desk scene standing in for the camera feed in the
/// README screenshots. Both shots render the same room from different camera
/// positions, giving real perspective, parallax, and depth of field the way a
/// laptop camera looks next to a wider display camera.
enum ScreenshotScene {
    private static let size = NSSize(width: 1440, height: 960)

    static func closeUp() -> NSImage { render(camera: .closeUp) }
    static func wide() -> NSImage { render(camera: .wide) }

    private enum Framing {
        case closeUp
        case wide
    }

    private static func render(camera framing: Framing) -> NSImage {
        guard let device = MTLCreateSystemDefaultDevice() else {
            return fallbackImage()
        }
        let scene = buildScene()
        let cameraNode = makeCamera(for: framing)
        scene.rootNode.addChildNode(cameraNode)

        let renderer = SCNRenderer(device: device, options: nil)
        renderer.scene = scene
        renderer.pointOfView = cameraNode
        renderer.autoenablesDefaultLighting = false

        return renderer.snapshot(
            atTime: 0,
            with: size,
            antialiasingMode: .multisampling4X
        )
    }

    // MARK: Scene

    private static func buildScene() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = srgb(0.84, 0.78, 0.72)
        scene.lightingEnvironment.contents = makeStudioEnvironment()
        scene.lightingEnvironment.intensity = 0.95

        let root = scene.rootNode
        addRoom(to: root)
        addShelfAndProps(to: root)
        addDeskAndMug(to: root)
        addCharacter(to: root)
        addLighting(to: root)
        return scene
    }

    private static func addRoom(to root: SCNNode) {
        let wall = SCNNode(geometry: SCNBox(width: 10.0, height: 6.0, length: 0.2, chamferRadius: 0))
        wall.geometry?.firstMaterial = pbr(srgb(0.88, 0.82, 0.76), roughness: 0.95)
        wall.position = SCNVector3(0, 0.8, -1.65)
        root.addChildNode(wall)

        let windowGroup = SCNNode()
        windowGroup.position = SCNVector3(-2.12, 0.98, -1.52)
        let frameMaterial = pbr(srgb(0.68, 0.58, 0.48), roughness: 0.72)
        let frame = SCNNode(geometry: SCNBox(width: 1.56, height: 2.06, length: 0.14, chamferRadius: 0.03))
        frame.geometry?.firstMaterial = frameMaterial
        windowGroup.addChildNode(frame)

        let skyImage = NSImage(size: NSSize(width: 128, height: 256), flipped: false) { rect in
            NSGradient(colors: [
                srgb(0.98, 0.73, 0.50),
                srgb(0.84, 0.79, 0.88),
                srgb(0.42, 0.60, 0.86),
            ])!.draw(in: rect, angle: 90)
            return true
        }
        let glassMaterial = SCNMaterial()
        glassMaterial.lightingModel = .constant
        glassMaterial.diffuse.contents = skyImage
        let glass = SCNNode(geometry: SCNPlane(width: 1.38, height: 1.88))
        glass.geometry?.firstMaterial = glassMaterial
        glass.position = SCNVector3(0, 0, 0.072)
        windowGroup.addChildNode(glass)

        let verticalMullion = SCNNode(geometry: SCNBox(width: 0.055, height: 1.90, length: 0.05, chamferRadius: 0.01))
        verticalMullion.geometry?.firstMaterial = frameMaterial
        verticalMullion.position = SCNVector3(0, 0, 0.08)
        windowGroup.addChildNode(verticalMullion)

        let horizontalMullion = SCNNode(geometry: SCNBox(width: 1.40, height: 0.055, length: 0.05, chamferRadius: 0.01))
        horizontalMullion.geometry?.firstMaterial = frameMaterial
        horizontalMullion.position = SCNVector3(0, 0.05, 0.08)
        windowGroup.addChildNode(horizontalMullion)

        root.addChildNode(windowGroup)
    }

    private static func addShelfAndProps(to root: SCNNode) {
        let shelf = SCNNode(geometry: SCNBox(width: 1.65, height: 0.08, length: 0.38, chamferRadius: 0.02))
        shelf.geometry?.firstMaterial = pbr(srgb(0.60, 0.45, 0.32), roughness: 0.56)
        shelf.position = SCNVector3(1.98, 0.55, -1.36)
        root.addChildNode(shelf)

        let books: [(CGFloat, CGFloat, CGFloat, NSColor, CGFloat)] = [
            (1.38, 0.13, 0.44, srgb(0.22, 0.31, 0.43), 0.0),
            (1.53, 0.11, 0.38, srgb(0.72, 0.41, 0.29), 0.0),
            (1.66, 0.14, 0.48, srgb(0.80, 0.62, 0.33), 0.0),
            (1.84, 0.11, 0.39, srgb(0.28, 0.43, 0.37), -0.14),
        ]
        for (x, width, height, color, tilt) in books {
            let book = SCNNode(geometry: SCNBox(width: width, height: height, length: 0.26, chamferRadius: 0.018))
            book.geometry?.firstMaterial = pbr(color, roughness: 0.74)
            book.position = SCNVector3(x, 0.59 + height / 2, -1.36)
            book.eulerAngles.z = tilt
            root.addChildNode(book)
        }

        let potNode = SCNNode()
        potNode.position = SCNVector3(2.40, 0.59, -1.34)
        let pot = SCNNode(geometry: SCNCylinder(radius: 0.16, height: 0.28))
        pot.geometry?.firstMaterial = pbr(srgb(0.72, 0.40, 0.27), roughness: 0.70)
        pot.position = SCNVector3(0, 0.14, 0)
        potNode.addChildNode(pot)

        let potRim = SCNNode(geometry: SCNTorus(ringRadius: 0.16, pipeRadius: 0.024))
        potRim.geometry?.firstMaterial = pbr(srgb(0.74, 0.42, 0.29), roughness: 0.68)
        potRim.position = SCNVector3(0, 0.27, 0)
        potNode.addChildNode(potRim)

        let darkLeaf = pbr(srgb(0.22, 0.45, 0.31), roughness: 0.36, clearCoat: 0.30)
        let lightLeaf = pbr(srgb(0.29, 0.53, 0.36), roughness: 0.40, clearCoat: 0.25)
        let leaves: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = [
            (0.0, 0.42, 0.02, 0.0, 0.1, true),
            (-0.14, 0.38, 0.05, 0.45, 0.2, false),
            (0.15, 0.37, 0.04, -0.45, 0.18, false),
            (-0.08, 0.48, -0.05, 0.22, -0.2, true),
            (0.09, 0.46, -0.04, -0.25, -0.15, true),
        ]
        for (x, y, z, roll, pitch, useDark) in leaves {
            let leaf = SCNNode(geometry: SCNSphere(radius: 0.135))
            leaf.scale = SCNVector3(0.74, 1.35, 0.36)
            leaf.geometry?.firstMaterial = useDark ? darkLeaf : lightLeaf
            leaf.position = SCNVector3(x, y, z)
            leaf.eulerAngles = SCNVector3(pitch, 0, roll)
            potNode.addChildNode(leaf)
        }
        root.addChildNode(potNode)
    }

    private static func addDeskAndMug(to root: SCNNode) {
        let desk = SCNNode(geometry: SCNBox(width: 8.0, height: 0.85, length: 1.6, chamferRadius: 0.04))
        desk.geometry?.firstMaterial = pbr(srgb(0.54, 0.40, 0.30), roughness: 0.52, clearCoat: 0.12)
        desk.position = SCNVector3(0, -1.32, 0.55)
        root.addChildNode(desk)

        let mugGroup = SCNNode()
        mugGroup.position = SCNVector3(-1.12, -0.90, 0.28)
        mugGroup.eulerAngles.y = 0.35
        let mugMaterial = pbr(srgb(0.24, 0.39, 0.52), roughness: 0.24, clearCoat: 0.65)
        let mugBody = SCNNode(geometry: SCNCylinder(radius: 0.135, height: 0.29))
        mugBody.geometry?.firstMaterial = mugMaterial
        mugBody.position = SCNVector3(0, 0.145, 0)
        mugGroup.addChildNode(mugBody)

        let mugHandle = SCNNode(geometry: SCNTorus(ringRadius: 0.08, pipeRadius: 0.022))
        mugHandle.geometry?.firstMaterial = mugMaterial
        mugHandle.position = SCNVector3(0.135, 0.145, 0)
        mugHandle.eulerAngles.x = .pi / 2
        mugGroup.addChildNode(mugHandle)

        root.addChildNode(mugGroup)
    }

    private static func addCharacter(to root: SCNNode) {
        let character = SCNNode()
        character.position = SCNVector3(0, -0.94, -0.20)

        let skin = pbr(srgb(0.92, 0.74, 0.62), roughness: 0.58)
        let blush = pbr(srgb(0.90, 0.65, 0.58), roughness: 0.68)
        let hair = pbr(srgb(0.15, 0.13, 0.12), roughness: 0.48, clearCoat: 0.15)
        let sweater = pbr(srgb(0.17, 0.20, 0.26), roughness: 0.90)
        let collarMat = pbr(srgb(0.13, 0.15, 0.20), roughness: 0.92)
        let frameMetal = pbr(srgb(0.15, 0.15, 0.17), roughness: 0.25, metalness: 0.80)

        let torso = SCNNode(geometry: SCNCapsule(capRadius: 0.58, height: 1.80))
        torso.scale = SCNVector3(1.24, 0.95, 0.68)
        torso.geometry?.firstMaterial = sweater
        torso.position = SCNVector3(0, -0.04, -0.05)
        character.addChildNode(torso)

        let collar = SCNNode(geometry: SCNTorus(ringRadius: 0.23, pipeRadius: 0.052))
        collar.geometry?.firstMaterial = collarMat
        collar.position = SCNVector3(0, 0.78, 0.02)
        collar.scale = SCNVector3(1.05, 1.0, 0.88)
        character.addChildNode(collar)

        let neck = SCNNode(geometry: SCNCylinder(radius: 0.145, height: 0.34))
        neck.geometry?.firstMaterial = skin
        neck.position = SCNVector3(0, 0.92, 0.01)
        character.addChildNode(neck)

        let headGroup = SCNNode()
        headGroup.position = SCNVector3(0, 1.38, 0.04)
        headGroup.eulerAngles = SCNVector3(-0.02, 0.06, -0.02)

        let head = SCNNode(geometry: SCNCapsule(capRadius: 0.39, height: 0.96))
        head.scale = SCNVector3(1.0, 1.02, 0.94)
        head.geometry?.firstMaterial = skin
        headGroup.addChildNode(head)

        for side: CGFloat in [-1, 1] {
            let ear = SCNNode(geometry: SCNSphere(radius: 0.095))
            ear.scale = SCNVector3(0.68, 1.15, 0.62)
            ear.geometry?.firstMaterial = skin
            ear.position = SCNVector3(side * 0.38, -0.02, -0.02)
            headGroup.addChildNode(ear)
        }

        let nose = SCNNode(geometry: SCNSphere(radius: 0.046))
        nose.scale = SCNVector3(0.92, 1.12, 0.82)
        nose.geometry?.firstMaterial = skin
        nose.position = SCNVector3(0, -0.04, 0.37)
        headGroup.addChildNode(nose)

        let eyeMat = pbr(srgb(0.06, 0.06, 0.08), roughness: 0.05, clearCoat: 1.0)
        let catchlightMat = SCNMaterial()
        catchlightMat.lightingModel = .constant
        catchlightMat.diffuse.contents = NSColor.white

        let lensMat = pbr(srgb(0.95, 0.98, 1.0, 0.08), roughness: 0.03, metalness: 0.1, clearCoat: 1.0)
        lensMat.transparency = 0.08

        for side: CGFloat in [-1, 1] {
            let cheek = SCNNode(geometry: SCNSphere(radius: 0.065))
            cheek.scale = SCNVector3(1.2, 0.65, 0.25)
            cheek.geometry?.firstMaterial = blush
            cheek.position = SCNVector3(side * 0.21, -0.10, 0.335)
            headGroup.addChildNode(cheek)

            let eye = SCNNode(geometry: SCNSphere(radius: 0.043))
            eye.geometry?.firstMaterial = eyeMat
            eye.position = SCNVector3(side * 0.142, 0.035, 0.352)
            headGroup.addChildNode(eye)

            let catchlight = SCNNode(geometry: SCNSphere(radius: 0.013))
            catchlight.geometry?.firstMaterial = catchlightMat
            catchlight.position = SCNVector3(side * 0.142 - 0.014, 0.050, 0.391)
            headGroup.addChildNode(catchlight)

            let brow = SCNNode(geometry: SCNCapsule(capRadius: 0.015, height: 0.125))
            brow.geometry?.firstMaterial = hair
            brow.position = SCNVector3(side * 0.145, 0.145, 0.348)
            brow.eulerAngles = SCNVector3(0, 0, .pi / 2 + side * -0.09)
            headGroup.addChildNode(brow)

            let rim = SCNNode(geometry: SCNTorus(ringRadius: 0.112, pipeRadius: 0.011))
            rim.geometry?.firstMaterial = frameMetal
            rim.position = SCNVector3(side * 0.148, 0.035, 0.402)
            rim.eulerAngles.x = .pi / 2
            headGroup.addChildNode(rim)

            let lens = SCNNode(geometry: SCNCylinder(radius: 0.108, height: 0.006))
            lens.geometry?.firstMaterial = lensMat
            lens.position = SCNVector3(side * 0.148, 0.035, 0.402)
            lens.eulerAngles.x = .pi / 2
            headGroup.addChildNode(lens)

            let temple = SCNNode(geometry: SCNCapsule(capRadius: 0.009, height: 0.36))
            temple.geometry?.firstMaterial = frameMetal
            temple.position = SCNVector3(side * 0.31, 0.035, 0.24)
            temple.eulerAngles = SCNVector3(.pi / 2, side * -0.24, 0)
            headGroup.addChildNode(temple)
        }

        let bridge = SCNNode(geometry: SCNCapsule(capRadius: 0.010, height: 0.085))
        bridge.geometry?.firstMaterial = frameMetal
        bridge.position = SCNVector3(0, 0.048, 0.405)
        bridge.eulerAngles.z = .pi / 2
        headGroup.addChildNode(bridge)

        let smile = SCNNode(geometry: SCNTorus(ringRadius: 0.105, pipeRadius: 0.015))
        smile.geometry?.firstMaterial = pbr(srgb(0.58, 0.32, 0.28), roughness: 0.48)
        smile.position = SCNVector3(0, -0.145, 0.325)
        smile.eulerAngles = SCNVector3(.pi / 2 - 0.22, 0, 0)
        smile.scale = SCNVector3(1.0, 0.85, 0.72)
        headGroup.addChildNode(smile)

        let hairCap = SCNNode(geometry: SCNSphere(radius: 0.415))
        hairCap.scale = SCNVector3(1.04, 0.96, 1.00)
        hairCap.geometry?.firstMaterial = hair
        hairCap.position = SCNVector3(0, 0.16, -0.10)
        headGroup.addChildNode(hairCap)

        let tufts: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)] = [
            (-0.18, 0.35, 0.15, 0.21, 0.90, 0.62, 0.24),
            (0.06, 0.39, 0.16, 0.23, 1.18, 0.60, -0.16),
            (0.26, 0.31, 0.10, 0.17, 0.90, 0.66, -0.32),
            (-0.34, 0.18, 0.04, 0.14, 0.62, 1.02, 0.14),
            (0.35, 0.18, 0.04, 0.14, 0.62, 1.02, -0.14),
        ]
        for (x, y, z, radius, sx, sy, roll) in tufts {
            let tuft = SCNNode(geometry: SCNSphere(radius: radius))
            tuft.scale = SCNVector3(sx, sy, 0.80)
            tuft.geometry?.firstMaterial = hair
            tuft.position = SCNVector3(x, y, z)
            tuft.eulerAngles.z = roll
            headGroup.addChildNode(tuft)
        }

        character.addChildNode(headGroup)
        root.addChildNode(character)
    }

    private static func addLighting(to root: SCNNode) {
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.color = srgb(1.0, 0.93, 0.84)
        key.light?.intensity = 820
        key.light?.castsShadow = true
        key.light?.shadowRadius = 12
        key.light?.shadowSampleCount = 16
        key.light?.shadowColor = srgb(0.16, 0.12, 0.10, 0.32)
        key.position = SCNVector3(-3.0, 2.6, 3.0)
        key.look(at: SCNVector3(0, 0.3, 0))
        root.addChildNode(key)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .directional
        fill.light?.color = srgb(0.74, 0.84, 1.0)
        fill.light?.intensity = 340
        fill.position = SCNVector3(3.2, 1.2, 2.5)
        fill.look(at: SCNVector3(0, 0.3, 0))
        root.addChildNode(fill)

        let rim = SCNNode()
        rim.light = SCNLight()
        rim.light?.type = .directional
        rim.light?.color = srgb(1.0, 0.86, 0.68)
        rim.light?.intensity = 420
        rim.position = SCNVector3(-1.8, 2.2, -2.5)
        rim.look(at: SCNVector3(0, 0.5, 0))
        root.addChildNode(rim)
    }

    private static func makeCamera(for framing: Framing) -> SCNNode {
        let node = SCNNode()
        let camera = SCNCamera()
        camera.wantsHDR = true
        camera.bloomIntensity = 0.08
        camera.screenSpaceAmbientOcclusionIntensity = 0.75
        camera.screenSpaceAmbientOcclusionRadius = 0.35
        camera.wantsDepthOfField = true

        switch framing {
        case .closeUp:
            camera.fieldOfView = 35
            camera.focusDistance = 2.60
            camera.fStop = 2.4
            node.position = SCNVector3(0.05, 0.36, 2.45)
            node.look(at: SCNVector3(0, 0.33, -0.15))
        case .wide:
            camera.fieldOfView = 42
            camera.focusDistance = 3.90
            camera.fStop = 3.2
            node.position = SCNVector3(0, 0.42, 3.72)
            node.look(at: SCNVector3(0, 0.25, -0.15))
        }
        node.camera = camera
        return node
    }

    // MARK: Helpers

    private static func makeStudioEnvironment() -> NSImage {
        NSImage(size: NSSize(width: 256, height: 128), flipped: false) { rect in
            NSGradient(colors: [
                srgb(0.24, 0.21, 0.19),
                srgb(0.56, 0.50, 0.45),
                srgb(0.86, 0.80, 0.74),
            ])!.draw(in: rect, angle: 90)
            srgb(1.0, 0.94, 0.86, 0.65).setFill()
            NSBezierPath(ovalIn: NSRect(x: 38, y: 74, width: 92, height: 32)).fill()
            srgb(0.60, 0.78, 1.0, 0.40).setFill()
            NSBezierPath(ovalIn: NSRect(x: 165, y: 80, width: 65, height: 24)).fill()
            return true
        }
    }

    private static func pbr(
        _ color: NSColor,
        roughness: CGFloat = 0.65,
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

    private static func srgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> NSColor {
        NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }

    private static func fallbackImage() -> NSImage {
        NSImage(size: size, flipped: false) { rect in
            NSGradient(starting: srgb(0.88, 0.82, 0.76), ending: srgb(0.70, 0.60, 0.50))!
                .draw(in: rect, angle: -90)
            return true
        }
    }
}
#endif
