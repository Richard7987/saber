import Flutter
import UIKit
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// Registers all pubspec-referenced Flutter plugins in the given registry
  static func registerPlugins(with registry: FlutterPluginRegistry) {
    GeneratedPluginRegistrant.register(with: registry)
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      // The following code will be called upon WorkmanagerPlugin's registration.
      AppDelegate.registerPlugins(with: registry)
    }

    // At least 12 hours between background fetches
    UIApplication.shared.setMinimumBackgroundFetchInterval(TimeInterval(12 * 60 * 60))

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    AppDelegate.registerPlugins(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PencilInteractionPlugin") {
      PencilInteractionPlugin.register(with: registrar)
    }
  }
}

/// Forwards Apple Pencil double-tap and squeeze gestures to
/// `lib/data/pencil_interaction.dart`, along with the action the user
/// chose for them in the system settings.
class PencilInteractionPlugin: NSObject, FlutterPlugin, UIPencilInteractionDelegate {
  private let channel: FlutterMethodChannel
  private weak var registrar: FlutterPluginRegistrar?
  private var interaction: UIPencilInteraction?

  init(channel: FlutterMethodChannel, registrar: FlutterPluginRegistrar) {
    self.channel = channel
    self.registrar = registrar
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "saber/pencil_interaction",
      binaryMessenger: registrar.messenger()
    )
    let instance = PencilInteractionPlugin(channel: channel, registrar: registrar)
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "start":
      result(attachInteraction())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Attached lazily because the Flutter view doesn't exist yet
  /// when the plugin is registered.
  private func attachInteraction() -> Bool {
    if interaction != nil { return true }
    guard let view = registrar?.viewController?.view else { return false }

    let interaction = UIPencilInteraction()
    interaction.delegate = self
    view.addInteraction(interaction)
    self.interaction = interaction
    return true
  }

  // Before iOS 17.5
  func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
    send(gesture: "doubleTap", action: UIPencilInteraction.preferredTapAction)
  }

  // iOS 17.5 and later (replaces pencilInteractionDidTap)
  @available(iOS 17.5, *)
  func pencilInteraction(
    _ interaction: UIPencilInteraction,
    didReceiveTap tap: UIPencilInteraction.Tap
  ) {
    send(gesture: "doubleTap", action: UIPencilInteraction.preferredTapAction)
  }

  // Apple Pencil Pro
  @available(iOS 17.5, *)
  func pencilInteraction(
    _ interaction: UIPencilInteraction,
    didReceiveSqueeze squeeze: UIPencilInteraction.Squeeze
  ) {
    guard squeeze.phase == .ended else { return }
    send(gesture: "squeeze", action: UIPencilInteraction.preferredSqueezeAction)
  }

  private func send(gesture: String, action: UIPencilPreferredAction) {
    channel.invokeMethod(
      "onGesture",
      arguments: ["gesture": gesture, "action": Self.name(of: action)]
    )
  }

  private static func name(of action: UIPencilPreferredAction) -> String {
    switch action {
    case .switchEraser: return "switchEraser"
    case .switchPrevious: return "switchPrevious"
    case .showColorPalette: return "showColorPalette"
    case .ignore: return "ignore"
    default: break
    }
    if #available(iOS 17.5, *) {
      switch action {
      case .showInkAttributes: return "showInkAttributes"
      case .showContextualPalette: return "showContextualPalette"
      case .runSystemShortcut: return "runSystemShortcut"
      default: break
      }
    }
    return "ignore"
  }
}
