//
//  Breakpoints.swift
//  ClamperApp
//
//  Common viewport widths, offered as presets next to the Min/Max Viewport fields.
//

import Foundation

/// One named viewport width, always stored in CSS pixels.
struct Breakpoint: Identifiable, Hashable {
    let name: String
    let width: Int

    var id: String { "\(name)-\(width)" }
    var menuTitle: String { "\(name) · \(width)px" }
}

/// A platform's set of breakpoints, shown as one section of the preset menu.
struct BreakpointGroup: Identifiable {
    let name: String
    let breakpoints: [Breakpoint]

    var id: String { name }
}

enum BreakpointLibrary {
    /// To add a platform or a width, add it here; the menu is built from this list.
    static let groups: [BreakpointGroup] = [
        // Webflow's built-in breakpoints: the three max-width ones below the Desktop base,
        // and the three optional larger min-width ones.
        BreakpointGroup(name: "Webflow", breakpoints: [
            Breakpoint(name: "Mobile Portrait", width: 479),
            Breakpoint(name: "Mobile Landscape", width: 767),
            Breakpoint(name: "Tablet", width: 991),
            Breakpoint(name: "Desktop", width: 992),
            Breakpoint(name: "Large", width: 1280),
            Breakpoint(name: "Extra Large", width: 1440),
            Breakpoint(name: "Extra Extra Large", width: 1920),
        ]),
        // Framer's default breakpoints for a new page.
        BreakpointGroup(name: "Framer", breakpoints: [
            Breakpoint(name: "Phone", width: 390),
            Breakpoint(name: "Tablet", width: 810),
            Breakpoint(name: "Desktop", width: 1200),
        ]),
        // Widths that turn up in most responsive CSS, whatever the tool.
        BreakpointGroup(name: "Browser", breakpoints: [
            Breakpoint(name: "Small Phone", width: 320),
            Breakpoint(name: "Phone", width: 375),
            Breakpoint(name: "Large Phone", width: 480),
            Breakpoint(name: "Small Tablet", width: 640),
            Breakpoint(name: "Tablet", width: 768),
            Breakpoint(name: "Small Laptop", width: 1024),
            Breakpoint(name: "Laptop", width: 1280),
            Breakpoint(name: "Desktop", width: 1440),
            Breakpoint(name: "Large Desktop", width: 1536),
            Breakpoint(name: "Full HD", width: 1920),
        ]),
    ]
}
