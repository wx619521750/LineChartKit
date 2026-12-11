import UIKit

//用于oc使用
@objcMembers public class ChartPoint:NSObject{
    /// 供 Objective-C 传入的数据 X 值，时间图使用 Unix 秒。
    public var x:CGFloat = 0
    /// 供 Objective-C 传入的数据 Y 值，量纲由图表类型决定。
    public var y:CGFloat = 0

    /// 创建供 Objective-C 使用的零坐标数据点。
    public override init() {
        super.init()
    }
}
//用于oc使用
@objc public enum XSChartType: Int {
    case radon = 1
    case temperature
    case humidity
}

//提供给oc 定义样式
public extension ChartModel{
    /// 利用传入的原始点与图表类型创建预设模型。氡浓度预设的默认阈值为 30 和 98。
    /// - Parameters:
    ///   - points: 传入的原始图表点，视图加载时按 X 排序。
    ///   - type: 应用的图表预设类型。
    @objc convenience init(points:[ChartPoint],type:XSChartType) {
        self.init(points: points, type: type, minThreshold: 30, maxThreshold: 98)
    }

    /// 将 Objective-C 可用的点逐一转换为绘制模型，再应用对应图表预设。
    /// - Parameters:
    ///   - points: 原始数据点，保留传入顺序，视图加载时再排序。
    ///   - type: 氡浓度、温度或湿度。
    ///   - minThreshold: 氡浓度的低阈值。
    ///   - maxThreshold: 氡浓度的高阈值。
    @objc convenience init(points:[ChartPoint], type:XSChartType, minThreshold: Double, maxThreshold: Double) {
        self.init()

        var modelPoints = [ChartPointModel]()
        for point in points {
            let item = ChartPointModel()
            item.style = .normal
            item.x = point.x
            item.y = point.y
            modelPoints.append(item)
        }
        lineModel.points = modelPoints

        switch type {
        case .radon:
            setupRadonStyle(minThreshold: minThreshold, maxThreshold: maxThreshold)
        case .temperature:
            setupTemperatureStyle()
        case .humidity:
            setupHumidityStyle()
        default:
            break
        }
    }

    /// 就地应用氡浓度预设。两个阈值确定参考线、三个描边色带和 Y 轴自适应必须覆盖的区间。
    /// - Parameters:
    ///   - minThreshold: 氡浓度低阈值，同时约束 Y 轴自适应范围。
    ///   - maxThreshold: 氡浓度高阈值，同时约束 Y 轴自适应范围。
    private func setupRadonStyle(minThreshold: Double, maxThreshold: Double) {

        chartContentInsert = .init(top: 8, left: 40, bottom: 60, right: 40)
        yRangeType = .selfAdaptVisibleWithMinMax(min: minThreshold, max: maxThreshold)
        lineModel.datalineStyle = .monotoneCubic(width: 3, color: .black)
        enableDeceleration = true
        topAxisLineStyle    = .none
        rightAxisLineStyle  = .none
        leftAxisLineStyle   = .none
        bottomAxisLineStyle = .dashLine(width: 1, color: .axisLineColor, lengths: [5, 5])

        bottomAxisLabelStyel      = .bottom(color: .bottomLabelColor, font: .systemFont(ofSize: 11), offset: 8)
        rightAxisLabelStyel       = .left(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)
        rightAxisMaxMinStyel      = .none
        rightAxisDataMaxMinStyel  = .left(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)
        rightAxisDataAvarageStyle  = .right(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)

        bottomAxisMaxMinStyel     = .bottom(color: .rightLabelColor, font: .systemFont(ofSize: 11), offset: 20)
        bottomAxisFlowDateStyel = .bottom(color: .rightLabelColor, font: .systemFont(ofSize: 11), offset: 0)
        bottomAxisFlowDateDirection = .fromLeft
        horizontalLines = [
            .init(y: maxThreshold, lineStyle: .dashLine(width: 1, color: .lineColorRed, lengths: [5, 5]),
                  lableStyle: .left(color: .lineColorRed, font: .systemFont(ofSize: 11), offset: 0)),
            .init(y: minThreshold, lineStyle: .dashLine(width: 1, color: .lineColorGreen,  lengths: [5, 5]),
                  lableStyle: .left(color: .lineColorGreen,  font: .systemFont(ofSize: 11), offset: 0))
        ]
        verticalColorRnages = [
            .init(top: 100000000, bottom: maxThreshold, topColor: .lineColorRed,bottomColor: .lineColorRed),
            .init(top:  maxThreshold, bottom: minThreshold, topColor: .lineColorYellow,bottomColor: .lineColorYellow),
            .init(top:  minThreshold, bottom:  0, topColor: .lineColorGreen,bottomColor: .lineColorGreen)
        ]

        horizontalAxisFullFrame = false
        verticalAxisFullFrame   = false
        bottomGraduationStepType = .dateAdapt
        gapStyle = .distance(7200)
        XRangeType              = .limitedByData
        xAxisCenterCrossLineStyle = .none
        xAxisCenterCrossLineStyle = .dashLine(width: 1, color: .red, lengths: [4,2])
        doubleTapBehavior = .zoomIn
        maximumXRange = 3600*24*180
        dateModeWidthRanges = [
            (.hour, 0..<0),
            (.day, 0..<3600*24*2.0),
            (.week, 3600*24*2.0..<3600*24*20.0),
            (.month, 3600*24*20.0..<3600*24*100.0),
            (.year, 3600*24*100.0..<3600*24*365.0)
        ]
    }

