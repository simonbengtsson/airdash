import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
    
    //let bluetoothService = BluetoothService()
    
    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
