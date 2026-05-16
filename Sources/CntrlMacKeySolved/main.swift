import Cocoa
import CoreGraphics
import ApplicationServices

let appDisplayName = "CntrlMacKeySolved"

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var eventTap: CFMachPort?
    var runLoopSource: CFRunLoopSource?
    var permissionTimer: Timer?
    var enabled: Bool = true {
        didSet {
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: enabled)
            }
            rebuildMenu()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildStatusItem()
        rebuildMenu()
        if hasAccessibility(prompt: true) {
            startEventTap()
        } else {
            permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                if self.hasAccessibility(prompt: false) {
                    self.permissionTimer?.invalidate()
                    self.permissionTimer = nil
                    self.startEventTap()
                }
            }
        }
    }

    private func hasAccessibility(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options: NSDictionary = [key: prompt]
        return AXIsProcessTrustedWithOptions(options)
    }

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }
        if let image = NSImage(systemSymbolName: "control", accessibilityDescription: appDisplayName) {
            image.isTemplate = true
            button.image = image
        } else {
            button.title = "Ctrl"
        }
    }

    private func rebuildMenu() {
        let menu = NSMenu()

        let status = NSMenuItem(
            title: enabled ? "Activado (Ctrl+click → click izquierdo)" : "Desactivado",
            action: nil,
            keyEquivalent: ""
        )
        status.isEnabled = false
        menu.addItem(status)

        let toggle = NSMenuItem(
            title: enabled ? "Desactivar" : "Activar",
            action: #selector(toggleEnabled),
            keyEquivalent: ""
        )
        toggle.target = self
        menu.addItem(toggle)

        menu.addItem(NSMenuItem.separator())

        let access = NSMenuItem(
            title: "Abrir ajustes de Accesibilidad…",
            action: #selector(openAccessibilitySettings),
            keyEquivalent: ""
        )
        access.target = self
        menu.addItem(access)

        let about = NSMenuItem(
            title: "Acerca de \(appDisplayName)",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        about.target = self
        menu.addItem(about)

        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(
            title: "Salir",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))

        statusItem.menu = menu
    }

    private func startEventTap() {
        guard eventTap == nil else { return }

        let eventMask: CGEventMask =
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.leftMouseUp.rawValue) |
            (1 << CGEventType.leftMouseDragged.rawValue)

        let refcon = Unmanaged.passUnretained(self).toOpaque()

        let callback: CGEventTapCallBack = { _, type, event, userInfo in
            guard let userInfo = userInfo else {
                return Unmanaged.passUnretained(event)
            }
            let delegate = Unmanaged<AppDelegate>.fromOpaque(userInfo).takeUnretainedValue()

            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = delegate.eventTap {
                    CGEvent.tapEnable(tap: tap, enable: true)
                }
                return Unmanaged.passUnretained(event)
            }

            if !delegate.enabled {
                return Unmanaged.passUnretained(event)
            }

            var flags = event.flags
            if flags.contains(.maskControl) {
                flags.remove(.maskControl)
                event.flags = flags
            }
            return Unmanaged.passUnretained(event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: callback,
            userInfo: refcon
        ) else {
            showAlert(
                title: "No se pudo iniciar",
                text: "Falló la creación del event tap. Verifica que \(appDisplayName) tenga permiso de Accesibilidad en Ajustes del Sistema."
            )
            return
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        self.eventTap = tap
        self.runLoopSource = source
    }

    @objc private func toggleEnabled() {
        enabled.toggle()
    }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    @objc private func showAbout() {
        showAlert(
            title: appDisplayName,
            text: """
            Convierte Ctrl + click en click izquierdo en macOS.

            Útil para juegos donde Ctrl es una tecla de acción pero el sistema lo interpreta como clic secundario.

            Cómo funciona: intercepta eventos de mouse y elimina el modificador Control de los clicks izquierdos antes de que AppKit los reinterprete.

            MIT License. Código fuente disponible en GitHub.
            """
        )
    }

    private func showAlert(title: String, text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
