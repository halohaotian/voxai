import Foundation

/// 日期格式化工具。zh-Hans 本地化优先。
enum DateUtils {

    // MARK: - Relative Time

    /// 相对时间短格式："刚刚" / "3 分钟前" / "昨天 14:30" / "6月23日"
    static func relativeShort(_ date: Date) -> String {
        let now = Date()
        let interval = now.timeIntervalSince(date)

        // 未来时间或 60 秒内
        if interval < 60 {
            return "Just now"
        }

        // 60 分钟内
        let minutes = Int(interval / 60)
        if minutes < 60 {
            return "\(minutes) min ago"
        }

        // 24 小时内
        let hours = Int(interval / 3600)
        if hours < 24 {
            return "\(hours) h ago"
        }

        // 昨天
        let calendar = Calendar.current
        if calendar.isDateInYesterday(date) {
            let timeStr = timeShort(date)
            return "Yesterday \(timeStr)"
        }

        // 7 天内
        let days = Int(interval / 86400)
        if days < 7 {
            return "\(days) d ago"
        }

        // 更久 — 显示日期
        return dayMonth(date)
    }

    // MARK: - Time Short

    /// 时间短格式："14:30"
    static func timeShort(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh-Hans")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    // MARK: - Day Month

    /// 日期格式："6月23日"
    static func dayMonth(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh-Hans")
        formatter.dateFormat = "MM/dd"
        return formatter.string(from: date)
    }
}
