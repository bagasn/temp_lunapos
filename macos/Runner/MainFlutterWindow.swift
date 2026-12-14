import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let minContentSize = NSSize(width: 400, height: 640)
    let initialContentSize = NSSize(width: 1280, height: 720)

    self.contentViewController = flutterViewController
    self.contentMinSize = minContentSize

    if let visibleFrame = (self.screen ?? NSScreen.main)?.visibleFrame {
      let maxContent = self.contentRect(forFrameRect: visibleFrame).size
      let clampedWidth = min(initialContentSize.width, maxContent.width)
      let clampedHeight = min(initialContentSize.height, maxContent.height)
      self.setContentSize(
        NSSize(
          width: max(clampedWidth, minContentSize.width),
          height: max(clampedHeight, minContentSize.height)
        )
      )
    } else {
      self.setContentSize(initialContentSize)
    }
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
