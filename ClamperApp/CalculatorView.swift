//
//  CalculatorView.swift
//  ClamperApp
//
//  Created by Devin Fountain on 10/23/24.
//

import SwiftUI

private enum Style {
    static let cornerRadius: CGFloat = 10
    static let popoverWidth: CGFloat = 288
}

struct CalculatorView: View {
    @State private var minViewport: String = "320"
    @State private var maxViewport: String = "1440"
    @State private var minSize: String = "1"
    @State private var maxSize: String = "2"
    @State private var useREMsForViewport: Bool = false
    @State private var useREMsForElement: Bool = true
    
    @State private var clampFormula: String = ""
    @State private var isCopied: Bool = false
    
    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 0) {
                viewportSizeSection
                Divider()
                elementSizeSection
            }
            .clipShape(RoundedRectangle(cornerRadius: Style.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Style.cornerRadius)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
            
            VStack(spacing: 0) {
                clampFormulaDisplay
                copyButton
            }
            .background(.background.secondary)
            .clipShape(RoundedRectangle(cornerRadius: Style.cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Style.cornerRadius)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
            )
        }
        .padding()
        .frame(width: Style.popoverWidth)
        .background(.background.tertiary)
        .onAppear(perform: calculateClamp)
    }
    
    private var viewportSizeSection: some View {
        sectionView(
            header: SectionHeaderView(
                title: "Viewport",
                subtitle: useREMsForViewport ? "Using REMs" : "Using PX"
            ),
            toggle: Toggle("", isOn: $useREMsForViewport)
                .toggleStyle(.switch)
                .onChange(of: useREMsForViewport) { _, newValue in
                    convertViewportValues(toREMs: newValue)
                },
            inputs: [
                InputFieldView(label: "Min Viewport", text: $minViewport,
                               onPickBreakpoint: { minViewport = viewportValue(for: $0) },
                               onChanged: calculateClamp),
                InputFieldView(label: "Max Viewport", text: $maxViewport,
                               onPickBreakpoint: { maxViewport = viewportValue(for: $0) },
                               onChanged: calculateClamp)
            ]
        )
    }
    
    private var elementSizeSection: some View {
        sectionView(
            header: SectionHeaderView(
                title: "Element",
                subtitle: useREMsForElement ? "Using REMs" : "Using PX"
            ),
            toggle: Toggle("", isOn: $useREMsForElement)
                .toggleStyle(.switch)
                .onChange(of: useREMsForElement) { _, newValue in
                    convertElementValues(toREMs: newValue)
                },
            inputs: [
                InputFieldView(label: "Min Size", text: $minSize, onChanged: calculateClamp),
                InputFieldView(label: "Max Size", text: $maxSize, onChanged: calculateClamp)
            ]
        )
    }
    
    private func sectionView(header: SectionHeaderView, toggle: some View, inputs: [InputFieldView]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                header
                Spacer()
                toggle
            }
            ForEach(inputs.indices, id: \.self) { index in
                inputs[index]
            }
        }
        .padding()
        .background(.background.secondary)
    }
    
    private var clampFormulaDisplay: some View {
        Text(clampFormula)
            .font(.body)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(6)
            .frame(maxWidth: .infinity, alignment: .center)
            .frame(height: 48)
            .background(.background.secondary)
            .fontDesign(.monospaced)
    }
    
    private var copyButton: some View {
        Button(action: copyClamp) {
            Text(isCopied ? "Copied!" : "Copy Clamp")
                .frame(maxWidth: .infinity)
                .padding(10)
        }
        .frame(maxWidth: .infinity)
        .buttonStyle(.borderedProminent)
        .tint(.blue)
        .clipShape(RoundedRectangle(cornerRadius: Style.cornerRadius))
        .padding(EdgeInsets(top: 5, leading: 10, bottom: 10, trailing: 10))
        .disabled(minViewport.isEmpty || maxViewport.isEmpty || minSize.isEmpty || maxSize.isEmpty)
    }
    
    /// A breakpoint's width in whatever unit the viewport fields are using right now.
    private func viewportValue(for breakpoint: Breakpoint) -> String {
        let pixels = Double(breakpoint.width)
        return formatNumber(useREMsForViewport ? pixels / 16 : pixels)
    }

    private func calculateClamp() {
        // Evaluate expressions in all fields
        guard let minV = evaluateExpression(minViewport),
              let maxV = evaluateExpression(maxViewport),
              let minS = evaluateExpression(minSize),
              let maxS = evaluateExpression(maxSize),
              !minViewport.isEmpty && !maxViewport.isEmpty && !minSize.isEmpty && !maxSize.isEmpty else {
            clampFormula = "Input sizes above"
            return
        }

        guard minV != maxV else {
            clampFormula = "Min and max viewport must differ"
            return
        }

        let minVRem = useREMsForViewport ? minV : minV / 16
        let maxVRem = useREMsForViewport ? maxV : maxV / 16
        let minSRem = useREMsForElement ? minS : minS / 16
        let maxSRem = useREMsForElement ? maxS : maxS / 16

        let slope = (maxSRem - minSRem) / (maxVRem - minVRem)
        let intercept = minSRem - slope * minVRem
        clampFormula = "clamp(\(formatNumber(minSRem))rem, \(formatNumber(slope * 100))vw + \(formatNumber(intercept))rem, \(formatNumber(maxSRem))rem)"
    }
    
    private func copyClamp() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(clampFormula, forType: .string)
        isCopied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            isCopied = false
        }
    }
    
    private func convertViewportValues(toREMs: Bool) {
        if toREMs {
            minViewport = formatNumber((evaluateExpression(minViewport) ?? 0) / 16)
            maxViewport = formatNumber((evaluateExpression(maxViewport) ?? 0) / 16)
        } else {
            minViewport = formatNumber((evaluateExpression(minViewport) ?? 0) * 16)
            maxViewport = formatNumber((evaluateExpression(maxViewport) ?? 0) * 16)
        }
        calculateClamp()
    }

    private func convertElementValues(toREMs: Bool) {
        if toREMs {
            minSize = formatNumber((evaluateExpression(minSize) ?? 0) / 16)
            maxSize = formatNumber((evaluateExpression(maxSize) ?? 0) / 16)
        } else {
            minSize = formatNumber((evaluateExpression(minSize) ?? 0) * 16)
            maxSize = formatNumber((evaluateExpression(maxSize) ?? 0) * 16)
        }
        calculateClamp()
    }
}

