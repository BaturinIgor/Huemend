import Foundation

extension Game {
    public var currentLocation: LocationDef? {
        catalog.locations.indices.contains(state.locationIndex) ? catalog.locations[state.locationIndex] : nil
    }

    func restoredKey(_ location: String, _ object: String) -> String { "\(location)/\(object)" }

    public func isRestored(location: String, object: String) -> Bool {
        state.restored.contains(restoredKey(location, object))
    }

    /// Доля починенных объектов локации, 0...1: столько мира уже в цвете.
    public func colorProgress(_ location: String) -> Double {
        guard let loc = catalog.location(location), !loc.objects.isEmpty else { return 0 }
        let done = loc.objects.filter { isRestored(location: location, object: $0.id) }.count
        return Double(done) / Double(loc.objects.count)
    }

    /// Самый дешевый объект, который еще не починен в текущей локации: подсказка «что дальше».
    public var nextObject: ObjectDef? {
        guard let loc = currentLocation else { return nil }
        return loc.objects.filter { !isRestored(location: loc.id, object: $0.id) }.min { $0.stars < $1.stars }
    }

    /// Чинит объект за звезды. Когда починены все, открывается следующая локация и ее цепочки.
    /// The last location is fully coloured: stars have nothing left to buy.
    public var valleyFinished: Bool {
        guard let last = catalog.locations.last, state.locationIndex == catalog.locations.count - 1 else { return false }
        return colorProgress(last.id) >= 1
    }

    @discardableResult
    public func restore(object id: String) -> Bool {
        events = []
        guard let loc = currentLocation,
              let obj = loc.objects.first(where: { $0.id == id }),
              !isRestored(location: loc.id, object: id),
              state.stars >= obj.stars else { return false }
        state.stars -= obj.stars
        state.restored.append(restoredKey(loc.id, id))
        events.append(.objectRestored(location: loc.id, object: id))
        addXP(obj.stars * balance.restoreXpPerStar)
        if colorProgress(loc.id) >= 1 {
            events.append(.locationCompleted(loc.id))
            state.gems += 20
            if state.locationIndex + 1 < catalog.locations.count {
                state.locationIndex += 1
                for chain in catalog.locations[state.locationIndex].chains { unlockChain(chain) }
            }
            refillOrders()
        }
        return true
    }
}
