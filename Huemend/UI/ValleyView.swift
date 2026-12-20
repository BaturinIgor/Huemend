//
//  ValleyView.swift
//  The current location: grey picture turns into colour as objects are restored (paint wave),
//  eight objects to repair for stars, Plum tells the chapter.
//

import SwiftUI
import HueCore

struct ValleyView: View {
    @ObservedObject var store: GameStore
    let size: CGSize
    @State private var wave: CGFloat = 1
    @State private var shownProgress: Double = 0
    @State private var before: Double = 0

    var body: some View {
        let loc = store.heldLocation.flatMap { id in store.game.catalog.locations.first { $0.id == id } }
            ?? store.game.currentLocation ?? store.game.catalog.locations[0]
        let progress = store.game.colorProgress(loc.id)
        ZStack {
            SceneBackground(name: "loc_\(loc.id)_grey")
            // colour already earned stays; only the new share sweeps in with the wave
            SceneBackground(name: "loc_\(loc.id)")
                .opacity(0.15 + 0.85 * before)
            SceneBackground(name: "loc_\(loc.id)")
                .opacity(max(0, shownProgress - before) * 0.85 / max(0.01, 1 - (0.15 + 0.85 * before)))
                .mask(
                    Circle()
                        .frame(width: size.height * 2.4 * wave, height: size.height * 2.4 * wave)
                        .position(x: size.width / 2, y: size.height * 0.62)
                )
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                ObjectsPanel(store: store, loc: loc, width: min(size.width - 24, 560))
                    .padding(.bottom, 8)
            }
        }
        .frame(width: size.width, height: size.height)
        .onAppear { shownProgress = progress; before = progress }
        .onChange(of: store.waveLocation) { w in
            guard w != nil else { return }
            before = shownProgress
            wave = 0.02
            shownProgress = progress
            withAnimation(.easeOut(duration: 1.4)) { wave = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                before = shownProgress
                store.waveLocation = nil
            }
        }
        .onChange(of: store.state.locationIndex) { _ in
            shownProgress = store.game.colorProgress(store.heldLocation ?? store.game.currentLocation?.id ?? "")
            before = shownProgress
        }
        .onChange(of: store.heldLocation) { _ in
            shownProgress = store.game.colorProgress(store.heldLocation ?? store.game.currentLocation?.id ?? "")
            before = shownProgress
        }
    }
}

struct ObjectsPanel: View {
    @ObservedObject var store: GameStore
    let loc: LocationDef
    let width: CGFloat

    var body: some View {
        let colsN = 4
        let w = (width - 24 - CGFloat(colsN - 1) * 6) / CGFloat(colsN)
        VStack(spacing: 6) {
            HStack {
                Outlined(text: L10n.t("loc.\(loc.id)"), size: 20)
                Spacer()
                HStack(spacing: 4) {
                    Sprite("ic_star").frame(width: 22, height: 22)
                    Outlined(text: L10n.num(store.state.stars), size: 20)
                }
                .hudAnchor("stars")
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(w), spacing: 6), count: colsN), spacing: 6) {
                ForEach(Array(loc.objects.enumerated()), id: \.offset) { i, obj in
                    ObjectCard(store: store, loc: loc.id, index: i, obj: obj, width: w)
                }
            }
        }
        .padding(12)
        .background(Stretch("panel_dark", corner: 0.25).opacity(0.92))
        .frame(width: width)
    }
}

struct ObjectCard: View {
    @ObservedObject var store: GameStore
    let loc: String
    let index: Int
    let obj: ObjectDef
    let width: CGFloat
    @State private var pop: CGFloat = 1

    var body: some View {
        let done = store.game.isRestored(location: loc, object: obj.id)
        let can = store.state.stars >= obj.stars
        let isNext = store.game.nextObject?.id == obj.id
        VStack(spacing: 2) {
            Sprite("obj_\(loc)_\(index)_\(done ? "fixed" : "broken")")
                .frame(width: width * 0.86, height: width * 0.7)
                .scaleEffect(pop)
            if done {
                Sprite("order_check").frame(width: 22, height: 22)
            } else {
                Button {
                    store.restore(obj.id)
                    if store.game.isRestored(location: loc, object: obj.id) {
                        var t = Transaction(); t.disablesAnimations = true
                        withTransaction(t) { pop = 1.3 }
                        DispatchQueue.main.async { withAnimation(.spring(response: 0.4, dampingFraction: 0.4)) { pop = 1 } }
                    }
                } label: {
                    HStack(spacing: 2) {
                        Sprite("ic_star").frame(width: 15, height: 15)
                        Outlined(text: "\(obj.stars)", size: 14)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Stretch(can ? "btn_green" : "btn_grey"))
                }
                .buttonStyle(Squish())
            }
        }
        .frame(width: width)
        .padding(.vertical, 4)
        .background(Stretch("tile_glow", corner: 0.3).opacity(isNext && can ? 0.8 : 0))
    }
}
