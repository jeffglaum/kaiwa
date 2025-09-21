import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
    
    // Orange-tinged translucent window
    flutterViewController.backgroundColor = NSColor(red: 1.0, green: 0.6, blue: 0.2, alpha: 0.3)
    self.backgroundColor = NSColor(red: 1.0, green: 0.6, blue: 0.2, alpha: 0.3)
    
    // Set initial window size and center
    self.setContentSize(NSSize(width: 800, height: 600))
    self.center()
  }
}
