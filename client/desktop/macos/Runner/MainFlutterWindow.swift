import AVFoundation
import Cocoa
import CoreImage
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  private var scanner: ContactScanner?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let camera = FlutterMethodChannel(
      name: "airim/contact_camera", binaryMessenger: flutterViewController.engine.binaryMessenger)
    camera.setMethodCallHandler { [weak self] call, result in
      guard call.method == "capture" else { return result(FlutterMethodNotImplemented) }
      guard let self = self, self.scanner == nil else { return result(nil) }
      let scanner = ContactScanner { [weak self] value in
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

  init(result: @escaping FlutterResult) {
    self.result = result
    super.init()
  }

  func start(in window: NSWindow) {
    parent = window
    AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
      DispatchQueue.main.async {
        guard let self = self else { return }
        guard allowed else {
          return self.fail("没有摄像头使用权限，可改用「识别图片」。")
        }
        self.present()
      }
    }
  }

  private func present() {
    guard let window = parent, let camera = AVCaptureDevice.default(for: .video),
          let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else {
      return fail("摄像头不可用，请选择二维码图片。")
    }
    if session.canSetSessionPreset(.hd1280x720) { session.sessionPreset = .hd1280x720 }
    session.addInput(input)
    let output = AVCaptureVideoDataOutput()
    guard session.canAddOutput(output) else { return fail("无法读取摄像头画面。") }
    output.alwaysDiscardsLateVideoFrames = true
    output.setSampleBufferDelegate(self, queue: queue)
    session.addOutput(output)
    let sheet = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 480, height: 346),
                        styleMask: [.titled], backing: .buffered, defer: false)
    sheet.title = "扫一扫"
    let preview = AVCaptureVideoPreviewLayer(session: session)
    preview.frame = NSRect(x: 0, y: 62, width: 480, height: 284)
    preview.videoGravity = .resizeAspect
    sheet.contentView?.wantsLayer = true
    sheet.contentView?.layer?.addSublayer(preview)
    let note = NSTextField(labelWithString: "将 AirIM 个人二维码对准摄像头")
    note.frame = NSRect(x: 20, y: 20, width: 320, height: 22)
    let cancel = NSButton(title: "取消", target: self, action: #selector(cancelScan))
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

  private func fail(_ message: String) {
    finish(FlutterError(code: "camera", message: message, details: nil))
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
