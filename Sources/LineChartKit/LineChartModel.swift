//
//  LineChartModel.swift
//  ChartTest
//
//  Created by Carlo on 8/27/26.
//
import UIKit
/// 图表的样式、坐标轴范围和曲线数据。
@objcMembers public class ChartModel: NSObject{
    /// 曲线及其原始点、当前绘制点和统计结果。视图在处理数据后更新派生字段。
    public var lineModel:ChartLineModel = ChartLineModel()
    /// 从图层四边到绘图区的内边距，单位为点。参与数据坐标换算、曲线裁剪和标签定位。
    public var chartContentInsert:UIEdgeInsets = .init(top: 0, left: 0, bottom: 0, right: 0)

    
    /// 顶部水平轴线的线型、颜色与线宽。默认 .none，不绘制。
    public var topAxisLineStyle:LineStyle = .none
    /// 底部水平轴线的线型、颜色与线宽。默认 .none，不绘制。
    public var bottomAxisLineStyle:LineStyle = .none
    /// 绘图区中央的垂直参考线，默认不绘制。
    /// 设为实线或虚线后，移动时高亮最靠近中线的数据点，交互结束后尝试对齐。高亮只画圆点，底部三角形与中线同色。
    public var xAxisCenterCrossLineStyle: LineStyle = .none

    /// 中线是否开启，由 xAxisCenterCrossLineStyle 即时推导，供选点、吸附和 X 轴边界逻辑共用。
    var hasCenterCrossLine: Bool {
        if case .none = xAxisCenterCrossLineStyle { return false }
        return true
    }
    /// 左侧垂直轴线的线型、颜色与线宽。默认 .none，不绘制。
    public var leftAxisLineStyle:LineStyle = .none
    /// 右侧垂直轴线的线型、颜色与线宽。默认 .none，不绘制。
    public var rightAxisLineStyle:LineStyle = .none

    
    /// 顶部刻度标签的样式配置，当前绘制器尚未消费该配置。
    public var topAxisLabelStyel:AxisLabelStyle = .none
    /// 底部 X 轴刻度标签的配色、字体与偏移，当前使用 .bottom 绘制，默认隐藏。
    public var bottomAxisLabelStyel:AxisLabelStyle = .none
    /// 左侧刻度标签的样式配置，当前绘制器尚未消费该配置。
    public var leftAxisLabelStyel:AxisLabelStyle = .none
    /// 右侧 Y 轴刻度标签的配色、字体与偏移。.left 表示画在绘图区内侧，.right 表示画在外侧。
    public var rightAxisLabelStyel:AxisLabelStyle = .none

    /// 顶部 X 轴的刻度生成策略，当前绘制器尚未生成顶部刻度。
    public var topGraduationStepType:AxisStepType = .none
    /// 底部 X 轴的刻度生成策略。支持日期自适应、固定步距、当前范围等分及全量范围等分。
    public var bottomGraduationStepType:AxisStepType = .none
    /// 左侧 Y 轴的刻度生成策略，当前绘制器尚未生成左侧刻度。
    public var leftGraduationStepType:AxisStepType = .none
    /// 右侧 Y 轴的刻度生成策略。当前使用固定步距或当前 Y 轴范围等分。
    public var rightGraduationStepType:AxisStepType = .none
    
    /// 底部 X 轴的刻度线样式，配置的是标线长度、宽度与颜色。刻度数值由 bottomGraduationStepType 决定。
    public var bottomGraduationType:GraduationType = .none
    /// 右侧 Y 轴的刻度线样式，配置的是标线长度、宽度与颜色。刻度数值由 rightGraduationStepType 决定。
    public var rightGraduationType:GraduationType = .none


