//  IntroComic.swift — five full-screen panels before the first lesson (Igor's art 441–445).
//  Tap anywhere for the next panel; "Skip" jumps straight to the game. Shown once.
import SwiftUI

struct IntroComic: View {
    @Binding var shown: Bool
    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let count = 5

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()
                ForEach(0..<count, id: \.self) { i in
                    if i == page {
                        panel(i, size: geo.size)
                            .transition(.opacity)
                    }
                }
                VStack {
                    HStack {
                        Spacer()
                        Button { finish() } label: {
                            Text(L10n.t("intro.skip"))
                                .font(Theme.font(15)).foregroundColor(.white)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(Capsule().fill(Color.black.opacity(0.35)))
                        }
                        .accessibilityLabel(L10n.t("intro.skip"))
                    }
                    .padding(.top, geo.safeAreaInsets.top + 8).padding(.horizontal, 16)
                    Spacer()
                    Text(L10n.t("intro.panel\(page + 1)"))
                        .id(page)
                        .font(Theme.font(min(24, geo.size.width * 0.058)))
                        .foregroundColor(Theme.ink)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 22).padding(.vertical, 16)
                        .frame(maxWidth: min(geo.size.width - 40, 460))
                        .background(Stretch("panel_paper"))
                        .shadow(radius: 8)
                        .transition(.opacity)
                    HStack(spacing: 8) {
                        ForEach(0..<count, id: \.self) { i in
                            Circle().fill(Color.white.opacity(i == page ? 1 : 0.4)).frame(width: 8, height: 8)
                        }
                    }
                    .padding(.top, 12)
                    .padding(.bottom, max(geo.safeAreaInsets.bottom, 12) + 12)
                }
                .ignoresSafeArea()
            }
            .contentShape(Rectangle())
            .onTapGesture { next() }
            .animation(.easeInOut(duration: reduceMotion ? 0.1 : 0.45), value: page)
        }
        .ignoresSafeArea()
        .environment(\.layoutDirection, L10n.isRTL ? .rightToLeft : .leftToRight)
    }

    @ViewBuilder private func panel(_ i: Int, size: CGSize) -> some View {
        if let img = Art.ui("intro_\(i + 1)") {
            Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                .frame(width: size.width, height: size.height).clipped()
                .scaleEffect(reduceMotion ? 1 : 1.04)
                .accessibilityHidden(true)
        }
    }

    private func next() {
        Haptic.light()
        Sound.play(page == 3 ? .sparkle : .flip)
        if page + 1 < count { page += 1 } else { finish() }
    }

    private func finish() {
        Track.log("intro_comic", ["page": "\(page + 1)"])
        UserDefaults.standard.set(true, forKey: "introSeen")
        withAnimation(.easeInOut(duration: 0.4)) { shown = false }
    }
}
