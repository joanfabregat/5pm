import FivePMCore
import SwiftUI

/// Two cards to choose how the app appears, each with a drawing of the result.
struct ModePicker: View {
    @Binding var mode: AppMode
    let target: TargetTime

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            card(.window, title: "Window", detail: "With an icon in the Dock")
            card(.menuBar, title: "Menu bar only", detail: "Just the timer")
        }
    }

    private func card(_ value: AppMode, title: String, detail: String) -> some View {
        let isSelected = mode == value
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        return HoverButton {
            mode = value
        } label: { hovering in
            VStack(alignment: .leading, spacing: 0) {
                Desktop(mode: value, target: target)
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).fontWeight(.semibold)
                        Text(detail).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .padding(EdgeInsets(top: 9, leading: 4, bottom: 5, trailing: 4))
            }
            .padding(7)
            .background(isSelected ? AnyShapeStyle(Color.accentColor.opacity(0.12)) : AnyShapeStyle(.quinary), in: shape)
            .overlay {
                shape.strokeBorder(
                    isSelected ? Color.accentColor : .primary.opacity(hovering ? 0.25 : 0.08),
                    lineWidth: isSelected ? 2.5 : 1)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). \(detail)")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { mode = value }
    }
}

/// A tiny desktop that shows the app in one of its modes.
private struct Desktop: View {
    let mode: AppMode
    let target: TargetTime

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 0.36, green: 0.42, blue: 0.69), Color(red: 0.54, green: 0.43, blue: 0.66),
                    Color(red: 0.88, green: 0.54, blue: 0.42)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
            menuBar
            if mode == .window {
                window.padding(.top, 25)
                dock.frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 5)
            }
        }
        .frame(height: 118)
        .clipShape(.rect(cornerRadius: 8, style: .continuous))
        .foregroundStyle(.white)
    }

    private var menuBar: some View {
        HStack(spacing: 5) {
            Circle().frame(width: 6, height: 6).opacity(0.6)
            ForEach(0..<2, id: \.self) { _ in Capsule().frame(width: 14, height: 3).opacity(0.6) }
            Spacer()
            if mode == .menuBar {
                if let sun = MenuBarIcon.sun.image() { Image(nsImage: sun).resizable().frame(width: 16, height: 16) }
                Text("07:19").font(.system(size: 13, weight: .semibold)).padding(.leading, -2)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: mode == .menuBar ? 24 : 17)
        .background(.black.opacity(mode == .menuBar ? 0.35 : 0.2))
    }

    private var window: some View {
        VStack(spacing: 3) {
            Text("07:19").font(SpaceGrotesk.font(size: 27, weight: 700)).tracking(-1)
            Text("until \(target.label)").font(SpaceGrotesk.font(size: 8, weight: 400)).opacity(0.65)
        }
        .padding(.top, 4)
        .frame(width: 104, height: 64)
        .background(Color(white: 0.1).opacity(0.94), in: .rect(cornerRadius: 8, style: .continuous))
        .overlay(alignment: .topLeading) {
            HStack(spacing: 2) { ForEach(0..<3, id: \.self) { _ in Circle().frame(width: 4, height: 4) } }
                .opacity(0.35)
                .padding(7)
        }
        .shadow(color: .black.opacity(0.4), radius: 6, y: 4)
    }

    private var dock: some View {
        HStack(spacing: 4) {
            ForEach(0..<4, id: \.self) { index in
                if index == 2 {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 14, height: 14)
                } else {
                    RoundedRectangle(cornerRadius: 3).frame(width: 11, height: 11).opacity(0.5)
                }
            }
        }
        .padding(.horizontal, 5)
        .frame(height: 17)
        .background(.white.opacity(0.25), in: .rect(cornerRadius: 6))
    }
}