    /// 顶部 X 轴范围的端点标签样式，当前绘制器尚未绘制这组标签。
    public var topAxisMaxMinStyel:AxisLabelStyle = .none
    /// 底部窗口首尾 X 值对应的时间标签样式，与底部间隔刻度独立。
    public var bottomAxisMaxMinStyel:AxisLabelStyle = .none
    /// 左侧 Y 轴范围的端点标签样式，当前绘制器尚未绘制这组标签。
    public var leftAxisMaxMinStyel:AxisLabelStyle = .none
    /// 右侧 Y 轴窗口上下界的标签样式。它表示坐标轴边界值，与绘制点的最值标签是两套配置。
    public var rightAxisMaxMinStyel:AxisLabelStyle = .none

    
    /// 右侧数据极值标签和辅助虚线的样式。极值来自窗口内实际参与绘制的普通点，使用 .left 或 .right 开启。
    public var rightAxisDataMaxMinStyel:AxisLabelStyle = .none
    /// 右侧平均值标签和辅助虚线的样式。平均值来自窗口内未经采样的普通点，使用 .left 或 .right 开启。
    public var rightAxisDataAvarageStyle:AxisLabelStyle = .none

    
    /// 水平参考线列表。每条线按数据 Y 值定位，并可带自定义富文本标签。
    public var horizontalLines:[HorizontalLine] = []
    /// 垂直参考线列表。每条线按数据 X 值定位，绘制限制在内容区内。
    public var verticalLines:[VerticalLine] = []
    /// 曲线描边的 Y 值色带。空数组使用 datalineStyle 的颜色。
    /// 所有色带的上下颜色相同时按纯色描边，否则沿 Y 方向绘制渐变。
    public var verticalColorRnages:[VerticalColorRange] = []

    /// 曲线下方填充的 Y 值色带，与曲线描边分开配置。为 nil 或空数组时省略填充。
    public var verticalBGColorRnages:[VerticalColorRange]? = nil
    /// Gap 及中线选点的距离策略。相邻点的 X 距离超过设定值时显示断点。
    /// 中线候选点距中线的 X 距离超过同一阈值时清除高亮并跳过吸附。.none 关闭 Gap 与距离限制。
    public var gapStyle: GapStyle = .none
    /// 相邻点的屏幕 X 距离小于此阈值时，曲线段改用直线。单位为点，默认 2，设为 0 可关闭。
    public var bezierToLineMinDistance: CGFloat = 2
    /// 捏合缩放后的最小 X 轴跨度，时间图的单位为秒。默认 3600，设为 0 可关闭这一最小跨度限制。
    public var minimumXRange: CGFloat = 3600
    /// 日期窗口模式。显式切换时设置固定跨度，拖动或缩放后可按实际 X 跨度自动更新。
    public var dateMode:DateMode = .day
    /// 当前可视窗口的左侧 X 值，时间图使用 Unix 秒。中线模式下可含数据边缘留白。
    public var minX:CGFloat = 0
    /// 当前可视窗口的右侧 X 值，时间图使用 Unix 秒。中线模式下可含数据边缘留白。
    public var maxX:CGFloat = 0
    /// 绘图区底部对应的数据 Y 值，按 yRangeType 更新。绘图坐标中它对应较大的屏幕 Y。
    public var minY:CGFloat = 0
    /// 绘图区顶部对应的数据 Y 值，按 yRangeType 更新。绘图坐标中它对应较小的屏幕 Y。
    public var maxY:CGFloat = 0
    /// Y 轴范围策略。默认固定在 19 至 100，也可随全量或当前窗口的数据变化。
    public var yRangeType:YRangeType = .fixed(min: 19, max: 100)
    /// X 轴边界策略。默认根据数据首尾限制窗口，启用中线时允许额外的边界留白。
    public var XRangeType:XRangeType = .limitedByData
    /// 是否让顶部和底部轴线横跨整个图层。开启后，日历刻度计算也可延伸至左右内边距。
    public var horizontalAxisFullFrame = false
    /// 是否让左侧和右侧轴线延伸至图层顶部和底部。曲线绘制范围仍由内边距决定。
    public var verticalAxisFullFrame = false
    /// 是否允许横向拖动松手后按速度继续减速滑行。默认关闭。
    public var enableDeceleration = false

