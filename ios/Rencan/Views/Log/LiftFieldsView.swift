import RencanCore
import SwiftUI

/// 記一筆與編輯共用的四個欄位：重量、次數、組數、日期（照畫布 LogSheet）。
/// 欄位數定死就是這四個加功法，不准再多（產品定稿「邊界」）。
/// 居家功法（2026-12-12）在家不用器材，沒有重量那格；棒式的「次數」寫成「秒數」，一次加減 5 秒。
/// 2026-12-20 手感層：重量上面畫一支槓鈴（BarbellView），加減一次滑上、拿下一片；次數、組數中間的數字
/// 是撥輪（CountWheel）。加減鈕都還在，按住照樣連走。每走一格震一下，一個動作只震一次。
struct LiftFieldsView: View {
    let move: Move
    /// 那一天的體重；沒量過是 nil。引體向上的標題要寫自重幾公斤。
    let bodyweightKg: Double?
    @Binding var kg: Double
    @Binding var reps: Int
    @Binding var sets: Int
    @Binding var date: Date
    /// 表單上這一組會破這門的紀錄：槓鈴微彎、右上角寫「新紀錄」。編輯一筆時不看這個。
    var isRecord = false
    /// 上一次加減重量之後是不是已經在破紀錄；剛跨過去那一下才重震。
    @State private var wasRecord = false
    /// 使用者按了幾次重量的加減鈕。震動看它，不看重量本身：換功法、帶入上次的數字時重量也會變，那不該震。
    @State private var kgStepCount = 0

    /// 重量一次加減多少（槓片最小一對 1.25 公斤）。
    private static let kgStep: Double = 2.5
    /// 棒式秒數一次加減多少：一秒一秒按，撐一分鐘要按六十下。
    private static let secondsStep = 5
    /// 重量卡最上面那一列的高度：「新紀錄」標籤出現、消失時，下面的槓鈴不跟著跳。
    private static let weightHeaderHeight: CGFloat = 26

    var body: some View {
        VStack(spacing: RencanLayout.groupSpacing) {
            if move.unit == .load {
                weightCard
            }
            HStack(spacing: RencanLayout.groupSpacing) {
                if move.unit == .seconds {
                    counter(
                        "秒數", value: $reps, range: move.countRange,
                        step: LiftFieldsView.secondsStep
                    )
                } else {
                    counter("次數", value: $reps, range: move.countRange)
                }
                counter("組數", value: $sets, range: Tables.setsRange)
            }
            DatePicker("日期", selection: $date, in: ...Date(), displayedComponents: .date)
                .font(RencanType.body)
                .padding(.horizontal, RencanLayout.sectionSpacing)
                .frame(minHeight: RencanLayout.rowHeight)
                .background(
                    Color.rencan.surface,
                    in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
                )
        }
        .onChange(of: kgStepCount) {
            // 這時 isRecord 已經是加減完的結果。剛跨進破紀錄重震一下，其他時候是槓片沉沉的一下。
            let isCrossing = isRecord && !wasRecord
            wasRecord = isRecord
            if isCrossing {
                HapticsService.heavy()
            } else {
                HapticsService.plate()
            }
        }
        .onChange(of: move.key) {
            wasRecord = false
        }
    }

    /// 槓的一邊掛哪些片。引體向上這種額外負重沒有空槓，整個重量一邊一半。
    private var plates: [Double] {
        Plates.perSide(totalKg: kg, barKg: move.usesBodyweight ? 0 : Plates.barKg)
    }

    private var weightLabel: String {
        guard move.usesBodyweight else { return "重量" }
        guard let bodyweightKg else { return "多加的重量" }
        return "多加的重量（體重 \(Formulas.fmt(bodyweightKg, digits: 1)) 公斤另外算）"
    }

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: RencanLayout.chipVerticalPadding) {
            HStack(spacing: RencanLayout.itemSpacing) {
                Text(weightLabel)
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
                Spacer(minLength: 0)
                if isRecord {
                    RencanChip(text: "新紀錄")
                        .accessibilityIdentifier("lift-record")
                }
            }
            .frame(minHeight: LiftFieldsView.weightHeaderHeight)
            BarbellView(plates: plates, isBent: isRecord)
            HStack {
                RoundStepperButton(systemImage: "minus", label: "重量減 2.5 公斤") {
                    // 已經是 0 就沒有片可以拿，不震。
                    guard kg > 0 else { return }
                    kg = max(0, kg - LiftFieldsView.kgStep)
                    kgStepCount += 1
                }
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: RencanLayout.chipVerticalPadding) {
                    Text(LiftText.kg(kg))
                        .font(RencanType.bigNumber)
                        .accessibilityIdentifier("kg-value")
                    Text("公斤")
                        .font(RencanType.body)
                        .foregroundStyle(Color.rencan.textSecondary)
                }
                .accessibilityElement(children: .combine)
                Spacer()
                RoundStepperButton(systemImage: "plus", label: "重量加 2.5 公斤") {
                    kg += LiftFieldsView.kgStep
                    kgStepCount += 1
                }
            }
        }
        .padding(RencanLayout.panelPadding)
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    private func counter(
        _ title: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int = 1
    ) -> some View {
        VStack(alignment: .leading, spacing: RencanLayout.chipVerticalPadding) {
            Text(title)
                .font(RencanType.footnote)
                .foregroundStyle(Color.rencan.textSecondary)
            HStack {
                RoundStepperButton(systemImage: "minus", label: title + stepName(step, "減")) {
                    roll(value, to: max(range.lowerBound, value.wrappedValue - step))
                }
                Spacer(minLength: 0)
                CountWheel(title: title, value: value, range: range, step: step)
                Spacer(minLength: 0)
                RoundStepperButton(systemImage: "plus", label: title + stepName(step, "加")) {
                    roll(value, to: min(range.upperBound, value.wrappedValue + step))
                }
            }
        }
        .padding(RencanLayout.groupSpacing)
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    /// 加減鈕把次數、組數走到 target：真的有動才「咔」一下，頂到頭不震。
    private func roll(_ value: Binding<Int>, to target: Int) {
        guard target != value.wrappedValue else { return }
        value.wrappedValue = target
        HapticsService.tick()
    }

    /// 加減鈕念給 VoiceOver 的字：一次走一格是「加一」（UI 測試照這個字找按鈕），走 5 格是「加 5」。
    private func stepName(_ step: Int, _ verb: String) -> String {
        step == 1 ? verb + "一" : "\(verb) \(step)"
    }
}
