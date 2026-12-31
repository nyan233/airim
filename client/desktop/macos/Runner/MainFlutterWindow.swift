import AVFoundation
import Cocoa
import CoreImage
import FlutterMacOS
import UserNotifications

class MainFlutterWindow: NSWindow {
  private var scanner: ContactScanner?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    let notifications = FlutterMethodChannel(
      name: "airim/notifications", binaryMessenger: flutterViewController.engine.binaryMessenger)
    notifications.setMethodCallHandler { call, result in
      if call.method == "permission" {
        let center = UNUserNotificationCenter.current()
        let check = {
          center.getNotificationSettings { settings in
            DispatchQueue.main.async {
              result(settings.authorizationStatus == .authorized && settings.alertSetting == .enabled)
            }
          }
        }
        if call.arguments as? Bool == true {
          center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in check() }
        } else { check() }
        return
      }
      guard call.method == "clearRemote", let ref = call.arguments as? String,
            ref.hasPrefix("chat-") else { return result(FlutterMethodNotImplemented) }
      // APNs identifiers are strings managed by the OS. The local plugin
      // can only cancel the numeric IDs that it issued itself.
      let center = UNUserNotificationCenter.current()
      center.getDeliveredNotifications { delivered in
        let ids = delivered.compactMap { item -> String? in
          let request = item.request
          guard request.trigger is UNPushNotificationTrigger,
                request.content.threadIdentifier == ref else { return nil }
          return request.identifier
        }
        if !ids.isEmpty { center.removeDeliveredNotifications(withIdentifiers: ids) }
        DispatchQueue.main.async { result(nil) }
      }
    }

    let camera = FlutterMethodChannel(
      name: "airim/contact_camera", binaryMessenger: flutterViewController.engine.binaryMessenger)
    camera.setMethodCallHandler { [weak self] call, result in
      guard call.method == "capture" else { return result(FlutterMethodNotImplemented) }
      guard let self = self, self.scanner == nil else { return result(nil) }
      let labels = call.arguments as? [String: String] ?? [:]
      let scanner = ContactScanner(labels: labels) { [weak self] value in
        self?.scanner = nil
        result(value)
      }
      self.scanner = scanner
      scanner.start(in: self)
    }

    super.awakeFromNib()
  }
}

// Detect the QR frame locally. Decoding the original binary payload (including
// non-UTF8 bytes) and verifying the server signature belong to the Go client.
private final class ContactScanner: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
  private let session = AVCaptureSession()
  private let queue = DispatchQueue(label: "airim.contact.scanner")
  private let context = CIContext()
  private lazy var detector = CIDetector(
    ofType: CIDetectorTypeQRCode, context: context,
    options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
  private var nextScan: TimeInterval = 0
  private var result: FlutterResult?
  private weak var parent: NSWindow?
  private var panel: NSPanel?

  private let labels: [String: String]

  init(labels: [String: String], result: @escaping FlutterResult) {
    self.labels = labels
    self.result = result
    super.init()
  }

  func start(in window: NSWindow) {
    parent = window
    AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
      DispatchQueue.main.async {
        guard let self = self else { return }
        guard allowed else {
          return self.fail("permission")
        }
        self.present()
      }
    }
  }

  private func present() {
    guard let window = parent, let camera = AVCaptureDevice.default(for: .video),
          let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else {
      return fail("camera")
    }
    if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
    session.addInput(input)
    let output = AVCaptureVideoDataOutput()
    guard session.canAddOutput(output) else { return fail("camera") }
    output.alwaysDiscardsLateVideoFrames = true
    output.setSampleBufferDelegate(self, queue: queue)
    session.addOutput(output)
    let sheet = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 480, height: 346),
                        styleMask: [.titled], backing: .buffered, defer: false)
    sheet.title = labels["title"] ?? "AirIM"
    let preview = AVCaptureVideoPreviewLayer(session: session)
    preview.frame = NSRect(x: 0, y: 62, width: 480, height: 284)
    preview.videoGravity = .resizeAspect
    sheet.contentView?.wantsLayer = true
    sheet.contentView?.layer?.addSublayer(preview)
    let note = NSTextField(wrappingLabelWithString: labels["hint"] ?? "")
    note.frame = NSRect(x: 20, y: 10, width: 334, height: 40)
    let cancel = NSButton(title: labels["cancel"] ?? "Cancel", target: self, action: #selector(cancelScan))
    cancel.keyEquivalent = "\u{1b}"
    cancel.frame = NSRect(x: 366, y: 14, width: 94, height: 34)
    sheet.contentView?.addSubview(note)
    sheet.contentView?.addSubview(cancel)
    panel = sheet
    window.beginSheet(sheet)
    queue.async { [session] in session.startRunning() }
  }

  func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer,
                     from connection: AVCaptureConnection) {
    let now = ProcessInfo.processInfo.systemUptime
    guard now > nextScan, let pixels = CMSampleBufferGetImageBuffer(buffer) else { return }
    nextScan = now + 0.25
    let image = CIImage(cvPixelBuffer: pixels)
    guard let qr = detector?.features(in: image).first else { return }
    let area = qr.bounds.insetBy(dx: -30, dy: -30).intersection(image.extent)
    guard let png = context.pngRepresentation(of: image.cropped(to: area), format: .RGBA8,
                                              colorSpace: CGColorSpaceCreateDeviceRGB()) else { return }
    DispatchQueue.main.async { [weak self] in self?.finish(FlutterStandardTypedData(bytes: png)) }
  }

  @objc private func cancelScan() { finish(nil) }

  private func fail(_ code: String) {
    finish(FlutterError(code: code, message: nil, details: nil))
  }

  private func finish(_ value: Any?) {
    guard let reply = result else { return }
    result = nil
    if let sheet = panel { parent?.endSheet(sheet) }
    panel = nil
    queue.async { [session] in session.stopRunning() }
    reply(value)
  }
}