    /// 创建空曲线及默认坐标轴和交互配置的模型。
    public override init() {
        super.init()
    }



}

/// 最大值与最小值格式化代理返回的富文本对，同时兼容 Objective-C 调用。
@objcMembers public class MaxMinAttrModel:NSObject{
    /// 最大值标签的富文本，绘制与避让计算都会使用其实际尺寸。
    public var max:NSAttributedString
    /// 最小值标签的富文本，绘制与避让计算都会使用其实际尺寸。
    public var min:NSAttributedString
    /// 将最大值和最小值的富文本组成一个结果。
    /// - Parameters:
    ///   - max: 最大值标签。
    ///   - min: 最小值标签。
    public init(max: NSAttributedString, min: NSAttributedString) {
        self.max = max
        self.min = min
    }
}

/// 点击详情格式化代理返回的 X、Y 两行富文本。
@objcMembers public class XYAttrModel:NSObject{
    /// 详情框的 X 值文字，时间图通常用来显示时间。
    public var xAttr:NSAttributedString
    /// 详情框的 Y 值文字，通常包含数据值与单位。
    public var yAttr:NSAttributedString
    /// 创建点击详情的两行文字。
    /// - Parameters:
    ///   - xAttr: X 值文字。
    ///   - yAttr: Y 值文字。
    public init(xAttr: NSAttributedString, yAttr: NSAttributedString) {
        self.yAttr = yAttr
        self.xAttr = xAttr
    }
}

/// 日期自适应刻度的时间戳和显示格式。
/// `stamps` 使用 Double 数组；桥接到 Objective-C 后对应 NSNumber 数组。
@objcMembers public class DateAdaptStampsModel: NSObject {
    /// 底部日期刻度的 Unix 秒值。绘制器按数组顺序处理。
    public var stamps: [Double]
    /// 与 DateFormatter.dateFormat 相同格式的日期模板，应用于当前数组中的全部时间戳。
    public var format: String

    /// 创建日期刻度模型，供 Swift 或 Objective-C 的格式化代理返回。
    /// - Parameters:
    ///   - stamps: 刻度点的 Unix 时间戳，单位为秒。
    ///   - format: 该组刻度共同使用的日期格式。
    public init(stamps: [Double], format: String) {
        self.stamps = stamps
        self.format = format
        super.init()
    }
}


public enum YRangeType{
    /// 使用全部原始点的 Y 极值确定显示范围。
    case selfAdaptAll //所有数据最大最小Y值
    /// 使用当前窗口及其曲线边界参考点的 Y 极值确定显示范围。
    case selfAdaptVisible // 当前窗口的数据极值，包含曲线边界参考点。
    /// 在可视数据极值外按跨度添加边距。湿度范围还会限制在 0 至 100。
    case selfAdaptVisibleWithType(type:XSChartType)
    /// 指定必须覆盖的 Y 值区间，在可视点或参考点超出时向外扩展。
    case selfAdaptVisibleWithMinMax(min:Double,max:Double) // 包含指定范围，并按当前窗口的数据极值向外扩展。
    /// 直接使用传入的最小值和最大值作为 Y 轴范围。
    case fixed(min:Double,max:Double)//手动配置最大最小Y值
}

public enum XRangeType{
    /// 不限制窗口的 X 轴边界。
    case unlimited
    /// 使用首尾数据点作为 X 轴边界。启用中线后，两侧各允许超出半个窗口宽度。
    case limitedByData
    /// 使用当前时间向前指定秒数作为 X 轴区间。启用中线后，两侧各允许超出半个窗口宽度。
    case distaceByNow(Double)
}

