import SwiftUI
import TunerCore

/// One item per tuner page, then a plus for the Add page (DESIGN.md §2.1.7). Tapping jumps to that page.
struct PageIndicator: View {
    let pages: [TunerPage]
    @Binding var selection: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(pages.indices, id: \.self) { index in
                item(index) {
                    if selection == index {
                        Capsule().fill(Color.tunerInk).frame(width: 20, height: 8)
                    } else {
                        Circle().fill(Color.tunerInactive).frame(width: 8, height: 8)
                    }
                }
                .accessibilityLabel(pages[index].name)
            }
            item(pages.count) {
                Image(systemName: "plus").font(.system(size: 12, weight: .bold))
                    .foregroundStyle(selection == pages.count ? Color.tunerInk : Color.tunerInactive)
            }
            .accessibilityLabel("Add instrument")
        }
        .frame(height: 44)
    }

    private func item<Content: View>(_ index: Int, @ViewBuilder content: () -> Content) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .timingCurve(0.2, 0, 0, 1, duration: 0.2)) { selection = index }
        } label: {
            // 44 pt wide (Apple's minimum) while it fits; narrower only for very many pages.
            content().frame(minWidth: pages.count > 6 ? 28 : 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selection == index ? .isSelected : [])
    }
}
