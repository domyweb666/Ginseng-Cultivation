import Foundation

// Siri 回的那一句話（組塊 H，PRD S17、S18）。句子在這裡組、在這裡測；
// App Intent 只負責取資料、存檔，再把這句交給 Siri，不自己拼字。
// 數字的寫法跟畫面同一套（Formulas.fmt）：1RM 寫整數、倍數寫兩位；修為本來就是整數。
// 重量的寫法跟清單那一列一樣：整數不寫小數點，引體向上寫「自重」或「自重加幾公斤」。
// 錯誤只回 RencanError 那一句，不夾數值（規矩檔第 4 節）。

public enum SiriReply {
    /// 還沒填身高、還沒選性別：等級算不出來，也不替他猜，請他先打開 app。
    public static let profileMissing = "還沒填身高和性別，先打開人蔘修煉填一下。"
    /// 一筆紀錄都沒有（PRD S18 的原句）。量一次體組成或記一筆修煉都會有境界，這句只講一條路。
    public static let notMeasured = "還沒入道，先量一次體組成。"

    // MARK: 記修煉

    /// 記下一筆之後回的話：記了什麼、這次是哪一種、估計 1RM、等級有沒有升。
    /// 沒升的時候說「這一組算某某」，不說「目前某某」：今天這組比較輕時，他的等級其實更高。
    public static func logged(
        _ judgement: LiftJudgement, move: Move, kg: Double, reps: Int, sets: Int
    ) -> String {
        let record = recordText(move: move, kg: kg, reps: reps, sets: sets)
        let head = "記下了\(record)，\(outcomeText(judgement))。"
        guard let calc = judgement.calc, let level = judgement.level else {
            return head + "量過體重才算得出等級。"
        }
        let levelName = Tables.levelNames[level]
        let levelText = judgement.isLevelUp ? "升到\(levelName)" : "這一組算\(levelName)"
        guard let strength = strengthText(calc, move: move) else {
            return head + "\(levelText)。"
        }
        return head + "\(strength)，\(levelText)。"
    }

    /// 沒記成時回的話。用 RencanError 那一句，絕不說記下了（PRD S24）。
    public static func logFailure(_ error: Error) -> String {
        if let known = error as? RencanError, known == .profileMissing { return profileMissing }
        return "這筆沒記下：\(RencanError.message(for: error))。"
    }

    // MARK: 問境界

    /// 問境界回的話。數字全部從 Digest 拿，跟境界頁是同一份。
    /// 修為制之後有任何一筆紀錄就有境界，不用先填身高性別；一筆都沒有時照舊先看有沒有填。
    public static func realmStatus(_ digest: Digest) -> String {
        guard let realm = digest.realm else {
            let isProfileMissing = digest.sex == nil || digest.heightCm == nil
            return isProfileMissing ? profileMissing : notMeasured
        }
        var text = "\(realm.standing.label)，修為 \(realm.cultivation.total)，"
        if let gap = realm.gap {
            text += "離\(gap.nextLabel)還差 \(gap.pointsNeeded)。"
        } else {
            text += "已經是最高的一期。"
        }
        // 體脂超標不擋境界，只是最新這次量測不算進體魄，多講一句要降到多少。
        if let sex = digest.sex, let body = digest.body, case .unstable = body.gate {
            let limit = Formulas.fmt(sex.bodyFatStableThresholdPercent, digits: 0)
            text += "體脂降到 \(limit)% 以下，體魄才算進修為。"
        }
        return text
    }

    /// 境界算不出來時回的話（例如某一筆的日期壞了）。
    public static func realmFailure(_ error: Error) -> String {
        guard let known = error as? RencanError else {
            return "資料讀不出來，先打開人蔘修煉看一下。"
        }
        return "資料讀不出來：\(known.message)。"
    }

    // MARK: 組句子

    /// 「坐馬樁 100 公斤 5 下」；超過一組才講組數；引體向上寫「攀雲梯自重 8 下」；
    /// 居家不講重量：「伏虎式 30 下」「鐵板橋 60 秒」。
    private static func recordText(move: Move, kg: Double, reps: Int, sets: Int) -> String {
        let setsText = sets > 1 ? " \(sets) 組" : ""
        switch move.unit {
        case .reps:
            return "\(move.artName) \(reps) 下\(setsText)"
        case .seconds:
            return "\(move.artName) \(reps) 秒\(setsText)"
        case .load:
            var load = " \(kgText(kg)) 公斤"
            if move.usesBodyweight {
                load = kg == 0 ? "不加重" : "多加 \(kgText(kg)) 公斤"
            }
            return "\(move.artName)\(load) \(reps) 下\(setsText)"
        }
    }

    /// 公斤數：整數不寫小數點，62.5 這種寫一位（跟 app 清單的寫法一樣）。
    private static func kgText(_ value: Double) -> String {
        let isWhole = value.truncatingRemainder(dividingBy: 1) == 0
        return Formulas.fmt(value, digits: isWhole ? 0 : 1)
    }

    /// 這次是哪一種，照判定規則白話表的九種結果。大小境界突破都講突破到哪一期。
    private static func outcomeText(_ judgement: LiftJudgement) -> String {
        switch judgement.outcome {
        case .majorBreakthrough, .breakthrough:
            return "境界突破到\(judgement.standing.label)"
        case .sectPromotion:
            return "宗門身分升到\(judgement.sectAfter.title)"
        case .firstLift:
            return "引氣入體"
        case .levelUp:
            return "功法突破"
        case .personalBest:
            return "功法精進"
        case .returned:
            return "出關"
        case .firstRecord:
            return "這門功法開練了"
        case .logged:
            return "修煉 +1"
        }
    }

    /// 引體向上講幾倍體重（1RM 含自己的體重，唸出來等於報體重），其他講估計 1RM；
    /// 居家回 nil：前面已經講過做了幾下、撐了幾秒，沒有公斤可講。
    private static func strengthText(_ calc: LiftCalc, move: Move) -> String? {
        guard move.unit == .load else { return nil }
        if move.usesBodyweight {
            return "等於 \(Formulas.fmt(calc.ratio, digits: 2)) 倍體重的拉力"
        }
        return "大概最重能舉 \(Formulas.fmt(calc.estimatedOneRepMaxKg, digits: 0)) 公斤"
    }
}