//图表线模型
public class ChartLineModel{
//    var datalineStyle:DataLineStyle = .straight(width: 2, color: UIColor.blue)
    /// 曲线插值方式及默认线宽和颜色。配置 Y 值色带后，描边颜色由色带决定。
    public var datalineStyle:DataLineStyle = .bezier(width: 2, color: .black)
    /// 曲线阴影配置。为 nil 时不绘制阴影。
    public var dataLineShadow: DataLineShadow?
    /// 原始点数组。视图加载数据时按 X 排序，普通点击的选中样式保存在原始对象上。
    public var points:[ChartPointModel] = [ChartPointModel]()
    /// 供绘制器读取的当前绘制点，含采样点、曲线边界参考点、选中点和 Gap 标记。中线高亮只写入此数组的绘制副本。
    public var pointsShouldDraw:[ChartPointModel] = [ChartPointModel]()
    /// 根据当前窗口附近的相邻原始点计算的空白区间，用于断开曲线和绘制底纹。
    public var emptyAreas = [horizontalEmptyAreaModel]()

    /// 当前窗口内原始普通点的 Y 算术平均值。平均值标签未开启或没有符合条件的点时为 nil。
    var visibleAverageY: CGFloat?
    /// 当前窗口内绘制数据点的最小 Y，跳过屏外参考点和 Gap。最值标签未开启或无数据时为 nil。
    var drawnMinY: Double?
    /// 当前窗口内绘制数据点的最大 Y，跳过屏外参考点和 Gap。最值标签未开启或无数据时为 nil。
    var drawnMaxY: Double?

    /// 创建默认使用黑色贝塞尔曲线的空数据模型。
    public init() {}



}

//数据线阴影配置
public struct DataLineShadow {
    /// 传给 Core Graphics 的阴影颜色，透明度由颜色本身决定。
    public var color: UIColor
    /// 阴影在图形上下文中的偏移，单位为点。默认 .zero。
    public var offset: CGSize
    /// 阴影模糊半径，单位为点。初始化时将负值归零。
    public var blur: CGFloat

    /// 创建数据线阴影。
    /// - Parameters:
    ///   - color: 阴影颜色。
    ///   - offset: 阴影在上下文中的偏移，单位为点。
    ///   - blur: 模糊半径，负值按 0 处理。
    public init(color: UIColor, offset: CGSize = .zero, blur: CGFloat) {
        self.color = color
        self.offset = offset
        self.blur = max(0, blur)
    }
}

//空白区域模型
public class horizontalEmptyAreaModel{
    /// 空白区间起点的数据 X 值。
    public var left:CGFloat = 0
    /// 空白区间终点的数据 X 值。
    public var right:CGFloat = 0
    /// 随空白区间保存的点击状态，默认 false。当前视图的选点和底纹绘制未读取该字段。
    public var tapded = false
    /// 创建 Gap 区间，直接保存两端 X 值及初始点击标记。调用方负责按左、右顺序传入边界。
    public init(left: CGFloat, right: CGFloat, tapded: Bool = false) {
        self.left = left
        self.right = right
        self.tapded = tapded
    }
}

//图表点模型
@objcMembers public class ChartPointModel {
    public enum DataType{
        /// Gap 占位点。用于分隔曲线段，并携带空白区间边界。
        case gap
        /// 普通原始数据点，可参与统计和选点。
        case data
    }
    public enum Style:Equatable {
        /// 以曲线上的普通点处理，不单独绘制高亮。
        case normal
        /// 绘制圆点时使用的半径、边框宽度和样式颜色，尺寸单位为点。
        case circle(radius:CGFloat,width:CGFloat,color:UIColor)

