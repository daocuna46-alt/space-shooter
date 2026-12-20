import SceneKit
import UIKit

final class GameScene3D: SCNScene, SCNSceneRendererDelegate {

    weak var host: GameHost?

    let cameraNode = SCNNode()

    private let playerNode = SCNNode()
    private var bolts: [SCNNode] = []
    private var enemies: [SCNNode] = []
    private var stars: [SCNNode] = []
    private var lastTime: TimeInterval = 0
    private var spawnTimer: TimeInterval = 0
    private var fireTimer: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var playerTarget = SIMD2<Float>(0, 0)
    private var playerPos = SIMD2<Float>(0, 2)
    private var livesLeft = 3
    private var running = true
    private var difficulty: Float = 0

    private let hullMaterial: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(red: 0.72, green: 0.78, blue: 0.86, alpha: 1)
        m.metalness.contents = 0.85
        m.roughness.contents = 0.28
        return m
    }()

    private let wingMaterial: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(red: 0.16, green: 0.2, blue: 0.27, alpha: 1)
        m.metalness.contents = 0.9
        m.roughness.contents = 0.35
        return m
    }()

    private let glassMaterial: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(red: 0.05, green: 0.12, blue: 0.18, alpha: 1)
        m.metalness.contents = 0.4
        m.roughness.contents = 0.05
        m.emission.contents = UIColor(red: 0.0, green: 0.45, blue: 0.6, alpha: 1)
        m.emission.intensity = 0.4
        return m
    }()

    private let engineMaterial: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.cyan
        m.emission.contents = UIColor.cyan
        return m
    }()

    private let enemyMaterial: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = UIColor(red: 0.42, green: 0.08, blue: 0.1, alpha: 1)
        m.metalness.contents = 0.8
        m.roughness.contents = 0.3
        return m
    }()

    private let enemyGlow: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor.orange
        m.emission.contents = UIColor.orange
        return m
    }()

    private let boltMaterial: SCNMaterial = {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor(red: 0.4, green: 1.0, blue: 1.0, alpha: 1)
        m.emission.contents = UIColor(red: 0.4, green: 1.0, blue: 1.0, alpha: 1)
        return m
    }()

    override init() {
        super.init()
        setupScene()
    }

    required init?(coder: NSCoder) {
        fatalError("not supported")
    }

    private func setupScene() {
        background.contents = UIColor.black

        let camera = SCNCamera()
        camera.fieldOfView = 68
        camera.zNear = 0.1
        camera.zFar = 700
        camera.wantsHDR = true
        camera.bloomIntensity = 0.75
        camera.bloomThreshold = 0.72
        camera.bloomBlurRadius = 7
        camera.vignettingIntensity = 0.45
        camera.vignettingPower = 1.9
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 6.5, 18)
        cameraNode.eulerAngles = SCNVector3(-0.24, 0, 0)
        rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.24, green: 0.3, blue: 0.46, alpha: 1)
        ambient.light?.intensity = 380
        rootNode.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.color = UIColor(red: 1.0, green: 0.96, blue: 0.9, alpha: 1)
        key.light?.intensity = 950
        key.eulerAngles = SCNVector3(-0.9, 0.5, 0)
        rootNode.addChildNode(key)

        let rim = SCNNode()
        rim.light = SCNLight()
        rim.light?.type = .omni
        rim.light?.color = UIColor(red: 0.2, green: 0.75, blue: 1.0, alpha: 1)
        rim.light?.intensity = 620
        rim.position = SCNVector3(-6, 4, 8)
        rootNode.addChildNode(rim)

        addFloor()
        addStars()

        playerNode.addChildNode(makePlayerShip())
        playerNode.position = SCNVector3(0, 2, 0)
        rootNode.addChildNode(playerNode)
    }

    private func addFloor() {
        let plane = SCNPlane(width: 320, height: 320)
        let mat = SCNMaterial()
        mat.lightingModel = .constant
        mat.diffuse.contents = UIColor.black
        mat.emission.contents = gridTexture()
        mat.emission.wrapS = .repeat
        mat.emission.wrapT = .repeat
        mat.emission.contentsTransform = SCNMatrix4MakeScale(10, 10, 1)
        mat.transparency = 0.35
        plane.materials = [mat]
        let node = SCNNode(geometry: plane)
        node.eulerAngles.x = -.pi / 2
        node.position = SCNVector3(0, -9, -40)
        rootNode.addChildNode(node)
    }

    private func addStars() {
        let starGeometry = SCNSphere(radius: 0.09)
        let starMat = SCNMaterial()
        starMat.lightingModel = .constant
        starMat.diffuse.contents = UIColor.white
        starMat.emission.contents = UIColor.white
        starGeometry.materials = [starMat]
        for _ in 0..<220 {
            let node = SCNNode(geometry: starGeometry)
            node.position = SCNVector3(Float.random(in: -70...70),
                                       Float.random(in: -10...70),
                                       Float.random(in: -260...10))
            let s = Float.random(in: 0.4...1.6)
            node.scale = SCNVector3(s, s, s)
            stars.append(node)
            rootNode.addChildNode(node)
        }
    }

    private func makePlayerShip() -> SCNNode {
        let root = SCNNode()

        let fuselage = SCNBox(width: 0.9, height: 0.5, length: 2.6, chamferRadius: 0.18)
        fuselage.materials = [hullMaterial]
        root.addChildNode(SCNNode(geometry: fuselage))

        let nose = SCNCone(topRadius: 0.04, bottomRadius: 0.45, height: 1.2)
        nose.materials = [hullMaterial]
        let noseNode = SCNNode(geometry: nose)
        noseNode.eulerAngles.x = -.pi / 2
        noseNode.position = SCNVector3(0, 0, -1.75)
        root.addChildNode(noseNode)

        for side in [Float(-1), Float(1)] {
            let wing = SCNBox(width: 2.1, height: 0.08, length: 0.9, chamferRadius: 0.05)
            wing.materials = [wingMaterial]
            let wingNode = SCNNode(geometry: wing)
            wingNode.position = SCNVector3(side * 1.35, -0.05, 0.35)
            wingNode.eulerAngles = SCNVector3(0, side * 0.4, side * 0.18)
            root.addChildNode(wingNode)

            let tip = SCNBox(width: 0.12, height: 0.35, length: 0.5, chamferRadius: 0.04)
            tip.materials = [engineMaterial]
            let tipNode = SCNNode(geometry: tip)
            tipNode.position = SCNVector3(side * 2.3, 0, 0.55)
            root.addChildNode(tipNode)
        }

        let cockpit = SCNSphere(radius: 0.34)
        cockpit.materials = [glassMaterial]
        let cockpitNode = SCNNode(geometry: cockpit)
        cockpitNode.position = SCNVector3(0, 0.28, -0.35)
        cockpitNode.scale = SCNVector3(1, 0.6, 1.4)
        root.addChildNode(cockpitNode)

        for side in [Float(-0.22), Float(0.22)] {
            let eng = SCNCylinder(radius: 0.14, height: 0.5)
            eng.materials = [engineMaterial]
            let engNode = SCNNode(geometry: eng)
            engNode.eulerAngles.x = .pi / 2
            engNode.position = SCNVector3(side, 0, 1.35)
            root.addChildNode(engNode)
        }

        return root
    }

    private func makeEnemyShip() -> SCNNode {
        let root = SCNNode()

        let body = SCNCone(topRadius: 0.05, bottomRadius: 0.6, height: 1.9)
        body.materials = [enemyMaterial]
        let bodyNode = SCNNode(geometry: body)
        bodyNode.eulerAngles.x = .pi / 2
        root.addChildNode(bodyNode)

        let ring = SCNTorus(ringRadius: 0.55, pipeRadius: 0.07)
        ring.materials = [enemyGlow]
        let ringNode = SCNNode(geometry: ring)
        root.addChildNode(ringNode)

        let core = SCNSphere(radius: 0.2)
        core.materials = [enemyGlow]
        let coreNode = SCNNode(geometry: core)
        coreNode.position = SCNVector3(0, 0, 0.6)
        root.addChildNode(coreNode)

        root.runAction(.repeatForever(.rotateBy(x: 0, y: .pi, z: 0, duration: 2)))
        return root
    }

    private func fire() {
        let capsule = SCNCapsule(capRadius: 0.07, height: 1.3)
        capsule.materials = [boltMaterial]
        let bolt = SCNNode(geometry: capsule)
        bolt.eulerAngles.x = .pi / 2
        bolt.position = SCNVector3(playerPos.x, playerPos.y - 0.1, -1.8)
        rootNode.addChildNode(bolt)
        bolts.append(bolt)
    }

    private func spawnEnemy() {
        let node = makeEnemyShip()
        node.position = SCNVector3(Float.random(in: -11...11),
                                   Float.random(in: 1...9),
                                   -150)
        rootNode.addChildNode(node)
        enemies.append(node)
    }

    func movePlayer(normalizedX: Float, normalizedY: Float) {
        playerTarget = SIMD2(min(1, max(-1, normalizedX)), min(1, max(-1, normalizedY)))
    }

    func restart() {
        bolts.forEach { $0.removeFromParentNode() }
        enemies.forEach { $0.removeFromParentNode() }
        bolts.removeAll()
        enemies.removeAll()
        livesLeft = 3
        elapsed = 0
        running = true
        playerPos = SIMD2(0, 2)
        playerTarget = SIMD2(0, 0)
        playerNode.opacity = 1
    }

    private func loseLife() {
        livesLeft -= 1
        spawnExplosion(at: playerNode.position, color: .orange, count: 10)
        playerNode.runAction(.sequence([
            .fadeOut(duration: 0.08),
            .fadeIn(duration: 0.15),
            .fadeOut(duration: 0.08),
            .fadeIn(duration: 0.15)
        ]))
        DispatchQueue.main.async { [weak self] in
            self?.host?.loseLife()
        }
        if livesLeft <= 0 {
            running = false
            spawnExplosion(at: playerNode.position, color: .red, count: 40)
        }
    }

    private func spawnExplosion(at p: SCNVector3, color: UIColor, count: Int) {
        for _ in 0..<count {
            let sphere = SCNSphere(radius: 0.1)
            let mat = SCNMaterial()
            mat.lightingModel = .constant
            mat.diffuse.contents = color
            mat.emission.contents = color
            sphere.materials = [mat]
            let node = SCNNode(geometry: sphere)
            node.position = p
            rootNode.addChildNode(node)
            let dx = CGFloat.random(in: -2.5...2.5)
            let dy = CGFloat.random(in: -2.5...2.5)
            let dz = CGFloat.random(in: -2.5...2.5)
            let move = SCNAction.moveBy(x: dx, y: dy, z: dz, duration: 0.5)
            move.timingMode = .easeOut
            let fade = SCNAction.sequence([.wait(duration: 0.2), .fadeOut(duration: 0.3), .removeFromParentNode()])
            let shrink = SCNAction.scale(to: 0.15, duration: 0.5)
            node.runAction(.group([move, fade, shrink]))
        }
    }

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let dt: Float
        if lastTime == 0 { dt = 0 } else { dt = Float(time - lastTime) }
        lastTime = time
        guard running, dt > 0 else { return }

        elapsed += TimeInterval(dt)
        difficulty = min(1, Float(elapsed) / 120)

        updatePlayer(dt)
        updateStars(dt)
        updateBolts(dt)
        updateEnemies(dt)

        spawnTimer += TimeInterval(dt)
        let interval = max(0.45, 1.4 - Double(difficulty) * 0.9)
        if spawnTimer >= interval {
            spawnTimer = 0
            spawnEnemy()
        }

        fireTimer += TimeInterval(dt)
        if fireTimer >= 0.16 {
            fireTimer = 0
            fire()
        }

        cameraNode.position.x = playerPos.x * 0.12
    }

    private func updatePlayer(_ dt: Float) {
        let targetX = playerTarget.x * 10
        let targetY = playerTarget.y * 4 + 2
        let k = min(1, dt * 9)
        playerPos.x += (targetX - playerPos.x) * k
        playerPos.y += (targetY - playerPos.y) * k
        playerNode.position = SCNVector3(playerPos.x, playerPos.y, 0)
        playerNode.eulerAngles = SCNVector3(-0.05, (targetX - playerPos.x) * 0.04, (targetX - playerPos.x) * -0.09)
    }

    private func updateStars(_ dt: Float) {
        for s in stars {
            s.position.z += 26 * dt
            if s.position.z > 14 {
                s.position = SCNVector3(Float.random(in: -70...70),
                                        Float.random(in: -10...70),
                                        -260)
            }
        }
    }

    private func updateBolts(_ dt: Float) {
        var alive: [SCNNode] = []
        for b in bolts {
            b.position.z -= 95 * dt
            if b.position.z < -170 {
                b.removeFromParentNode()
            } else {
                alive.append(b)
            }
        }
        bolts = alive
    }

    private func updateEnemies(_ dt: Float) {
        let speed = 20 + difficulty * 22
        var alive: [SCNNode] = []
        for e in enemies {
            e.position.z += speed * dt
            var hit = false

            for (bi, b) in bolts.enumerated() {
                let dx = b.position.x - e.position.x
                let dy = b.position.y - e.position.y
                let dz = b.position.z - e.position.z
                if abs(dz) < 2.2 && dx * dx + dy * dy < 2.2 {
                    boltHit(boltIndex: bi, enemy: e)
                    hit = true
                    break
                }
            }
            if hit { continue }

            let dx = e.position.x - playerPos.x
            let dy = e.position.y - playerPos.y
            if e.position.z > -1.5 && dx * dx + dy * dy < 2.4 {
                spawnExplosion(at: e.position, color: .orange, count: 12)
                e.removeFromParentNode()
                loseLife()
                continue
            }
            if e.position.z > 8 {
                e.removeFromParentNode()
                loseLife()
                continue
            }
            alive.append(e)
        }
        enemies = alive
    }

    private func boltHit(boltIndex: Int, enemy: SCNNode) {
        let b = bolts[boltIndex]
        b.removeFromParentNode()
        bolts.remove(at: boltIndex)
        spawnExplosion(at: enemy.position, color: .orange, count: 14)
        enemy.removeFromParentNode()
        DispatchQueue.main.async { [weak self] in
            self?.host?.addScore(10)
        }
    }

    private func gridTexture() -> UIImage {
        let side: CGFloat = 512
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { ctx in
            let c = ctx.cgContext
            c.setFillColor(UIColor.black.cgColor)
            c.fill(CGRect(x: 0, y: 0, width: side, height: side))
            c.setStrokeColor(UIColor(red: 0.15, green: 0.65, blue: 0.9, alpha: 1).cgColor)
            c.setLineWidth(3)
            for i in stride(from: CGFloat(0), through: side, by: 64) {
                c.move(to: CGPoint(x: i, y: 0))
                c.addLine(to: CGPoint(x: i, y: side))
                c.move(to: CGPoint(x: 0, y: i))
                c.addLine(to: CGPoint(x: side, y: i))
            }
            c.strokePath()
        }
    }
}
