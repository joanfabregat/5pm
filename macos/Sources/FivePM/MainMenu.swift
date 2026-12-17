import AppKit

@MainActor
func makeMainMenu() -> NSMenu {
    let services = NSMenu()
    NSApp.servicesMenu = services
    let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
    servicesItem.submenu = services

    let main = NSMenu()
    let menus: [(String, [NSMenuItem])] = [
        ("5pm", [
            item("About 5pm", #selector(AppDelegate.showAboutPanel)),
            .separator(),
            item("Settings…", #selector(AppDelegate.showSettings), ","),
            .separator(),
            servicesItem,
            .separator(),
            item("Hide 5pm", #selector(NSApplication.hide), "h"),
            item("Hide Others", #selector(NSApplication.hideOtherApplications), "h", [.command, .option]),
            item("Show All", #selector(NSApplication.unhideAllApplications)),
            .separator(),
            item("Quit 5pm", #selector(NSApplication.terminate), "q"),
        ]),
        ("File", [item("Close", #selector(NSWindow.performClose), "w")]),
        ("Edit", [
            item("Undo", Selector(("undo:")), "z"),
            item("Redo", Selector(("redo:")), "z", [.command, .shift]),
            .separator(),
            item("Cut", #selector(NSText.cut), "x"),
            item("Copy", #selector(NSText.copy(_:)), "c"),
            item("Paste", #selector(NSText.paste), "v"),
            item("Select All", #selector(NSText.selectAll), "a"),
        ]),
        ("View", [item("Enter Full Screen", #selector(NSWindow.toggleFullScreen), "f", [.command, .control])]),
        ("Window", [
            item("Minimize", #selector(NSWindow.performMiniaturize), "m"),
            item("Zoom", #selector(NSWindow.performZoom)),
            .separator(),
            item("Close Window", #selector(NSWindow.performClose), "w"),
            item("Show Timer", #selector(AppDelegate.showMainWindow), "0"),
        ]),
    ]
    for (title, items) in menus {
        let menu = NSMenu(title: title)
        menu.items = items
        let menuItem = NSMenuItem()
        menuItem.submenu = menu
        main.addItem(menuItem)
    }
    return main
}

@MainActor
private func item(
    _ title: String, _ action: Selector, _ key: String = "", _ modifiers: NSEvent.ModifierFlags = .command
) -> NSMenuItem {
    let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
    item.keyEquivalentModifierMask = modifiers
    return item
}

extension AppDelegate {
    @objc func showAboutPanel(_ sender: Any?) {
        let centered = NSMutableParagraphStyle()
        centered.alignment = .center
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(
                string: "A minimalist countdown timer",
                attributes: [
                    .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                    .foregroundColor: NSColor.labelColor, .paragraphStyle: centered,
                ]),
            .init(rawValue: "Copyright"): "© Joan Fabrégat\njoan@fabreg.at • joanfabregat.com",
        ])
    }
}