        /// 点击和中线选点共用的圆点样式，半径为 8 点、边框宽为 2 点，默认色为灰色。
        static let selection: Self = .circle(radius: 8, width: 2, color: .gray)
        /// 判断两种绘制样式是否同属普通点或圆点。圆点的半径、线宽和颜色不参与相等性比较。
        public static func == (lhs: Style, rhs: Style) -> Bool {
            switch (lhs, rhs) {
            case (.normal, .normal):
                return true
                
            case  (.circle, .circle):
                return true
            default:
                return false
            }
        }
    }
    /// 数据坐标的 X 值。时间序列使用 Unix 秒，Gap 标记使用区间中点。
    public var x:Double = 0
    /// 数据坐标的 Y 值，单位由数据源决定。Gap 标记的 Y 仅用于定位绘制。
    public var y:Double = 0
    /// 区分普通数据和 Gap 标记，影响曲线分段、统计与选点。
    public var dataType =  DataType.data
    /// 详情框的尺寸，单位为点。普通详情绘制时可按富文本尺寸更新，并用于摆放与点击命中。
    public var detailSize:CGSize = .init(width: 80, height: 40)
    /// 默认详情文字的字体，格式化代理可以返回自带字体的文字。
    public var detailFont:UIFont = .systemFont(ofSize: 12)
    /// 默认详情文字的颜色，也会作为建议颜色传给格式化代理。
    public var detailColor:UIColor = .white
    /// 数据点的可触摸标记，当前选点流程未读取此字段。创建绘制副本时会一并保留。
    public var canTouch:Bool = false
    /// 控制是否绘制高亮圆点及其样式。点击状态保存在原始点，中线状态保存在绘制点。
    public var style:Style = .normal
    /// 是否显示选中详情和辅助虚线。圆点由 style 独立控制，所以中线模式可只显示圆点。
    public var showsSelectionTooltip = true

    /// Gap 左边界的数据 X 值，普通数据点不使用。
    public var gapLeft:Double = 0
    /// Gap 右边界的数据 X 值，普通数据点不使用。
    public var gapRight:Double = 0
    /// 创建指定数据坐标的点，默认类型为普通数据且没有高亮。
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
    /// 创建坐标为零、其余字段为默认值的普通数据点。
    public init() {
    }

    /// 创建同坐标和详情配置的独立绘制副本。
    /// - Parameters:
    ///   - style: 副本的绘制样式。
    ///   - showsSelectionTooltip: 副本是否显示详情及辅助虚线。
    /// - Returns: 新点对象，可用于改变本帧的高亮而保留原始点状态。
    func copyForDrawing(style: Style, showsSelectionTooltip: Bool) -> ChartPointModel {
        let point = ChartPointModel(x: x, y: y)
        point.dataType = dataType
        point.detailSize = detailSize
        point.detailFont = detailFont
        point.detailColor = detailColor
        point.canTouch = canTouch
        point.style = style
        point.showsSelectionTooltip = showsSelectionTooltip
        point.gapLeft = gapLeft
        point.gapRight = gapRight
        return point
    }
}
//横向背景颜色
public class HorizontalColorRange{
    public enum ShowType{
        /// 表示应将颜色用于曲线线条。
        case line
        /// 表示应将颜色用于区间背景。
        case background
    }
    /// X 值区间预期的着色方式。当前曲线绘制流程未读取这一配置模型。
    public var showType:ShowType
    /// 着色区间的左侧 X 值，单位与数据源的 X 值一致。
    public var left:CGFloat
    /// 着色区间的右侧 X 值，单位与数据源的 X 值一致。
    public var right:CGFloat
    /// 区间使用的颜色。
    public var color:UIColor
    /// 创建指定 X 区间和用途的颜色配置，直接保存边界和颜色。
    public init(showType: ShowType, left: CGFloat, right: CGFloat, color: UIColor) {
        self.showType = showType
        self.left = left
        self.right = right
        self.color = color
    }
}
/// Y 值区间及其上下边界颜色，用于曲线描边或曲线下方的填充。
public class VerticalColorRange{
    /// 色带上边界的数据 Y 值，通常大于 bottom。
    public var top:CGFloat
    /// 色带下边界的数据 Y 值，通常小于 top。
    public var bottom:CGFloat
    /// 色带上边界的颜色。上下边界颜色相同可表示整段纯色。
    public var topColor:UIColor
    /// 色带下边界的颜色。颜色不同则在上下边界之间形成渐变。
    public var bottomColor:UIColor

