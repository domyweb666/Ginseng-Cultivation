import Charts
import RencanCore
import SwiftUI

private enum Metrics {
    /// 沒有陰影的白卡內距（畫布 16）
    static let cardPadding: CGFloat = 16
    static let chartHeight: CGFloat = 190
    /// 第一個點與最後一個點離圖的左右邊多遠，日期才不會被切掉
    static let plotPadding: CGFloat = 16
    static let lineStyle = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)
    /// 橫格線的虛線
    static let ruleStyle = StrokeStyle(lineWidth: 1, dash: [4, 4])
    static let pointSize: CGFloat = 8
    static let latestPointSize: CGFloat = 10
    static let pointStroke: CGFloat = 2
    /// 一般點改用圖表內建的圓。原本是 8 點的圓描 2 點邊、邊有一半在圓外：外徑 10、白色內徑 6。
    static let plainPointSize = CGSize(
        width: pointSize + pointStroke, height: pointSize + pointStroke
    )
    static let plainPointHole = CGSize(
        width: pointSize - pointStroke, height: pointSize - pointStroke
    )
    /// 圖的上下各多留這麼多 FFMI，最高與最低的線才不會貼邊
    static let domainPadding = 0.25
    /// 日期最多標幾個，再多會擠在一起
    static let maximumDateLabels = 6
    /// 橫軸最少幾天寬：全部量測都在同一天時，範圍才不會是 0 到 0
    static let minimumDaySpan = 1
}

/// FFMI 走勢（畫布 AnalysisRealm）：每次量測一個點，橫軸照日期排，
/// 隔一週和隔三個月的寬度不一樣，停了多久也看得出來。
/// （2026-11-22 分析頁審查 D1 改的；網頁版是照先後等距排。）
/// 2026-12-09 境界改看修為，FFMI 不再決定境界，圖上的境界門檻線與淡底拿掉，只畫走勢。
/// 只有一筆時不畫圖，改顯示一句話（PRD S8）。
struct FFMIChartCard: View {
    let points: [FFMIPoint]
    let today: String

