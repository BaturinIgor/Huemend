import Foundation

/// Цепочка предметов: ключи спрайтов совпадают с промптами Gemini (chain_<id>.png, gen_<id>.png).
public struct ChainDef: Codable, Equatable {
    public let id: String
    /// Сколько ступеней у предметов (обычно 10).
    public let tiers: Int
    /// Сколько ступеней у генератора (обычно 5).
    public let generatorTiers: Int

    public init(id: String, tiers: Int = 10, generatorTiers: Int = 5) {
        self.id = id
        self.tiers = tiers
        self.generatorTiers = generatorTiers
    }

    public var maxTier: Int { tiers - 1 }
}

/// Объект деревни: чинится за звезды, после починки красится волной краски.
public struct ObjectDef: Codable, Equatable {
    public let id: String
    public let stars: Int
}

/// Локация долины: открывает цепочки и жителей, состоит из объектов.
public struct LocationDef: Codable, Equatable {
    public let id: String
    public let chains: [String]
    public let villagers: [String]
    public let objects: [ObjectDef]
}

public struct Catalog: Equatable {
    public let chains: [ChainDef]
    public let locations: [LocationDef]
    public let visitors: [String]

    public init(chains: [ChainDef], locations: [LocationDef], visitors: [String]) {
        self.chains = chains
        self.locations = locations
        self.visitors = visitors
    }

    public func chain(_ id: String) -> ChainDef? { chains.first { $0.id == id } }
    public func location(_ id: String) -> LocationDef? { locations.first { $0.id == id } }

    /// Игра по умолчанию: 9 цепочек, 8 локаций, 6 гостей (как в наборе промптов).
    public static let standard: Catalog = {
        // later locations cost more: the valley should last weeks, not days (r3 balance).
        // Round 11 bots: an everyday player finished all eight in 5 days, so the scales from the
        // third location on grew (3 3 3 3 3 3 → 4 8 12 14 20 27): about a month of play for them.
        func objs(_ ids: [String], base: Int, step: Int, scale: Int = 1) -> [ObjectDef] {
            ids.enumerated().map { ObjectDef(id: $0.element, stars: (base + $0.offset * step) * scale) }
        }
        let locations = [
            LocationDef(id: "square", chains: ["paint", "flower"], villagers: ["willow", "mira", "toby"],
                        objects: objs(["fountain", "bench", "lamp", "flower_cart", "notice_board", "well", "cottage_door", "clock_post"], base: 1, step: 1)),
            LocationDef(id: "meadow", chains: ["bake"], villagers: ["bun", "willow", "mira"],
                        objects: objs(["windmill", "beehive", "haystack", "fence", "wheelbarrow", "scarecrow", "flour_sacks", "gate"], base: 3, step: 1, scale: 2)),
            LocationDef(id: "orchard", chains: ["fruit"], villagers: ["pip", "bun", "mira"],
                        objects: objs(["apple_tree", "fruit_stand", "ladder", "footbridge", "swing", "water_wheel", "picnic", "shed"], base: 4, step: 2, scale: 4)),
            LocationDef(id: "yard", chains: ["wood"], villagers: ["toby", "pip", "bun"],
                        objects: objs(["workshop", "log_pile", "sawhorse", "cart", "mailbox", "arch_bridge", "toy_stand", "weather_vane"], base: 5, step: 2, scale: 8)),
            LocationDef(id: "cave", chains: ["gem"], villagers: ["brick", "toby", "willow"],
                        objects: objs(["cave_arch", "mine_cart", "crystal_cluster", "lantern_post", "tool_rack", "gem_stall", "rope_elevator", "geode"], base: 6, step: 2, scale: 12)),
            LocationDef(id: "teagarden", chains: ["tea"], villagers: ["plume", "mira", "bun"],
                        objects: objs(["gazebo", "tea_bushes", "lantern_string", "stone_lantern", "tea_table", "koi_pond", "pagoda_gate", "bamboo_fence"], base: 7, step: 3, scale: 14)),
            LocationDef(id: "harbor", chains: ["sea"], villagers: ["gus", "pip", "brick"],
                        objects: objs(["pier", "fishing_boat", "net_rack", "fish_stall", "buoy", "anchor", "bollard", "crane"], base: 8, step: 3, scale: 20)),
            LocationDef(id: "lighthouse", chains: ["star"], villagers: ["willow", "gus", "plume"],
                        objects: objs(["lighthouse", "keeper_cottage", "cliff_stairs", "telescope", "bell_post", "sea_garden", "flag_pole", "star_platform"], base: 10, step: 3, scale: 27))
        ]
        let chainIds = ["paint", "flower", "bake", "fruit", "wood", "gem", "tea", "sea", "star"]
        return Catalog(chains: chainIds.map { ChainDef(id: $0) },
                       locations: locations,
                       visitors: ["hedgehog", "raccoon", "bunny", "duck", "squirrel", "frog"])
    }()
}
