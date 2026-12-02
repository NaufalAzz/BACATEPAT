import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BacaAlphabetAudio") {
      AlphabetAudioPlugin.register(with: registrar)
    }
  }
}

final class AlphabetAudioPlugin: NSObject, FlutterPlugin, AVAudioPlayerDelegate {
  private let channel: FlutterMethodChannel
  private let registrar: FlutterPluginRegistrar
  private var player: AVAudioPlayer?
  private var request: Int = 0

  private init(channel: FlutterMethodChannel, registrar: FlutterPluginRegistrar) {
    self.channel = channel
    self.registrar = registrar
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "bacatepat/alphabet_audio", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(AlphabetAudioPlugin(channel: channel, registrar: registrar), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "stop" { stop(); result(nil); return }
    guard call.method == "play" else { result(FlutterMethodNotImplemented); return }
    stop()
    guard let args = call.arguments as? [String: Any], let asset = args["asset"] as? String,
          let id = args["request"] as? Int,
          asset.range(of: "^assets/audio/alphabet/((letters|words)/[a-z]|(teacher/)?[a-z](-word)?)\\.mp3$", options: .regularExpression) != nil,
          let path = Bundle.main.path(forResource: registrar.lookupKey(forAsset: asset), ofType: nil)
    else { result(FlutterError(code: "invalid_asset", message: "Recording not bundled", details: nil)); return }
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
      try AVAudioSession.sharedInstance().setActive(true)
      let audio = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
      player = audio
      request = id
      audio.delegate = self
      guard audio.play() else { throw NSError(domain: "AlphabetAudio", code: 1) }
      channel.invokeMethod("started", arguments: id)
      result(nil)
    } catch { stop(); result(FlutterError(code: "playback_failed", message: error.localizedDescription, details: nil)) }
  }

  private func stop() {
    player?.stop()
    player = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    guard self.player === player else { return }
    stop()
    if flag {
      channel.invokeMethod("completed", arguments: request)
    } else {
      channel.invokeMethod("failed", arguments: ["request": request, "code": "ios-playback-failed"])
    }
  }

  func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
    guard self.player === player else { return }
    stop()
    channel.invokeMethod("failed", arguments: ["request": request, "code": "ios-decode-failed"])
  }
}
