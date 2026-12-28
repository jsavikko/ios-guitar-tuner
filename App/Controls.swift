import SwiftUI
import UIKit

// Small wrappers around standard Apple controls (DESIGN.md §1 "Standard controls").

extension View {
    /// Large bordered-prominent button. The label is set to `background` so it stays readable on the `ink` tint in dark mode.
    func prominentButton() -> some View {
        buttonStyle(.borderedProminent).controlSize(.large).foregroundStyle(Color.tunerBackground)
    }

    /// Navigation title with a subtitle; before iOS 26 the two lines form the principal toolbar item.
    @ViewBuilder
    func navigationTitle(_ title: String, subtitle: String) -> some View {
        if #available(iOS 26, *) {
            navigationTitle(title).navigationSubtitle(subtitle)
        } else {
            navigationTitle(title).toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                        if !subtitle.isEmpty { Text(subtitle).font(.caption).foregroundStyle(.secondary) }
                    }
                }
            }
        }
    }
}

/// Secondary text in lists and forms. The system grey misses 4.5:1 on grouped backgrounds, so use our token.
extension Text {
    func secondaryText() -> Text { foregroundColor(.tunerTextSecondary) }
}

/// Confirm button for sheet toolbars.
struct DoneButton: View {
    let action: () -> Void
    var body: some View {
        if #available(iOS 26, *) {
            Button(role: .confirm, action: action)
        } else {
            Button("Done", action: action).fontWeight(.semibold)
        }
    }
}

/// Close button for full-screen modals.
struct CloseButton: View {
    let action: () -> Void
    var body: some View {
        if #available(iOS 26, *) {
            Button(role: .close, action: action)
        } else {
            Button("Close", systemImage: "xmark", action: action)
        }
    }
}

/// The system page control; the last page (Add instrument) shows a plus instead of a dot.
struct PageControl: UIViewRepresentable {
    /// One name per page, the Add page last.
    let names: [String]
    @Binding var selection: Int

    func makeUIView(context: Context) -> UIPageControl {
        let control = UIPageControl()
        control.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        return control
    }

    func updateUIView(_ control: UIPageControl, context: Context) {
        context.coordinator.selection = $selection
        control.numberOfPages = names.count
        for page in names.indices {
            control.setIndicatorImage(page == names.count - 1 ? UIImage(systemName: "plus") : nil, forPage: page)
        }
        control.currentPage = selection
        control.pageIndicatorTintColor = UIColor(named: "tunerInactive")
        control.currentPageIndicatorTintColor = UIColor(named: "tunerInk")
        control.accessibilityLabel = names.indices.contains(selection) ? names[selection] : nil
    }

    func makeCoordinator() -> Coordinator { Coordinator(selection: $selection) }

    @MainActor
    final class Coordinator: NSObject {
        var selection: Binding<Int>
        init(selection: Binding<Int>) { self.selection = selection }
        @objc func changed(_ sender: UIPageControl) { selection.wrappedValue = sender.currentPage }
    }
}