    var body: some View {
        VStack(alignment: .leading, spacing: RencanLayout.itemSpacing) {
            header
            if let first = points.first, let last = points.last, points.count > 1 {
                chart(first: first, last: last)
            } else {
                Text(singleNote)
                    .font(RencanType.subheadline)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
        .padding(Metrics.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.rencan.surface, in: RoundedRectangle(cornerRadius: RencanLayout.cardCornerRadius)
        )
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("FFMI 走勢")
                .font(RencanType.headline)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if points.count > 1 {
                Text("共 \(points.count) 次量測")
                    .font(RencanType.footnote)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
    }

    private var singleNote: String {
        guard let only = points.first else { return "還沒有量測紀錄。" }
        let value = Formulas.fmt(only.ffmi, digits: 1)
        return "目前只有一次量測（FFMI \(value)）。下個月再量一次，這裡就會畫出 FFMI 的走勢。"
    }

    // MARK: 圖

    private func chart(first: FFMIPoint, last: FFMIPoint) -> some View {
        Chart {
            marks
        }
        .chartXScale(
            domain: 0...max(Metrics.minimumDaySpan, last.dayOffset),
            range: .plotDimension(padding: Metrics.plotPadding)
        )
        .chartYScale(domain: valueDomain(fallback: first.ffmi))
        .chartXAxis { dateAxis }
        .chartYAxis { valueAxis }
        .frame(height: Metrics.chartHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(chartLabel(first: first, last: last))
    }

    @ChartContentBuilder
    private var marks: some ChartContent {
        ForEach(points.indices, id: \.self) { index in
            LineMark(
                x: .value("距第一次量測幾天", points[index].dayOffset),
                y: .value("FFMI", points[index].ffmi)
            )
            .foregroundStyle(Color.rencan.accent)
            .lineStyle(Metrics.lineStyle)
        }
        // 其他點是空心小圓，用兩層內建的實心圓疊出來：外面 10 點主色，裡面 6 點白卡色。
        // 自訂形狀與標註每個點都掛，量了幾年會變慢，所以只留給最新那一點（2026-11-26 性能審查）。
        ForEach(points.indices.dropLast(), id: \.self) { index in
            pointMark(points[index])
                .symbol(BasicChartSymbolShape.circle)
                .symbolSize(Metrics.plainPointSize)
                .foregroundStyle(Color.rencan.accent)
            pointMark(points[index])
                .symbol(BasicChartSymbolShape.circle)
                .symbolSize(Metrics.plainPointHole)
                .foregroundStyle(Color.rencan.surface)
        }
        if let latest = points.last {
            pointMark(latest)
                .symbol { latestSymbol }
                .annotation(position: .top) { latestLabel(latest) }
        }
    }

    private func pointMark(_ point: FFMIPoint) -> PointMark {
        PointMark(
            x: .value("距第一次量測幾天", point.dayOffset),
            y: .value("FFMI", point.ffmi)
        )
    }

    /// 最新那一點是實心的大圓。
    private var latestSymbol: some View {
        Circle()
            .fill(Color.rencan.accent)
            .overlay(Circle().stroke(Color.rencan.accent, lineWidth: Metrics.pointStroke))
            .frame(width: Metrics.latestPointSize, height: Metrics.latestPointSize)
    }

    /// 只有最新那一點上面寫數字。
    private func latestLabel(_ point: FFMIPoint) -> some View {
        Text(Formulas.fmt(point.ffmi, digits: 1))
            .font(RencanType.caption.weight(.bold))
            .foregroundStyle(Color.rencan.textPrimary)
    }

    // MARK: 軸

    private var dateAxis: some AxisContent {
        AxisMarks(values: labelDayOffsets) { value in
            AxisValueLabel(anchor: .top) {
                Text(dateLabel(value))
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
    }

    /// 縱軸：刻度交給圖表自己挑，左邊寫 FFMI 的數字。
    private var valueAxis: some AxisContent {
        AxisMarks(position: .leading) { value in
            AxisGridLine(stroke: Metrics.ruleStyle)
                .foregroundStyle(Color.rencan.fieldBorder)
            AxisValueLabel {
                Text(valueLabel(value))
                    .font(RencanType.caption)
                    .foregroundStyle(Color.rencan.textSecondary)
            }
        }
    }

    /// 哪幾個點底下標日期（回傳它們距第一次量測幾天）。橫軸照日期排之後，兩次量測可能靠得很近，
    /// 所以從最新那一筆往回挑：跟上一個標了日期的點至少隔「整段天數分成幾格」的一格，才再標一個。
    private var labelDayOffsets: [Int] {
        guard let last = points.last else { return [] }
        let gaps = Metrics.maximumDateLabels - 1
        let minimumGap = max(Metrics.minimumDaySpan, (last.dayOffset + gaps - 1) / gaps)
        var labelled = [last.dayOffset]
        var previous = last.dayOffset
        for point in points.dropLast().reversed() where previous - point.dayOffset >= minimumGap {
            labelled.append(point.dayOffset)
            previous = point.dayOffset
        }
        return labelled.reversed()
    }

    private func dateLabel(_ value: AxisValue) -> String {
        guard let dayOffset = value.as(Int.self),
            let point = points.last(where: { $0.dayOffset == dayOffset })
        else { return "" }
        return DayStamp.short(point.date, today: today)
    }

    private func valueLabel(_ value: AxisValue) -> String {
        guard let ffmi = value.as(Double.self) else { return "" }
        return Formulas.fmt(ffmi, digits: 1)
    }

    // MARK: 範圍

    /// 縱軸範圍：包住所有的點，上下再留一點空。
    private func valueDomain(fallback: Double) -> ClosedRange<Double> {
        let values = points.map(\.ffmi)
        let lowest = values.min() ?? fallback
        let highest = values.max() ?? fallback
        return (lowest - Metrics.domainPadding)...(highest + Metrics.domainPadding)
    }

    private func chartLabel(first: FFMIPoint, last: FFMIPoint) -> String {
        let from = DayStamp.monthDay(first.date, today: today)
        let until = DayStamp.monthDay(last.date, today: today)
        let start = Formulas.fmt(first.ffmi, digits: 1)
        let end = Formulas.fmt(last.ffmi, digits: 1)
        return "FFMI 走勢，共 \(points.count) 次量測，從\(from)的 \(start) 到\(until)的 \(end)"
    }
}
