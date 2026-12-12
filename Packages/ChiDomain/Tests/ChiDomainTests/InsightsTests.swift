import ChiDomain
import Foundation
import Testing

struct InsightsTests {
    let november = StatsPeriod.containing(testNow, kind: .month)

    @Test("T-DOM-STAT-01 giao dịch đúng lúc kết thúc kỳ không được tính")
    func halfOpen() {
        let food = category("Ăn uống")
        let items = [spend(100, food, at: november.interval.start), spend(50, food, at: november.interval.end)]
        #expect(Insights.total(items, in: november.interval) == Money(100))
    }

    @Test("T-DOM-STAT-03 phần trăm so với kỳ trước")
    func change() {
        #expect(Insights.changePercent(current: Money(150), previous: Money(100)) == 50)
        #expect(Insights.changePercent(current: Money(50), previous: Money(100)) == -50)
        #expect(Insights.changePercent(current: Money(1), previous: .zero) == nil)
        #expect(Insights.changePercent(current: .zero, previous: .zero) == nil)
    }

    @Test("T-DOM-STAT-04 làm tròn xa số 0")
    func rounding() {
        #expect(Insights.changePercent(current: Money(1_005), previous: Money(1_000)) == 1)
        #expect(Insights.changePercent(current: Money(995), previous: Money(1_000)) == -1)
    }

    @Test("T-DOM-STAT-05 danh mục cha gồm cả con; chi tiết có dòng (chung)")
    func rollUp() {
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let items = [spend(100_000, food), spend(300_000, lunch)]
        let top = Insights.topLevelTotals(items, categories: [food, lunch], in: november.interval)
        #expect(top.count == 1)
        #expect(top[0].total == Money(400_000) && top[0].hasChildren)

        let children = Insights.childTotals(items, parentID: food.id, categories: [food, lunch], in: november.interval)
        #expect(children.map(\.total) == [Money(300_000), Money(100_000)])
        #expect(children[1].isDirectParentRow && children[1].displayName == "Ăn uống (chung)")
    }

    @Test("T-DOM-STAT-06 dòng (chung) bằng 0 thì không có")
    func noDirectRow() {
        let food = category("Ăn uống")
        let lunch = category("Ăn trưa", parent: food)
        let children = Insights.childTotals([spend(300_000, lunch)], parentID: food.id, categories: [food, lunch], in: november.interval)
        #expect(children.count == 1 && !children[0].isDirectParentRow)
    }

    @Test("T-DOM-STAT-07 tỷ lệ")
    func share() {
        #expect(Insights.shareText(Money(1), of: Money(1_000)) == "<1%")
        #expect(Insights.shareText(.zero, of: Money(1_000)) == "0%")
        #expect(Insights.shareText(Money(370), of: Money(1_000)) == "37%")
    }

    @Test("T-DOM-STAT-08 danh mục ẩn vẫn được thống kê")
    func hiddenCounts() {
        let hidden = category("Giặt ủi", hidden: true)
        #expect(Insights.topLevelTotals([spend(20_000, hidden)], categories: [hidden], in: november.interval).count == 1)
    }

    @Test("T-DOM-STAT-09 số cột xu hướng")
    func trendBuckets() {
        let week = StatsPeriod.containing(testNow, kind: .week)
        let year = StatsPeriod.containing(testNow, kind: .year)
        #expect(Insights.trend([], period: week).count == 7)
        #expect(Insights.trend([], period: november).count == 30)
        #expect(Insights.trend([], period: year).count == 12)
        #expect(Insights.trend([], period: .custom(from: date(2026, 10, 1), to: date(2026, 10, 31))).count == 31)
        #expect(Insights.trend([], period: .custom(from: date(2026, 9, 15), to: date(2026, 11, 20))).count == 3)
    }

    @Test("T-DOM-STAT-09 cột tháng của kỳ tùy chọn cộng đúng")
    func trendSums() {
        let food = category("Ăn uống")
        let period = StatsPeriod.custom(from: date(2026, 9, 15), to: date(2026, 11, 20))
        let items = [spend(10, food, at: date(2026, 9, 20)), spend(20, food, at: date(2026, 10, 2)), spend(30, food, at: date(2026, 11, 19))]
        #expect(Insights.trend(items, period: period).map(\.total) == [Money(10), Money(20), Money(30)])
    }

    @Test("T-DOM-STAT-10 so sánh cùng kỳ khi tháng chưa hết")
    func comparable() {
        let previous = november.previousComparable(now: date(2026, 11, 27, 10))
        #expect(previous.start == date(2026, 10, 1))
        #expect(previous.end == date(2026, 10, 27, 10))
    }

    @Test("T-DOM-STAT-11 tháng trước ngắn hơn thì tính đến hết tháng trước")
    func shorterMonth() {
        let march = StatsPeriod.containing(date(2026, 3, 31, 12), kind: .month)
        #expect(march.previousComparable(now: date(2026, 3, 31, 12)).end == date(2026, 3, 1))
    }

    @Test("Lũy kế theo ngày đến hôm nay")
    func cumulative() {
        let food = category("Ăn uống")
        let items = [spend(10, food, at: date(2026, 11, 1, 9)), spend(5, food, at: date(2026, 11, 3, 9)), spend(99, food, at: date(2026, 11, 29, 9))]
        let points = Insights.cumulativeByDay(items, month: november.interval, upTo: testNow)
        #expect(points.count == 28)
        #expect(points[0].total == Money(10) && points[2].total == Money(15) && points.last?.total == Money(15))
    }
}
