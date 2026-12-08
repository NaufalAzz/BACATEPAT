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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BacaReportExport") {
      ReportExportPlugin.register(with: registrar)
    }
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
    if call.method == "settings" {
      if let args = call.arguments as? [String: Any] {
        player?.volume = Float(max(0, min(1, (args["volume"] as? Double) ?? 1)))
        player?.rate = Float(max(0.5, min(1.5, (args["speed"] as? Double) ?? 1)))
      }
      result(nil); return
    }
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
      audio.enableRate = true
      audio.volume = Float(max(0, min(1, (args["volume"] as? Double) ?? 1)))
      audio.rate = Float(max(0.5, min(1.5, (args["speed"] as? Double) ?? 1)))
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

final class ReportExportPlugin: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  private let registrar: FlutterPluginRegistrar
  private var pending: FlutterResult?
  private var file: URL?
  init(_ registrar: FlutterPluginRegistrar) { self.registrar = registrar }
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "bacatepat/report_export", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(ReportExportPlugin(registrar), channel: channel)
  }
  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "save" else { result(FlutterMethodNotImplemented); return }
    guard pending == nil, let args = call.arguments as? [String: Any], let bytes = args["bytes"] as? FlutterStandardTypedData,
          bytes.data.count <= 10_000_000, let presenter = registrar.viewController() else {
      result(FlutterError(code:"export_unavailable",message:"Penyimpanan belum tersedia.",details:nil)); return
    }
    do {
      let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory:true)
      try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
      let name = ((args["name"] as? String) ?? "laporan.pdf") as NSString
      let url = directory.appendingPathComponent(name.lastPathComponent)
      try bytes.data.write(to:url,options:.atomic)
      file=url; pending=result
      let picker: UIDocumentPickerViewController
      if #available(iOS 14.0, *) { picker = UIDocumentPickerViewController(forExporting:[url],asCopy:true) }
      else { picker = UIDocumentPickerViewController(url:url,in:.exportToService) }
      picker.delegate=self
      presenter.present(picker,animated:true)
    } catch { result(FlutterError(code:"export_failed",message:error.localizedDescription,details:nil)) }
  }
  func documentPicker(_ controller:UIDocumentPickerViewController,didPickDocumentsAt urls:[URL]) { finish(nil) }
  func documentPickerWasCancelled(_ controller:UIDocumentPickerViewController) {
    finish(FlutterError(code:"cancelled",message:"Penyimpanan dibatalkan.",details:nil))
  }
  private func finish(_ error: FlutterError?) {
    if let file { try? FileManager.default.removeItem(at:file.deletingLastPathComponent()) }
    file=nil
    let callback=pending; pending=nil; callback?(error)
  }
}