#Preview {
    CalculatorView()
}

struct SectionHeaderView: View {
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.headline)
                .fontWeight(.medium)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

struct InputFieldView: View {
    let label: String
    @Binding var text: String
    /// When set, a small menu of common breakpoints appears beside the field.
    var onPickBreakpoint: ((Breakpoint) -> Void)? = nil
    let onChanged: () -> Void
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            if let onPickBreakpoint {
                BreakpointMenu(fieldLabel: label, onPick: onPickBreakpoint)
            }
            TextField("", text: $text.mathExpression())
                .textFieldStyle(PlainTextFieldStyle())
                .frame(maxWidth: 60)
                .padding(EdgeInsets(top: 5.5, leading: 7, bottom: 5.5, trailing: 7))
                .background(Color.secondary.opacity(0.15), in: RoundedRectangle(cornerRadius: 5))
                .font(.body)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
                .focused($isFocused)
                .onChange(of: text) { _, _ in onChanged() }
                .onChange(of: isFocused) { _, focused in
                    if !focused {
                        // Evaluate expression when field loses focus
                        if let result = evaluateExpression(text) {
                            text = formatNumber(result)
                        }
                    }
                }
        }
    }
}

/// Menu of common viewport widths, grouped by platform (Webflow, Framer, Browser).
struct BreakpointMenu: View {
    let fieldLabel: String
    let onPick: (Breakpoint) -> Void

    var body: some View {
        Menu {
            ForEach(BreakpointLibrary.groups) { group in
                Section(group.name) {
                    ForEach(group.breakpoints) { breakpoint in
                        Button(breakpoint.menuTitle) { onPick(breakpoint) }
                    }
                }
            }
        } label: {
            Image(systemName: "chevron.down")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Common breakpoints")
        .accessibilityLabel("\(fieldLabel) breakpoints")
    }
}

extension Binding where Value == String {
    func mathExpression() -> Binding<String> {
        return Binding(
            get: { self.wrappedValue },
            set: { newValue in
                // Allow digits, decimal point, and math operators
                let allowed = "0123456789.+-*/"
                let filtered = newValue.filter { allowed.contains($0) }

                // Validate each number segment has max 1 decimal point
                let operators = CharacterSet(charactersIn: "+-*/")
                let segments = filtered.unicodeScalars.split { operators.contains($0) }.map { String($0) }
                let valid = segments.allSatisfy { segment in
                    segment.filter { $0 == "." }.count <= 1
                }

                if valid {
                    self.wrappedValue = filtered
                }
            }
        )
    }
}

private func formatNumber(_ number: Double) -> String {
    if number.truncatingRemainder(dividingBy: 1) == 0 {
        return String(format: "%.0f", number)
    } else {
        // Format to 3 decimal places (thousandths), then remove trailing zeros
        var formatted = String(format: "%.3f", number)
        while formatted.hasSuffix("0") {
            formatted.removeLast()
        }
        if formatted.hasSuffix(".") {
            formatted.removeLast()
        }
        return formatted
    }
}

private func evaluateExpression(_ expression: String) -> Double? {
    // Handle empty string
    guard !expression.isEmpty else { return nil }

    // If it's just a number, parse directly
    if let directValue = Double(expression) {
        return directValue
    }

    // Sanitize: only allow safe math operations
    let sanitized = expression.replacingOccurrences(of: " ", with: "")

    // Validate it only contains safe characters
    let safeChars = CharacterSet(charactersIn: "0123456789.+-*/")
    guard sanitized.unicodeScalars.allSatisfy({ safeChars.contains($0) }) else {
        return nil
    }

    // Handle edge cases like leading operators
    var evalString = sanitized
    if evalString.hasPrefix("+") {
        evalString = String(evalString.dropFirst())
    }

    // Evaluate math expression using NSExpression
    let exp = NSExpression(format: evalString)
    if let result = exp.expressionValue(with: nil, context: nil) as? Double {
        return result.isFinite ? result : nil
    }

    return nil
}
