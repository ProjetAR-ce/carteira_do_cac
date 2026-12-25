import Flutter
import UIKit

/// Cobre o conteúdo do app no seletor de apps: a miniatura mostra só o fundo e
/// o nome, nunca documentos ou dados de armas.
class SceneDelegate: FlutterSceneDelegate {
  private var cover: UIView?

  override init() {
    super.init()
    let center = NotificationCenter.default
    center.addObserver(
      self, selector: #selector(showCover(_:)),
      name: UIScene.willDeactivateNotification, object: nil)
    center.addObserver(
      self, selector: #selector(hideCover),
      name: UIScene.didActivateNotification, object: nil)
  }

  @objc private func showCover(_ notification: Notification) {
    guard cover == nil,
      let scene = notification.object as? UIWindowScene,
      let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first
    else { return }

    let view = UIView(frame: window.bounds)
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.backgroundColor = UIColor(red: 0x1F / 255, green: 0x30 / 255, blue: 0x23 / 255, alpha: 1)

    let label = UILabel()
    label.text = "Carteira do CAC"
    label.textColor = .white
    label.font = .systemFont(ofSize: 24, weight: .semibold)
    label.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(label)
    NSLayoutConstraint.activate([
      label.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
    ])

    window.addSubview(view)
    cover = view
  }

  @objc private func hideCover() {
    cover?.removeFromSuperview()
    cover = nil
  }
}