    /// 就地应用温度预设。使用带边距的可视 Y 范围、蓝色曲线色带和自适应日期刻度。
    private func setupTemperatureStyle() {

        chartContentInsert = .init(top: 8, left: 0, bottom: 40, right: 0)
        yRangeType = .selfAdaptVisibleWithType(type: .temperature)
        lineModel.datalineStyle = .bezier(width: 3, color: .black)
        enableDeceleration = true

        topAxisLineStyle    = .none
        rightAxisLineStyle  = .none
        leftAxisLineStyle   = .none
        bottomAxisLineStyle = .dashLine(width: 1, color: .axisLineColor, lengths: [5, 5])

        bottomAxisLabelStyel      = .bottom(color: .bottomLabelColor, font: .systemFont(ofSize: 11), offset: 8)
        rightAxisLabelStyel       = .left(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)
        rightAxisMaxMinStyel      = .none
        rightAxisDataMaxMinStyel  = .left(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)
        bottomAxisMaxMinStyel     = .bottom(color: .rightLabelColor, font: .systemFont(ofSize: 11), offset: 0)
        horizontalLines = []
        verticalColorRnages = [.init(top: 100, bottom: -50, topColor: .lineColorBlue,bottomColor: .lineColorBlue)]
        horizontalAxisFullFrame = true
        verticalAxisFullFrame   = false
        bottomGraduationType          = .none
        bottomGraduationStepType = .dateAdapt
        gapStyle = .distance(7200)
        XRangeType              = .limitedByData
    }

    /// 就地应用湿度预设。Y 轴自适应限制在 0 至 100，并使用蓝色曲线色带。
    private func setupHumidityStyle() {

        chartContentInsert = .init(top: 8, left: 0, bottom: 40, right: 0)
        yRangeType = .selfAdaptVisibleWithType(type: .humidity)
        lineModel.datalineStyle = .bezier(width: 3, color: .black)
        enableDeceleration = true

        topAxisLineStyle    = .none
        rightAxisLineStyle  = .none
        leftAxisLineStyle   = .none
        bottomAxisLineStyle = .dashLine(width: 1, color: .axisLineColor, lengths: [5, 5])

        bottomAxisLabelStyel      = .bottom(color: .bottomLabelColor, font: .systemFont(ofSize: 11), offset: 8)
        rightAxisLabelStyel       = .left(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)
        rightAxisMaxMinStyel      = .none
        rightAxisDataMaxMinStyel  = .left(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)
        bottomAxisMaxMinStyel     = .bottom(color: .rightLabelColor, font: .systemFont(ofSize: 11), offset: 0)

        horizontalLines = []
        verticalColorRnages = [.init(top: 100, bottom: 0, topColor: .lineColorBlue,bottomColor: .lineColorBlue)]

        horizontalAxisFullFrame = true
        verticalAxisFullFrame   = false
        bottomGraduationType          = .none
        bottomGraduationStepType = .dateAdapt
        gapStyle = .distance(7200)
        XRangeType              = .limitedByData
    }
}

@objc
extension UIColor {
    /// 氡浓度低阈值线和低值色带使用的绿色。
    @objc static let lineColorGreen = UIColor.hex(0x56C06F)
    /// 氡浓度两条阈值之间的描边色带使用的黄色。
    @objc static let lineColorYellow = UIColor.hex(0xFFCF31)
    /// 氡浓度高阈值线和高值色带使用的红色。
    @objc static let lineColorRed = UIColor.hex(0xE67077)
    /// 温度和湿度的曲线色带使用的蓝色。
    @objc static let lineColorBlue = UIColor.hex(0x68A7ED)

    /// 内置预设的浅灰色轴线。
    @objc static let axisLineColor = UIColor.hex(0xeeeeee)
    /// 内置预设的常规底部刻度文字配色。
    @objc static let bottomLabelColor = UIColor.hex(0x666666)
    /// 内置预设的右侧标签配色，也用于底部首尾标签。
    @objc static let rightLabelColor = UIColor.hex(0x999999)
}