    /// 创建以数据 Y 值定位的色带，分别保存上下边界及其颜色。
    public init(top: CGFloat, bottom: CGFloat, topColor: UIColor,bottomColor: UIColor) {
        self.top = top
        self.bottom = bottom
        self.topColor = topColor
        self.bottomColor = bottomColor
    }

}
//横向指示线模型
public class HorizontalLine{
    /// 参考线所在的数据 Y 值，用于定位线条及生成标签。
    public var y:CGFloat = 0
    /// 水平参考线的线宽、颜色与实虚线类型。.none 时不绘制线条或标签。
    public var lineStyle:LineStyle
    /// 参考线标签的样式。当前绘制支持 .left 和 .right，默认 .none。
    public var lableStyle:AxisLabelStyle
    /// 创建水平参考线并指定 Y 值及线型。省略 lableStyle 时只绘制线条。
    public init(y: CGFloat, lineStyle: LineStyle, lableStyle: AxisLabelStyle = .none) {
        self.y = y
        self.lineStyle = lineStyle
        self.lableStyle = lableStyle
    }
}
//竖向指示线模型
public class VerticalLine{
    /// 参考线所在的数据 X 值，时间图中为 Unix 秒。
    public var x:CGFloat
    /// 垂直参考线的线宽、颜色与实虚线类型。.none 时不绘制。
    public var lineStyle:LineStyle
    /// 创建指定数据 X 值和线型的垂直参考线。
    public init(x: CGFloat, lineStyle: LineStyle) {
        self.x = x
        self.lineStyle = lineStyle
    }
}

//日期显示模型
@objc public enum DateMode:Int{
    /// 保留现有窗口跨度。显式切换到此模式时不按日期单位重设左边界。
    case none = 0
    /// 小时窗口，显式切换时覆盖 3600 秒。
    case hour = 1
    /// 日窗口，显式切换时覆盖 24 小时。
    case day = 2
    /// 周窗口，显式切换时覆盖 7 天。
    case week = 3
    /// 月窗口，显式切换时使用固定 30 天。
    case month = 4
    /// 年窗口，显式切换时使用固定 360 天。
    case year = 5
}

//数据线类型
public enum DataLineStyle {
    /// 用直线连接相邻数据点，width 的单位为点，color 为默认描边色。
    case straight(width:CGFloat,color:UIColor)//直线
    /// 用水平控制点生成三次贝塞尔曲线，width 和 color 分别为线宽和默认描边色。
    case bezier(width:CGFloat,color:UIColor)//传统贝塞尔
    /// 使用单调三次插值，减少相邻数据点之间的越界，width 和 color 用于描边。
    case monotoneCubic(width:CGFloat,color:UIColor)//单调三次插值
    /// 使用 centripetal Catmull–Rom 插值，width 和 color 用于描边。
    case catmullRom(width:CGFloat,color:UIColor)//Catmull-Rom 平滑曲线
}

//数据空白区域配置
public enum GapStyle {
    /// 关闭 Gap 绘制和中线选点的距离阈值。
    case none
    /// 相邻点分隔和中线选点共用的最大 X 距离，时间图中以秒为单位。
    case distance(CGFloat)
}

