import SwiftUI
import SceneKit

@main
struct SpaceShooter3DApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView().ignoresSafeArea()
        }
    }
}

final class GameHost: ObservableObject {
    @Published var score = 0
    @Published var lives = 3
    @Published var isGameOver = false
    let scene: GameScene3D

    init() {
        scene = GameScene3D()
        scene.host = self
    }

    func restart() {
        score = 0
        lives = 3
        isGameOver = false
        scene.restart()
    }

    func addScore(_ n: Int) { score += n }

    func loseLife() {
        lives -= 1
        if lives <= 0 { isGameOver = true }
    }
}

struct ContentView: View {
    @StateObject private var host = GameHost()

    var body: some View {
        ZStack {
            GameView(host: host)
            HUDView(host: host)
        }
        .background(Color.black)
    }
}

struct GameView: UIViewRepresentable {
    let host: GameHost

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = host.scene
        view.pointOfView = host.scene.cameraNode
        view.delegate = host.scene
        view.isPlaying = true
        view.rendersContinuously = true
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.backgroundColor = .black
        view.autoenablesDefaultLighting = false
        let pan = UIPanGestureRecognizer(target: context.coordinator,
                                        action: #selector(Coordinator.handlePan(_:)))
        view.addGestureRecognizer(pan)
        context.coordinator.scene = host.scene
        context.coordinator.view = view
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject {
        weak var scene: GameScene3D?
        weak var view: SCNView?

        @objc func handlePan(_ g: UIPanGestureRecognizer) {
            guard let view, let scene else { return }
            let p = g.location(in: view)
            let size = view.bounds.size
            guard size.width > 0, size.height > 0 else { return }
            let nx = Float((p.x / size.width - 0.5) * 2)
            let ny = Float((0.5 - p.y / size.height) * 2)
            scene.movePlayer(normalizedX: nx, normalizedY: ny)
        }
    }
}

struct HUDView: View {
    @ObservedObject var host: GameHost

    var body: some View {
        VStack {
            HStack {
                Text("ĐIỂM \(host.score)")
                    .font(.system(size: 18, weight: .heavy, design: .monospaced))
                    .foregroundStyle(.white)
                Spacer()
                Text(String(repeating: "♥", count: max(0, host.lives)))
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(.red)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            Spacer()
        }
        .overlay {
            if host.isGameOver {
                VStack(spacing: 18) {
                    Text("GAME OVER")
                        .font(.system(size: 34, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                    Text("ĐIỂM: \(host.score)")
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.8))
                    Button(action: host.restart) {
                        Text("CHƠI LẠI")
                            .font(.system(size: 18, weight: .heavy))
                            .padding(.horizontal, 28).padding(.vertical, 12)
                            .background(Color.cyan.opacity(0.85), in: Capsule())
                            .foregroundStyle(.black)
                    }
                }
                .padding(32)
                .background(.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 24))
            }
        }
        .allowsHitTesting(host.isGameOver)
    }
}
