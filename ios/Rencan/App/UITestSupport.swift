import Foundation
import RencanCore
import SwiftData

/// UI 測試用的啟動參數（ios/RencanUITests）。只在 Debug 版有作用；Release 版（TestFlight、上架）
/// 這些參數一律當作沒看到，不會有人用啟動參數清掉真實資料。
///   -rencanUITest          用記憶體裡的資料庫，不碰健康 app、不排通知
///   -rencanSeed profile    預先填好身高 174、男
///   -rencanSeed demo       另外塞幾筆量測與修煉，畫面有東西可以截圖
///   -rencanSeed female     身高 160、女，加一筆量測
///   -rencanSeed realm0     身高 174、男，修煉天數剛過築基初期的門檻，加一筆體脂 12% 的量測；
///                          realm1 到 realm5 是金丹到飛升（境界看修為，所以是塞很多天的修煉）
///   -rencanSeed unstable   同 realm1（金丹），但那筆量測體脂 24%（根基不穩）
///   -rencanSeed away       demo 的資料，修煉全部往前推 40 天，量測照舊（回來還沒記）
///   -rencanSeed gateAfter  身高 174、男，先量到金丹，最新一筆體脂 24%（境界照舊，那一筆不算進體魄）
///   -rencanSeed heavy      三年 3000 筆修煉、200 筆量測，量時間用（UITestHeavySeed）
///   -rencanPlayPortrait    境界碑的立繪照播動畫（測試模式預設不播）
///   -rencanHoldCelebration 全螢幕慶祝不自己關，等測試點掉（XCUITest 用；Limrun 走流程不帶）
///   -rencanUpdateNoticeTools 設定頁最下面放更新提示的測試開關（測試模式預設不放）
///   -rencanTower away      妖怪廚房：離開了九小時（配 -rencanSeed demo，下面三個也是，hit 配 realm0 到 5）
///   -rencanTower boss      妖怪廚房：一打開就在關主戰，打到一半
///   -rencanTower lost      妖怪廚房：關主剛跑掉，打不過的卡
///   -rencanTower won       妖怪廚房：剛打贏關主的卡
///   -rencanTower hit       妖怪廚房：停在第一劍打中的那一格，看六境的動畫
///   -rencanTower skill -rencanTowerSkill 推   妖怪廚房：停在那一招打中的那一格（腿、推、拉、居家）
///   -rencanTowerSmall      妖怪廚房：整頁框成 375×667，看小螢幕的排法
///   -rencanTower off       妖怪廚房：遊戲層的開關先關掉
@MainActor
enum UITestSupport {
    static var isUITest: Bool {
        #if DEBUG
            return ProcessInfo.processInfo.arguments.contains("-rencanUITest")
        #else
            return false
        #endif
    }

    /// 設定頁最下面要不要放更新提示的測試開關（App/UpdateNoticeSetup.swift）。
    static var showsUpdateNoticeTools: Bool {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            return isUITest && arguments.contains("-rencanUpdateNoticeTools")
        #else
            return false
        #endif
    }

    /// 慶祝畫面要不要等人點才關。XCUITest 每個動作前會等 app 閒下來，等得久的時候
    /// 4.5 秒的慶祝已經自己關了，測試就看不到（第三輪檢查線紅過一次，Limrun 實機上是正常的）。
    static var holdsCelebration: Bool {
        #if DEBUG
            return isUITest && ProcessInfo.processInfo.arguments.contains("-rencanHoldCelebration")
        #else
            return false
        #endif
    }

    /// 測試模式下境界碑的立繪不動：畫面一直在變，XCUITest 每個動作前等 app 閒下來會等很久，
    /// 截圖也每次不一樣。帶 -rencanPlayPortrait 的那一支測試例外，它專門隔幾秒截兩張圖比有沒有在動。
    static var holdsPortraitStill: Bool {
        #if DEBUG
            return isUITest && !ProcessInfo.processInfo.arguments.contains("-rencanPlayPortrait")
        #else
            return false
        #endif
    }

    static func seedIfAsked(_ services: AppServices) throws {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            guard isUITest, let index = arguments.firstIndex(of: "-rencanSeed") else { return }
            guard arguments.indices.contains(index + 1) else { return }
            try seed(arguments[index + 1], into: services)
        #endif
    }

    #if DEBUG
        private static func seed(_ name: String, into services: AppServices) throws {
            let context = services.container.mainContext
            switch name {
            case "profile":
                try services.store.saveProfile(heightCm: 174, sex: .male)
            case "female":
                try services.store.saveProfile(heightCm: 160, sex: .female)
                context.insert(measurement(60, 23, daysAgo: 3, lean: 46))
            case "demo":
                try seedDemo(liftsDaysBack: 0, into: services)
            case "away":
                try seedDemo(liftsDaysBack: 40, into: services)
            case "heavy":
                try UITestHeavySeed.seed(into: services)
            case "gateAfter":
                try services.store.saveProfile(heightCm: seedHeightCm, sex: .male)
                // 72 公斤 12.5%：去脂 63，FFMI 21.19，體魄 939，金丹初期
                context.insert(measurement(72, 12.5, daysAgo: 40, lean: nil))
                context.insert(measurement(80, 24, daysAgo: 1, lean: nil))
            case "unstable":
                try seedRealm(unstableSeedRealmIndex, bodyFat: 24, into: services)
            default:
                guard name.hasPrefix(realmSeedPrefix),
                    let realmIndex = Int(name.dropFirst(realmSeedPrefix.count)),
                    Tables.realms.indices.contains(realmIndex)
                else { return }
                try seedRealm(realmIndex, bodyFat: 12, into: services)
            }
            try context.save()
        }