//线段类型
public enum LineStyle {
    /// 指定实线的线宽与颜色，线宽的单位为点。
    case line(width:CGFloat,color:UIColor)//实线
    /// 指定虚线的线宽、颜色以及实段和空段交替的长度，长度单位为点。
    case dashLine(width:CGFloat,color:UIColor,lengths:[CGFloat])//虚线
    /// 不绘制当前线条。
    case none //不绘制
}
//轴线文本配置
public enum AxisLabelStyle{
    /// 保存顶部方向的颜色、字体和偏移。具体绘制位置由调用方决定。
    case top(color:UIColor,font:UIFont,offset:CGFloat?)
    /// 保存底部方向的颜色、字体和偏移。用于底部轴标签时，偏移单位为点。
    case bottom(color:UIColor,font:UIFont,offset:CGFloat?)
    /// 保存左侧方向的颜色、字体和偏移。用于右轴时，标签从轴线向左展开。
    case left(color:UIColor,font:UIFont,offset:CGFloat?)
    /// 保存右侧方向的颜色、字体和偏移。用于右轴时，标签从轴线向右展开。
    case right(color:UIColor,font:UIFont,offset:CGFloat?)
    /// 不绘制标签。
    case none
}

public enum AxisStepType{
    /// 底部 X 轴按可视时间跨度选用日历步长和日期格式。
    case dateAdapt
    /// 指定相邻刻度的数值距离及可选对齐单位。distance 和 align 采用对应轴的数据单位。
    case distance(distace:CGFloat,align:CGFloat?)
    /// 在当前轴范围内等距放置指定数量的刻度，包含两端。
    case seprateCount(count:UInt8)
    /// 先按原始数据的完整 X 范围等分，再只保留当前窗口能显示的刻度。
    case seprateCountWithAllData(count:UInt8)
    /// 不生成刻度。
    case none
}

@objc public enum AxisDirection:Int{
    case top = 0
    case bottom
    case left
    case right
}

public enum GraduationType{
    /// 实线刻度样式，刻度长度、线宽均以点为单位。长度为 nil 时使用绘制端的默认值。
    case line(lenght:CGFloat? = nil,width:CGFloat,color:UIColor)
    /// 虚线刻度样式，可选长度和线宽以点为单位，lengths 依次指定实段与空段的长度。
    case dashLine(lenght:CGFloat? = nil,width:CGFloat,color:UIColor,lengths:[CGFloat])
    /// 不绘制刻度线。
    case none
}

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
    /// 利用传入的原始点与图表类型创建预设模型。氡浓度预设的默认阈值为 75 和 150。
    @objc convenience init(points:[ChartPoint],type:XSChartType) {
        self.init(points: points, type: type, minThreshold: 75, maxThreshold: 150)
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
    private func setupRadonStyle(minThreshold: Double, maxThreshold: Double) {

        chartContentInsert = .init(top: 8, left: 40, bottom: 40, right: 40)
        yRangeType = .selfAdaptVisibleWithMinMax(min: minThreshold, max: maxThreshold)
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
        rightAxisDataAvarageStyle  = .right(color: .rightLabelColor,  font: .systemFont(ofSize: 11), offset: 0)

        bottomAxisMaxMinStyel     = .bottom(color: .rightLabelColor, font: .systemFont(ofSize: 11), offset: 0)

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

        horizontalAxisFullFrame = true
        verticalAxisFullFrame   = false
        bottomGraduationStepType = .dateAdapt
        gapStyle = .distance(7200)
        XRangeType              = .limitedByData
        xAxisCenterCrossLineStyle = .line(width: 1, color: .red)
        xAxisCenterCrossLineStyle = .none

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

public extension UIColor {
    /// 将低 24 位的 0xRRGGBB 转为 UIColor。alpha 单独传入，默认完全不透明。
    static func hex(_ hexValue: Int , alpha: CGFloat = 1.0) -> UIColor {
        return UIColor(red: (CGFloat)((hexValue & 0xFF0000) >> 16) / 255.0, green: (CGFloat)((hexValue & 0xFF00) >> 8) / 255.0, blue: (CGFloat)(hexValue & 0xFF) / 255.0, alpha: alpha)
    }
    
    /// 使用 0xRRGGBB 与独立的 alpha 初始化 UIColor。RGB 各通道从整数拆出并归一化到 0 至 1。
    convenience init(hex: Int, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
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
