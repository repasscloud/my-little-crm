import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // Roomy enough for the whole interaction editor, but never larger than
    // the screen. After the first launch, the size and place it was left at.
    let screen = (self.screen ?? NSScreen.main)?.visibleFrame.size
      ?? NSSize(width: 1100, height: 800)
    self.contentMinSize = NSSize(width: 480, height: 560)
    self.setContentSize(
      NSSize(width: min(1100, screen.width * 0.95), height: min(800, screen.height * 0.9)))
    self.center()
    self.setFrameAutosaveName("MainWindow")

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