        /// 示範資料。liftsDaysBack 把修煉全部往前推幾天，量測不動。
        private static func seedDemo(liftsDaysBack: Int, into services: AppServices) throws {
            let context = services.container.mainContext
            try services.store.saveProfile(heightCm: 174, sex: .male)
            context.insert(measurement(71, 17, daysAgo: 70, lean: nil))
            context.insert(measurement(70.8, 15.2, daysAgo: 40, lean: nil))
            context.insert(measurement(70.4, 14.2, daysAgo: 9, lean: nil))
            for record in demoLifts(daysBack: liftsDaysBack) {
                context.insert(record)
            }
        }

        private static let seedHeightCm: Double = 174
        private static let realmSeedPrefix = "realm"

        /// unstable 種子落在哪一境：金丹（序號 1）。
        private static let unstableSeedRealmIndex = 1
        /// 門檻再多塞幾天，落在那一境初期裡面一點，不貼著門檻。
        private static let seedExtraDays = 3
        /// 每天那一筆：深蹲 20 公斤，輕到沒有功法等級，修為只有道行。
        private static let seedLightKg: Double = 20
        /// 量測用的去脂體重。身高 174 時是 FFMI 16.99，不到男性參考表起算的 17，體魄是 0，不會把境界推高。
        private static let seedLeanKg: Double = 50.3

        /// 落在第 realmIndex 境初期：境界看修為，所以從今天往回每天塞一筆修煉，天數是那一境初期的
        /// 門檻除以一天的道行再多幾天；另外塞一筆量測，來源列、根基那一句才有東西。
        private static func seedRealm(
            _ realmIndex: Int, bodyFat: Double, into services: AppServices
        ) throws {
            let position = realmIndex * Tables.stages.count
            guard Tables.stageThresholds.indices.contains(position) else { return }
            let context = services.container.mainContext
            try services.store.saveProfile(heightCm: seedHeightCm, sex: .male)
            let weight = seedLeanKg / (1 - bodyFat / 100)
            context.insert(measurement(weight, bodyFat, daysAgo: 1, lean: seedLeanKg))
            // 修為只靠道行堆：門檻除以一天的點數就是要塞幾天（.vibe/修為制規則.md 第三節）。
            let daysToThreshold = Tables.stageThresholds[position] / Tables.pointsPerTrainDay
            let dayCount = daysToThreshold + seedExtraDays
            for index in 0..<dayCount {
                // 越早的日子建立時間越早，照建立時間排出來才是由舊到新。
                let record = LiftRecord(
                    day: DayStamp.day(offsetFromToday: -index), move: .squat, kg: seedLightKg,
                    reps: 5, sets: 3, bodyweightKg: nil, source: .manual,
                    createdAt: Date(timeIntervalSinceNow: Double(-index - 1))
                )
                context.insert(record)
            }
        }

        private static func measurement(
            _ kg: Double, _ bodyFat: Double, daysAgo: Int, lean: Double?
        ) -> Measurement {
            Measurement(
                day: DayStamp.day(offsetFromToday: -daysAgo), weightKg: kg,
                bodyFatPercent: bodyFat, leanMassKg: lean, source: .manual
            )
        }

        /// 九天、四門功法，重量慢慢加；最後兩筆在今天（daysBack 是 0 的時候）。
        private static func demoLifts(daysBack: Int) -> [LiftRecord] {
            var records: [LiftRecord] = []
            func add(_ move: MoveKey, _ kg: Double, daysAgo: Int) {
                let record = LiftRecord(
                    day: DayStamp.day(offsetFromToday: -daysAgo - daysBack), move: move, kg: kg,
                    reps: 5, sets: 3, bodyweightKg: nil, source: .manual,
                    createdAt: Date(timeIntervalSinceNow: Double(records.count - 100))
                )
                records.append(record)
            }
            add(.squat, 80, daysAgo: 30)
            add(.bench, 55, daysAgo: 30)
            add(.squat, 85, daysAgo: 24)
            add(.dead, 110, daysAgo: 24)
            add(.bench, 57.5, daysAgo: 18)
            add(.pull, 0, daysAgo: 18)
            add(.squat, 90, daysAgo: 12)
            add(.dead, 120, daysAgo: 8)
            add(.bench, 60, daysAgo: 6)
            add(.pull, 5, daysAgo: 4)
            add(.squat, 95, daysAgo: 2)
            add(.squat, 100, daysAgo: 0)
            add(.bench, 62.5, daysAgo: 0)
            return records
        }
    #endif
}

