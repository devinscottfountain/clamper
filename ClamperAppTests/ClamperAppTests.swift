//
//  ClamperAppTests.swift
//  ClamperAppTests
//
//  Created by Devin Fountain on 10/23/24.
//

import Testing
@testable import ClamperApp

struct BreakpointLibraryTests {

    @Test func hasTheThreePlatforms() {
        #expect(BreakpointLibrary.groups.map(\.name) == ["Webflow", "Framer", "Browser"])
    }

    @Test func everyGroupIsSortedNarrowToWide() {
        for group in BreakpointLibrary.groups {
            let widths = group.breakpoints.map(\.width)
            #expect(widths == widths.sorted(), "\(group.name) is out of order")
            #expect(Set(widths).count == widths.count, "\(group.name) repeats a width")
        }
    }

    @Test func menuIdsAreUniqueWithinAGroup() {
        for group in BreakpointLibrary.groups {
            let ids = group.breakpoints.map(\.id)
            #expect(Set(ids).count == ids.count)
        }
    }

    @Test func webflowAndFramerDefaults() {
        let widths = Dictionary(uniqueKeysWithValues: BreakpointLibrary.groups.map { ($0.name, $0.breakpoints.map(\.width)) })
        #expect(widths["Webflow"] == [479, 767, 991, 992, 1280, 1440, 1920])
        #expect(widths["Framer"] == [390, 810, 1200])
    }
}
