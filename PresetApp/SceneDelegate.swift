import UIKit

/// Owns the scene's window; RootShell continues to own navigation and page composition.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = SplashViewController { [weak self] in
            self?.window?.rootViewController = RootShell()
        }
        self.window = window
        window.makeKeyAndVisible()
    }
}