// MARK: 妖怪廚房（2026-12-20 加在檔尾）

extension UITestSupport {
    /// 打怪的進度存在哪。UI 測試用另一份存檔，不碰平常那一份；每次開 app 先清空（prepareTower），
    /// 所以每支測試都從全新的進度開始。存檔還是真的寫、真的讀，測試才走得到讀檔那條路。
    static var towerDefaults: UserDefaults? {
        #if DEBUG
            if isUITest {
                return UserDefaults(suiteName: towerSuiteName)
            }
        #endif
        return .standard
    }

    /// UI 測試每次開 app：清掉上一支測試留下的進度，遊戲層的開關回到預設（開）；
    /// 帶 -rencanTower off 就先關掉。不是 UI 測試什麼都不做。
    static func prepareTower() {
        #if DEBUG
            guard isUITest else { return }
            let standard = UserDefaults.standard
            standard.removePersistentDomain(forName: towerSuiteName)
            if argument(after: "-rencanTower") == "off" {
                standard.set(false, forKey: TowerCenter.enabledKey)
            } else {
                standard.removeObject(forKey: TowerCenter.enabledKey)
            }
        #endif
    }

    /// -rencanTower 後面那個字。
    enum TowerScene: String {
        case away
        case boss
        case lost
        case won
        case hit
        case skill
        case off
    }

    /// 這次要把戰場停在哪一刻；沒帶是 nil。
    static var towerScene: TowerScene? {
        #if DEBUG
            guard isUITest else { return nil }
            return argument(after: "-rencanTower").flatMap(TowerScene.init(rawValue:))
        #else
            return nil
        #endif
    }

    /// 要停在哪一招打中的那一格；沒帶是 nil。
    static var towerSkill: MoveGroup? {
        #if DEBUG
            guard towerScene == .skill else { return nil }
            return argument(after: "-rencanTowerSkill").flatMap(MoveGroup.init(rawValue:))
        #else
            return nil
        #endif
    }

    /// 戰場要框成多大；平常是 nil，用整個螢幕。
    static var towerFrame: CGSize? {
        #if DEBUG
            let arguments = ProcessInfo.processInfo.arguments
            guard isUITest, arguments.contains("-rencanTowerSmall") else { return nil }
            return CGSize(width: 375, height: 667)
        #else
            return nil
        #endif
    }

    /// 跳到指定那一刻最多走幾拍：十隻小怪加一場關主戰綽綽有餘。
    static let towerJumpBeats = 4000

    /// 帶 -rencanTower（off 以外）時把一份進度寫進測試用的存檔，TowerCenter 建起來就讀到它。
    /// 要在示範資料塞完之後叫：停在哪一層是照那份資料的戰力算的。
    static func seedTowerIfAsked(_ services: AppServices) throws {
        #if DEBUG
            guard let scene = towerScene, scene != .off else { return }
            guard let defaults = towerDefaults else { return }
            let digest = try services.store.digest(today: DayStamp.today)
            let progress = towerProgress(scene, digest: digest)
            let data = try JSONEncoder().encode(progress)
            defaults.set(data, forKey: TowerCenter.progressKey)
        #endif
    }

    #if DEBUG
        private static let towerSuiteName = "rencan.uitest.tower"
        private static let towerSeedStones = 2600
        /// 九小時沒結算：比離線上限（八小時起）久。
        private static let towerSeedAwaySeconds: Double = 32_400
        /// 打不過的那幾張，停在打得贏的最後一層再往上幾層，剩的血才看得出來。
        private static let towerSeedExtraFloors = 3

        private static func argument(after name: String) -> String? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: name) else { return nil }
            return arguments.indices.contains(index + 1) ? arguments[index + 1] : nil
        }

        /// 照示範資料的戰力找出第一層打不贏的，再看要停在哪一刻。
        private static func towerProgress(_ scene: TowerScene, digest: Digest) -> TowerProgress {
            var progress = TowerProgress()
            progress.stones = towerSeedStones
            progress.ownedDecor = [TowerTables.decor[0].code]
            progress.skillLevels = [MoveGroup.legs.rawValue: 8, MoveGroup.push.rawValue: 3]
            let force = TowerForce(power: TowerPower(digest: digest), progress: progress)
            let floors = 0..<TowerTables.floorsPerRound
            let last = floors.upperBound - 1
            let blocked = floors.first { !force.canBeatBoss(floorIndex: $0) } ?? last
            let isBeatable = scene != .boss && scene != .lost
            let index = isBeatable ? max(0, blocked - 1) : min(last, blocked + towerSeedExtraFloors)
            progress.zone = index / TowerTables.floorsPerZone
            progress.floor = index % TowerTables.floorsPerZone
            let isAtBoss = [.boss, .lost, .won].contains(scene)
            progress.killsInFloor = isAtBoss ? TowerTables.killsPerFloor : 0
            let away = scene == .away ? towerSeedAwaySeconds : 0
            progress.lastSettledAt = Date().timeIntervalSince1970 - away
            return progress
        }
    #endif
}
