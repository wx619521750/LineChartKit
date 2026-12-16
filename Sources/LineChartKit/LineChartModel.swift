//
//  LineChartModel.swift
//  ChartTest
//
//  Created by Carlo on 8/27/26.
//
import UIKit
/// 图表的样式、坐标轴范围和曲线数据。
@objcMembers public class ChartModel: NSObject{
    // MARK: - Public Configuration

    /// 曲线及其原始点、当前绘制点和统计结果。视图在处理数据后更新派生字段。
    public var lineModel:ChartLineModel = ChartLineModel()
    /// 从图层四边到绘图区的内边距，单位为点。参与数据坐标换算、曲线裁剪和标签定位。
    public var chartContentInsert:UIEdgeInsets = .init(top: 0, left: 0, bottom: 0, right: 0)

    
    /// 顶部水平轴线的线型、颜色与线宽。默认 .none，不绘制。
    public var topAxisLineStyle:LineStyle = .none
    /// 底部水平轴线的线型、颜色与线宽。默认 .none，不绘制。
    public var bottomAxisLineStyle:LineStyle = .none
    /// 绘图区中央的垂直参考线，默认不绘制。
    /// 设为实线或虚线后，在中线与曲线的交点画圆点，交互结束后尝试对齐最近的真实点。
    /// Gap 内不画圆点或气泡。底部三角形与中线同色。
    public var xAxisCenterCrossLineStyle: LineStyle = .none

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
    /// 日期刻度下方的浮动标签。使用 .bottom 启用，offset 为与主刻度文字之间的间距。
    /// 小时和日视图显示日期，周、月和年视图显示年份。
    public var bottomAxisFlowDateStyel:AxisLabelStyle = .none
    /// 浮动日期或年份的避让规则，默认贴横轴左边界并由后一个标签推开。
    public var bottomAxisFlowDateAvoidance: BottomAxisFlowDateAvoidance = .boundarAndData(.fromLeft)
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
    /// 可视窗口的最小 X 轴跨度，时间图的单位为秒。默认 3600，设为 0 可关闭这一最小跨度限制。
    public var minimumXRange: CGFloat = 3600
    /// 可视窗口的最大 X 轴跨度，时间图的单位为秒。默认 CGFloat.greatestFiniteMagnitude，设为 0 可关闭限制。
    /// 最大跨度小于最小跨度时，以最大跨度为准。跨度限制优先于日期档位和 X 轴边界。
    public var maximumXRange: CGFloat = CGFloat.greatestFiniteMagnitude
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
    /// 中线经过绘制点和数据端点时的反馈选项，默认关闭。
    public var vibrationType: VibrationType = .none
    /// Objective-C 使用的反馈位掩码。0 为关闭，1 为数据点反馈，2 为数据端点额外反馈。
    public var vibrationTypeRawValue: Int {
        get { vibrationType.rawValue }
        set { vibrationType = VibrationType(rawValue: newValue) }
    }
    /// 双击对 X 轴窗口的操作。默认保留单击行为，关闭双击操作。
    public var doubleTapBehavior:DoubleTapBehavior = .none
    /// 中线吸附、双击缩放和日期模式切换共用的动画时长，单位为秒。设为 0 时立即更新。
    public var xRangeAnimationDuration: TimeInterval = 0.3

    /// 日期档位的左闭右开跨度区间（秒），用于切换目标和缩放判档。
    /// 默认以 1 小时、1 天、7 天和 30 天作为档位分界。达到年档上界时仍归为年档。
    /// 其余区间重叠时按数组顺序取第一个有效匹配。
    public var dateModeWidthRanges: [(mode: DateMode, range: Range<TimeInterval>)] = [
        (.hour, 0..<3_600),
        (.day, 3_600..<86_400),
        (.week, 86_400..<604_800),
        (.month, 604_800..<2_592_000),
        (.year, 2_592_000..<31_104_000)
    ]

    // MARK: - Visible Range State

    /// 日期窗口模式。显式切换时按配置计算目标跨度，拖动或缩放后可按实际 X 跨度自动更新。
    public var dateMode:DateMode = .day
    /// 当前可视窗口的左侧 X 值，时间图使用 Unix 秒。中线模式下可含数据边缘留白。
    public var minX:CGFloat = 0
    /// 当前可视窗口的右侧 X 值，时间图使用 Unix 秒。中线模式下可含数据边缘留白。
    public var maxX:CGFloat = 0
    /// 绘图区底部对应的数据 Y 值，按 yRangeType 更新。绘图坐标中它对应较大的屏幕 Y。
    public var minY:CGFloat = 0
    /// 绘图区顶部对应的数据 Y 值，按 yRangeType 更新。绘图坐标中它对应较小的屏幕 Y。
    public var maxY:CGFloat = 0

    // MARK: - Internal State

    /// 当前模型窗口的采样缓存，供绘制数据准备使用。
    private let samplingCache = LineChartSamplingCache()
    /// 用户是否打开中线气泡。缩放、平移以及临时进入 Gap 时保留该状态。
    private(set) var showsCenterTooltip = false

    // MARK: - Initialization

    /// 创建空曲线及默认坐标轴和交互配置的模型。
    public override init() {
        super.init()
    }



}

// MARK: - Visible Data and Drawing Points

extension ChartModel {

    /// 重新排序原始点，并清除与旧数据关联的采样缓存。
    func prepareLoadedData() {
        lineModel.points.sort { $0.x < $1.x }
        invalidateSamplingCache()
    }

    /// 窗口两端都为 0 时，按日期模式和已排序的数据计算初始窗口。
    private func initializeXRangeIfNeeded() {
        guard minX == 0, maxX == 0 else { return }

        let now = Date().timeIntervalSince1970
        let firstX = CGFloat(lineModel.points.first?.x ?? now)
        let lastX = CGFloat(lineModel.points.last?.x ?? now)
        let width = limitedXWidth(dateModeWidth(dateMode) ?? (lastX - firstX))
        let range: (min: CGFloat, max: CGFloat)
        if hasCenterCrossLine, let latest = lineModel.points.last(where: { $0.dataType == .data }) {
            range = centeredXRange(at: CGFloat(latest.x), width: width)
        } else {
            range = (min: lastX - width, max: lastX)
        }
        _ = applyVisibleXRange(range)
    }

    /// 清除已缓存的采样点。下次准备绘制数据时按当前窗口重新采样。
    func invalidateSamplingCache() {
        samplingCache.invalidate()
    }

    /// 依据同一份可视区索引依次准备轴范围、统计结果和绘制点。
    /// - Parameters:
    ///   - isPinching: 当前是否正在捏合，用于选择采样缓存的复用规则。
    ///   - allowsCenterSelection: 绘图区尺寸有效时为 true，允许更新中线选点。
    func prepareDrawingData(
        isPinching: Bool,
        allowsCenterSelection: Bool
    ) {
        initializeXRangeIfNeeded()
        let lineModel = self.lineModel
        let source = lineModel.points
        let ranges = visiblePointRanges(in: source)
        let visibleData = source[ranges.includingReferences]
        let statistics = visibleYStatistics(in: visibleData)
        let range = yRange(using: statistics.extrema)
        minY = range.min
        maxY = range.max
        lineModel.visibleAverageY = statistics.average
        updateGapAreas(using: visibleData)

        lineModel.pointsShouldDraw = sampledVisibleData(
            visibleIndices: ranges.visible,
            indicesIncludingReferences: ranges.includingReferences,
            isPinching: isPinching
        )
        if case .distance = gapStyle, !lineModel.emptyAreas.isEmpty {
            addGapModel()
        }
        markCenterSelectionForDrawing(
            in: source,
            within: ranges.visible,
            allowsCenterSelection: allowsCenterSelection
        )
        let drawnExtrema = drawnYExtrema()
        lineModel.drawnMinY = drawnExtrema?.min
        lineModel.drawnMaxY = drawnExtrema?.max
    }

    /// 从窗口内原始点中找出距中线最近的点，补回可能被采样省略的对象。
    /// 在绘制副本上保留中线候选点的标记，原始点上的点击状态继续保留。
    /// - Parameters:
    ///   - source: 按 X 升序排列的原始数据源。
    ///   - indices: 要检查的源数组索引范围，不含上界。
    ///   - allowsCenterSelection: 绘图区尺寸有效时为 true，允许更新中线选点。
    private func markCenterSelectionForDrawing(
        in source: [ChartPointModel],
        within indices: Range<Int>,
        allowsCenterSelection: Bool
    ) {
        guard hasCenterCrossLine else { return }
        let selectedPoint = allowsCenterSelection
            ? nearestCenterPointIndex(in: source, within: indices).map { source[$0] }
            : nil
        let style: ChartPointModel.Style = showsCenterTooltip ? .selectionPop : .selectionLittleCircle
        let selection = selectedPoint?.copyForDrawing(style: style)
        insertIfMissing(selectedPoint, into: &lineModel.pointsShouldDraw)

        // 中线模式下，绘制列表只保留当前候选点的标记。
        for index in lineModel.pointsShouldDraw.indices {
            let point = lineModel.pointsShouldDraw[index]
            if let selection, point === selectedPoint {
                lineModel.pointsShouldDraw[index] = selection
            } else if point.style != .normal {
                lineModel.pointsShouldDraw[index] = point.copyForDrawing(style: .normal)
            }
        }
    }

    /// 从按 X 排序的原始数组计算两段半开索引。visible 包含两端 X 边界，includingReferences 则保留用于曲线、Y 轴范围和 Gap 的邻点。
    /// - Parameters:
    ///   - source: 按 X 升序排列的原始数据源。
    /// - Returns: 仅包含窗口内点的索引，以及额外包含曲线参考点的索引。
    private func visiblePointRanges(
        in source: [ChartPointModel]
    ) -> (visible: Range<Int>, includingReferences: Range<Int>) {
        let minX = self.minX
        let maxX = self.maxX
        let first = lowerBoundIndex(for: minX, in: source)
        let end = upperBoundIndex(for: maxX, in: source)
        guard first <= end, !source.isEmpty else { return (0..<0, 0..<0) }
        let visibleIndices = first..<end

        // 有点正好落在窗口边界时，该点也可充当参考点。
        let afterMin = first < source.count && source[first].x == minX
            ? upperBoundIndex(for: minX, in: source) : first
        let atMax = end > 0 && source[end - 1].x == maxX
            ? lowerBoundIndex(for: maxX, in: source) : end
        let extra = curveReferencePointCount() - 1
        let start = max(0, afterMin - 1 - extra)
        let last = min(source.count - 1, atMax + extra)
        let indicesWithReferences = start <= last ? start..<(last + 1) : visibleIndices
        return (visibleIndices, indicesWithReferences)
    }

    /// 单侧曲线参考点数量。直线和普通贝塞尔各需一个，单调三次和 Catmull–Rom 各需两个。
    private func curveReferencePointCount() -> Int {
        switch lineModel.datalineStyle {
        case .monotoneCubic, .catmullRom:
            return 2
        case .straight, .bezier:
            return 1
        }
    }

    /// 按配置单次扫描原始点切片。Y 轴自适应极值计入参考点，平均值只计入窗口内的普通数据点。
    /// - Parameters:
    ///   - points: 按 X 升序排列、用于本次计算的点集。
    /// - Returns: 用于计算 Y 轴的极值，以及启用平均线时的窗口内平均值。
    private func visibleYStatistics(
        in points: ArraySlice<ChartPointModel>
    ) -> (extrema: (min: Double, max: Double), average: CGFloat?) {
        let needsAverage: Bool
        switch rightAxisDataAvarageStyle {
        case .left, .right: needsAverage = true
        default: needsAverage = false
        }
        let needsExtrema: Bool
        switch yRangeType {
        case .fixed, .selfAdaptAll: needsExtrema = false
        default: needsExtrema = true
        }
        guard needsExtrema || needsAverage else { return ((0, 0), nil) }

        let minX = self.minX
        let maxX = self.maxX
        var minY = points.first?.y ?? 0
        var maxY = minY
        var sum: CGFloat = 0
        var count = 0
        for point in points {
            let y = point.y
            if needsExtrema {
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
            if needsAverage, point.x >= minX, point.x <= maxX, point.dataType == .data {
                sum += y
                count += 1
            }
        }
        return ((minY, maxY), count > 0 ? sum / CGFloat(count) : nil)
    }

    /// 应用 Y 轴范围策略。全量模式扫描原始数组，可视模式使用传入的极值，固定模式使用配置边界。
    /// - Parameters:
    ///   - visibleExtrema: 窗口内普通数据点的最小和最大 Y 值。
    /// - Returns: 应用模型 Y 轴策略后的最小和最大值。
    private func yRange(using visibleExtrema: (min: Double, max: Double)) -> (min: CGFloat, max: CGFloat) {
        let (minY, maxY) = visibleExtrema
        switch yRangeType {
        case .selfAdaptAll:
            let extrema = yExtrema(in: lineModel.points)
            return (extrema?.min ?? 0, extrema?.max ?? 0)
        case .selfAdaptVisible:
            return (minY, maxY)
        case .selfAdaptVisibleWithType(let type):
            let padding = min(max((maxY - minY) * 0.3, 0.2), 2)
            let range = (min: CGFloat(minY - padding), max: CGFloat(maxY + padding))
            guard type == .humidity else { return range }
            return (max(0, range.min), min(100, range.max))
        case .fixed(let min, let max):
            return (min, max)
        case .selfAdaptVisibleWithMinMax(let min, let max):
            return (Swift.min(min, minY), Swift.max(max, maxY))
        }
    }

    /// 一次遍历求出序列的 Y 最小值和最大值，支持数组切片或惰性序列，空序列返回 nil。
    /// - Parameters:
    ///   - points: 按 X 升序排列、用于本次计算的点集。
    /// - Returns: 普通数据点的 Y 极值，没有可用点时为 nil。
    private func yExtrema<S: Sequence>(in points: S) -> (min: Double, max: Double)?
    where S.Element == ChartPointModel {
        var iterator = points.makeIterator()
        guard let first = iterator.next() else { return nil }
        var minimum = first.y
        var maximum = first.y
        while let point = iterator.next() {
            let y = point.y
            if y < minimum { minimum = y }
            if y > maximum { maximum = y }
        }
        return (minimum, maximum)
    }

    /// 为最值标签计算窗口内普通绘制点的极值。标签关闭或无普通点时返回 nil。
    private func drawnYExtrema() -> (min: Double, max: Double)? {
        switch rightAxisDataMaxMinStyel {
        case .left, .right:
            let minX = self.minX
            let maxX = self.maxX
            let data = lineModel.pointsShouldDraw.lazy.filter {
                $0.x >= minX && $0.x <= maxX && $0.dataType == .data
            }
            return yExtrema(in: data)
        default:
            return nil
        }
    }

    /// 用可视区及其参考点更新空白区间，便于保留横跨边界的 Gap。关闭 Gap 时清空旧结果。
    /// - Parameters:
    ///   - visibleData: 位于窗口内的原始点切片。
    private func updateGapAreas(using visibleData: ArraySlice<ChartPointModel>) {
        switch gapStyle {
        case .none:
            lineModel.emptyAreas.removeAll()
        case .distance(let distance):
            lineModel.emptyAreas = filterPointsByXDistance(visibleData, threshold: distance)
        }
    }

    /// 比较有序切片中每对相邻点。X 差值大于 threshold 时返回对应空白区间，结果按原扫描顺序排列。
    /// 阈值不大于零或不足两个点时返回空数组。
    /// - Parameters:
    ///   - points: 按 X 升序排列、用于本次计算的点集。
    ///   - threshold: 相邻数据点之间允许的最大 X 距离，超过即记为 Gap。
    private func filterPointsByXDistance(_ points: ArraySlice<ChartPointModel>, threshold: CGFloat) -> [horizontalEmptyAreaModel] {
        guard threshold > 0, points.count > 1 else { return [] }

        var result: [horizontalEmptyAreaModel] = []
        var previousX = points[points.startIndex].x
        for point in points.dropFirst() {
            let x = point.x
            if x - previousX > threshold, point.dataType == .data {
                result.append(horizontalEmptyAreaModel(left: previousX, right: x))
            }
            previousX = x
        }
        return result
    }

    /// 将 Gap 变成位于区间中点的占位模型，加入绘制点并按 X 排序，以便在空白处断开曲线。
    private func addGapModel() {
        for area in lineModel.emptyAreas {
            let model = ChartPointModel()
            model.dataType = .gap
            model.x = (area.left + area.right) * 0.5
            model.y = maxY
            model.gapLeft = area.left
            model.gapRight = area.right
            lineModel.pointsShouldDraw.append(model)
        }
        lineModel.pointsShouldDraw.sort { $0.x < $1.x }
    }

    /// 从采样缓存取窗口内的点及参考点。visibleIndices 用来补回普通点击选中点；缓存为空时按 indicesIncludingReferences 直接取原始点。
    /// - Parameters:
    ///   - visibleIndices: 当前可视区原始点的索引范围，用于在采样后补回被选中的点。
    ///   - indicesIncludingReferences: 可视点和屏外边界参考点在原始数组中的索引范围。
    ///   - isPinching: 当前是否正在捏合，用于选择采样缓存的复用规则。
    /// - Returns: 供绘制的有序点，包含必要参考点和需要保留的选中点。
    private func sampledVisibleData(
        visibleIndices: Range<Int>,
        indicesIncludingReferences: Range<Int>,
        isPinching: Bool
    ) -> [ChartPointModel] {
        let source = lineModel.points
        guard var result = samplingCache.sampledPoints(
            from: source,
            in: (minX, maxX),
            isPinching: isPinching,
            referencePointCount: curveReferencePointCount()
        ) else {
            return Array(source[indicesIncludingReferences.clamped(to: source.indices)])
        }

        if !hasCenterCrossLine {
            // 选中状态保留在原始数据中，可视区的选中点需要补回采样结果。
            let indices = visibleIndices.clamped(to: source.indices)
            let markedPoint = source[indices].first { $0.style != .normal }
            insertIfMissing(markedPoint, into: &result)
        }
        return result
    }
}

// MARK: - X Axis Bounds and Center Selection

extension ChartModel {

    /// 中线是否开启，由线型配置推导，供选点、吸附和 X 轴边界逻辑共用。
    var hasCenterCrossLine: Bool {
        if case .none = xAxisCenterCrossLineStyle { return false }
        return true
    }

    /// 将水平方向的相对位置换算为数据 X。未指定范围时使用当前窗口。
    /// fraction 为 0 或 1 时分别对应左右端点，可传入区间外的值来外推。
    /// - Parameters:
    ///   - fraction: 相对于绘图区宽度的水平比例，0 为左端，1 为右端。
    ///   - range: 进行比例换算时使用的自定义 X 窗口，nil 时使用当前可视窗口。
    /// - Returns: 水平位置对应的数据 X 值。
    func dataX(
        atHorizontalFraction fraction: CGFloat,
        in range: (min: CGFloat, max: CGFloat)? = nil
    ) -> CGFloat {
        let (lower, upper) = range ?? (minX, maxX)
        return lower + fraction * (upper - lower)
    }

    /// 将相对水平位移换算为数据 X 偏移。fraction 为 1 时代表当前窗口的完整跨度。
    /// - Parameters:
    ///   - fraction: 相对于图层全宽的水平位移比例，1 表示移动一个完整窗口。
    /// - Returns: 水平比例对应的数据 X 位移。
    func dataXOffset(forHorizontalFraction fraction: CGFloat) -> Double {
        Double(fraction * (maxX - minX))
    }

    /// 应用 X 轴边界策略后更新窗口。返回值表示模型中的范围是否实际变化。
    /// - Parameters:
    ///   - min: 窗口左端的数据 X 值，时间图使用 Unix 秒。
    ///   - max: 窗口右端的数据 X 值，时间图使用 Unix 秒。
    /// - Returns: 受边界和跨度约束后的窗口与旧值不同时为 true。
    func updateVisibleXRange(min: Double, max: Double) -> Bool {
        applyVisibleXRange(boundedXRange((min: CGFloat(min), max: CGFloat(max))))
    }

    /// 计算应用边界后的窗口，供直接设定范围和双击缩放共用。
    /// - Parameters:
    ///   - range: 待处理的窗口两端数据 X 值。
    private func boundedXRange(_ range: (min: CGFloat, max: CGFloat)) -> (min: CGFloat, max: CGFloat) {
        guard let bounds = xRangeBounds() else { return xRangeWithLimitedWidth(range) }
        return constrainedXRange(range, within: bounds)
    }

    /// 写入窗口前统一检查跨度，覆盖平移、直接设置以及动画中的每一帧。
    /// - Parameters:
    ///   - proposed: 待限制并写入的窗口两端数据 X 值。
    /// - Returns: 实际写入了不同的窗口时为 true。
    func applyVisibleXRange(_ proposed: (min: CGFloat, max: CGFloat)) -> Bool {
        let range = xRangeWithLimitedWidth(proposed)
        guard range.min != minX || range.max != maxX else { return false }
        minX = range.min
        maxX = range.max
        return true
    }

    /// 从窗口两端减去数据位移并直接写回。触边时优先平移整个窗口。
    /// 若窗口已贴在这侧边界上，则返回 nil，调用方可直接结束惯性。
    /// - Parameters:
    ///   - offset: 从窗口两端减去的数据 X 位移，正值使窗口向较小的 X 移动。
    /// - Returns: 窗口是否变化以及是否触边。已贴边且无法继续移动时为 nil。
    func translateVisibleXRange(by offset: Double) -> (changed: Bool, hitBoundary: Bool)? {
        let proposed = (min: minX - CGFloat(offset), max: maxX - CGFloat(offset))
        guard let bounds = xRangeBounds() else {
            return (applyVisibleXRange(proposed), false)
        }

        let padding = centerRangePadding(forWidth: maxX - minX)
        let lowerBound = bounds.min - padding
        let upperBound = bounds.max + padding
        let distance: CGFloat
        if proposed.min < lowerBound {
            distance = lowerBound - minX
        } else if proposed.max > upperBound {
            distance = upperBound - maxX
        } else {
            return (applyVisibleXRange(proposed), false)
        }

        guard distance != 0 else { return nil }
        let translated = (min: minX + distance, max: maxX + distance)
        // 窗口比允许范围宽时，贴到一侧后仍需裁剪另一侧。
        let range = constrainedXRange(translated, within: bounds)
        return (applyVisibleXRange(range), true)
    }

    /// 以数据坐标 anchorX 为锚缩放初始窗口。达到跨度限制时保持锚点在原窗口中的相对位置。
    /// - Parameters:
    ///   - initial: 缩放开始时的窗口左、右数据 X 值。
    ///   - anchorX: 普通模式的锚点数据 X 值。中线模式使用起始窗口中心，时间图使用 Unix 秒。
    ///   - scale: 作用于锚点到两端距离的倍率，大于 1 时扩大数据窗口。
    /// - Returns: 围绕锚点缩放并应用跨度约束后的窗口两端。
    func zoomedXRange(
        from initial: (min: CGFloat, max: CGFloat),
        anchorX requestedAnchorX: CGFloat,
        scale: CGFloat
    ) -> (min: CGFloat, max: CGFloat) {
        let anchorX = hasCenterCrossLine
            ? dataX(atHorizontalFraction: 0.5, in: initial)
            : requestedAnchorX
        let proposed = (
            min: anchorX - (anchorX - initial.min) * scale,
            max: anchorX + (initial.max - anchorX) * scale
        )
        let proposedWidth = proposed.max - proposed.min
        let width = limitedXWidth(proposedWidth)
        guard width != proposedWidth else { return proposed }

        let originalWidth = initial.max - initial.min
        let anchorRatio = originalWidth > 0
            ? min(max((anchorX - initial.min) / originalWidth, 0), 1)
            : 0.5
        let lower = anchorX - width * anchorRatio
        return (lower, lower + width)
    }

    /// 统一应用跨度配置。上下限冲突时上限优先。
    /// - Parameters:
    ///   - width: X 轴窗口跨度，时间图使用秒。
    private func limitedXWidth(_ width: CGFloat) -> CGFloat {
        let minimumWidth = max(minimumXRange, 0)
        let width = max(width, minimumWidth)
        return maximumXRange > 0 ? min(width, maximumXRange) : width
    }

    /// 判断实际窗口本次是否新到达跨度上限或下限。上下限重合时优先报告上限。
    /// - Parameter previousWidth: 本次范围更新前的跨度，时间图使用秒。
    /// - Returns: 新到达的跨度限制，未触达或一直停在同一限制上时为 nil。
    func reachedXRangeLimit(from previousWidth: CGFloat) -> XRangeLimit? {
        let width = maxX - minX
        guard previousWidth.isFinite, width.isFinite else { return nil }
        // 窗口端点通常是 Unix 时间戳，相减后可能产生一个端点精度以内的误差。
        let tolerance = max(minX.ulp, maxX.ulp, width.ulp) * 2
        let maximum = maximumXRange
        if maximum > 0, maximum.isFinite, abs(width - maximum) <= tolerance {
            return abs(previousWidth - maximum) > tolerance ? .maximum : nil
        }
        let minimum = limitedXWidth(0)
        if minimum > 0, minimum.isFinite, abs(width - minimum) <= tolerance {
            return abs(previousWidth - minimum) > tolerance ? .minimum : nil
        }
        return nil
    }

    /// 调整跨度时，中线模式固定窗口中心，普通模式固定右端。
    /// - Parameters:
    ///   - range: 待处理的窗口两端数据 X 值。
    private func xRangeWithLimitedWidth(_ range: (min: CGFloat, max: CGFloat)) -> (min: CGFloat, max: CGFloat) {
        let currentWidth = range.max - range.min
        let width = limitedXWidth(currentWidth)
        guard width != currentWidth else { return range }
        if hasCenterCrossLine {
            return centeredXRange(at: range.min + currentWidth * 0.5, width: width)
        }
        return (range.max - width, range.max)
    }

    /// 计算双击后的 X 窗口和日期模式，供视图插值。
    /// - Parameters:
    ///   - fraction: 相对于绘图区宽度的水平比例，0 为左端，1 为右端。
    /// - Returns: 目标窗口和日期档位。当前操作无法继续改变窗口或切换档位时返回 nil。
    func doubleTapTarget(atHorizontalFraction fraction: CGFloat) -> (range: (min: CGFloat, max: CGFloat), mode: DateMode)? {
        switch doubleTapBehavior {
        case .none:
            return nil
        case .dateMode:
            guard let nextMode = nextDoubleTapDateMode else { return nil }
            let range = dateModeXRange(nextMode)
            return (hasCenterCrossLine ? boundedXRange(range) : range, nextMode)
        case .zoomIn, .zoomOut:
            let zoomingIn = doubleTapBehavior == .zoomIn
            let width = maxX - minX
            guard width.isFinite, width > 0, fraction.isFinite else { return nil }
            let anchor = dataX(atHorizontalFraction: min(max(fraction, 0), 1))
            let proposed = zoomedXRange(
                from: (min: minX, max: maxX),
                anchorX: anchor,
                scale: zoomingIn ? 0.5 : 2
            )
            let range = boundedXRange(proposed)
            let newWidth = range.max - range.min
            guard newWidth.isFinite, newWidth > 0,
                  zoomingIn ? newWidth < width : newWidth > width else { return nil }
            return (range, dateMode(forWidth: newWidth))
        }
    }

    /// 双击依次进入更小的日期档位，到达小时后停止。
    private var nextDoubleTapDateMode: DateMode? {
        switch dateMode {
        case .none: return .year
        case .year: return .month
        case .month: return .week
        case .week: return .day
        case .day: return .hour
        case .hour: return nil
        }
    }

    /// 中线模式限制窗口中心并保留请求跨度，普通模式分别限制左右端点。
    /// - Parameters:
    ///   - range: 待处理的窗口两端数据 X 值。
    ///   - bounds: 边界策略允许的最小和最大 X 值。
    private func constrainedXRange(
        _ range: (min: CGFloat, max: CGFloat),
        within bounds: (min: CGFloat, max: CGFloat)
    ) -> (min: CGFloat, max: CGFloat) {
        let (min, max) = range
        let width = max - min
        let padding = centerRangePadding(forWidth: width)
        guard hasCenterCrossLine, width.isFinite, width >= 0, bounds.min <= bounds.max else {
            let lowerBound = bounds.min - padding
            let upperBound = bounds.max + padding
            let clippedMin = Swift.max(min, lowerBound)
            let clippedMax = Swift.min(max, upperBound)
            let clippedWidth = clippedMax - clippedMin
            let allowedWidth = limitedXWidth(clippedWidth)
            guard allowedWidth > clippedWidth else {
                return xRangeWithLimitedWidth((clippedMin, clippedMax))
            }

            // 能容纳最小跨度时将窗口移回边界内，否则保留最小跨度并贴住右边界。
            let right = Swift.min(Swift.max(clippedMax, lowerBound + allowedWidth), upperBound)
            return (right - allowedWidth, right)
        }

        let center: CGFloat = min + padding
        let clampedCenter = Swift.min(Swift.max(center, bounds.min), bounds.max)
        guard clampedCenter != center else { return xRangeWithLimitedWidth(range) }
        return centeredXRange(at: clampedCenter, width: limitedXWidth(width))
    }

    /// 中线开启时返回半个窗口的留白宽度，使边缘点也可居中。参数和返回值均使用 X 轴单位。
    /// - Parameters:
    ///   - width: X 轴窗口跨度，时间图使用秒。
    private func centerRangePadding(forWidth width: CGFloat) -> CGFloat {
        hasCenterCrossLine ? max(0, width * 0.5) : 0
    }

    /// 切换日期模式时，中线模式保持当前中心，普通模式固定右端。
    /// - Parameters:
    ///   - mode: 要处理的日期档位。
    func dateModeXRange(_ mode: DateMode) -> (min: CGFloat, max: CGFloat) {
        // 首帧前只保留请求的日期模式，初始窗口仍由可视区准备流程计算。
        guard minX != 0 || maxX != 0 else { return (minX, maxX) }
        let width = limitedXWidth(dateModeWidth(mode) ?? (maxX - minX))
        guard hasCenterCrossLine else { return (maxX - width, maxX) }
        let centerX = minX + (maxX - minX) * 0.5
        return centeredXRange(at: centerX, width: width)
    }

    /// 用判档区间计算切换目标，.none 沿用已有跨度。
    /// - Parameters:
    ///   - mode: 要处理的日期档位。
    /// - Returns: 区间内最大的正整秒，缺少有效配置时为 nil。
    private func dateModeWidth(_ mode: DateMode) -> CGFloat? {
        dateModeWidthRange(for: mode).flatMap { targetWidth(in: $0) }
    }

    /// 取指定档位的第一个有效配置区间。缺少有效配置或档位为 .none 时返回 nil。
    /// - Parameters:
    ///   - mode: 要处理的日期档位。
    /// - Returns: 匹配档位的有效跨度区间，未配置时为 nil。
    private func dateModeWidthRange(for mode: DateMode) -> Range<TimeInterval>? {
        guard mode != .none else { return nil }
        return dateModeWidthRanges.first { $0.mode == mode && targetWidth(in: $0.range) != nil }?.range
    }

    /// 取区间内最大的正整秒，确保切换目标仍落在对应档位。
    /// - Parameters:
    ///   - range: 日期档位的左闭右开跨度范围，单位为秒。
    /// - Returns: 落在区间内的最大正整秒，没有有效整秒时为 nil。
    private func targetWidth(in range: Range<TimeInterval>) -> CGFloat? {
        guard range.lowerBound.isFinite, range.lowerBound >= 0, range.upperBound.isFinite else { return nil }
        let width = range.upperBound.nextDown.rounded(.down)
        guard width > 0, range.contains(width) else { return nil }
        return CGFloat(width)
    }

    /// 按给定中心和跨度生成左右对称的窗口。
    /// - Parameters:
    ///   - centerX: 对称窗口的中心数据 X 值。
    ///   - width: X 轴窗口跨度，时间图使用秒。
    private func centeredXRange(at centerX: CGFloat, width: CGFloat) -> (min: CGFloat, max: CGFloat) {
        let halfWidth = centerRangePadding(forWidth: width)
        return (centerX - halfWidth, centerX + halfWidth)
    }

    /// 按实际 X 跨度推断日期模式，只有模式实际变化才返回 true。
    /// 达到年档上界时归为年档，其余无匹配区间时保留现有模式。
    func updateDateModeForVisibleRange() -> Bool {
        let mode = dateMode(forWidth: maxX - minX)
        guard mode != dateMode else { return false }
        dateMode = mode
        return true
    }

    /// 年档的切换目标有上限，实际判档范围延伸到所有更大的有限跨度。
    /// - Parameters:
    ///   - width: X 轴窗口跨度，时间图使用秒。
    private func dateMode(forWidth width: CGFloat) -> DateMode {
        let width = TimeInterval(width)
        guard width.isFinite else { return dateMode }
        if let yearRange = dateModeWidthRange(for: .year), width >= yearRange.upperBound {
            return .year
        }
        return dateModeWidthRanges.first {
            $0.mode != .none && $0.range.contains(width) && targetWidth(in: $0.range) != nil
        }?.mode ?? dateMode
    }

    /// 解析浮动日期的时间范围和吸附方向。方向为空时按实际时间绘制。
    /// - Parameter axis: 横轴两端对应的时间范围，已包含全宽模式的留白。
    /// - Returns: 需要显示的时间范围和方向。要求避让数据且当前没有数据区间时返回 nil。
    func bottomAxisFlowDateLayout(in axis: ClosedRange<CGFloat>) -> (range: ClosedRange<CGFloat>, direction: BottomAxisFlowDateDirection?)? {
        switch bottomAxisFlowDateAvoidance {
        case .none:
            return (axis, nil)
        case .boundary(let direction):
            return (axis, direction)
        case .boundarAndData(let direction):
            let points = lineModel.points
            guard let first = points.first(where: { $0.dataType == .data }),
                  let last = points.last(where: { $0.dataType == .data }) else { return nil }
            let lower = max(axis.lowerBound, CGFloat(first.x))
            let upper = min(axis.upperBound, CGFloat(last.x))
            guard lower <= upper else { return nil }
            return (lower...upper, direction)
        }
    }

    /// 返回有界策略的原始边界。无限制或数据边界不可用时返回 nil。
    private func xRangeBounds() -> (min: CGFloat, max: CGFloat)? {
        switch XRangeType {
        case .unlimited:
            return nil
        case .limitedByData:
            guard let first = lineModel.points.first,
                  let last = lineModel.points.last else { return nil }
            return (CGFloat(first.x), CGFloat(last.x))
        case .distaceByNow(let distance):
            let now = CGFloat(Date().timeIntervalSince1970)
            return (now - CGFloat(distance), now)
        }
    }

    /// 根据本次中线路径判断反馈。使用已准备好的绘制点，原始数据首尾单独判断。
    /// - Parameter previousX: 更新窗口前的中线数据 X 值。
    /// - Returns: 经过端点或绘制点的反馈事件，无反馈时返回 nil。
    func centerVibration(from previousX: CGFloat) -> CenterVibration? {
        guard hasCenterCrossLine, !vibrationType.isEmpty else { return nil }
        let center = dataX(atHorizontalFraction: 0.5)
        guard previousX.isFinite, center.isFinite, previousX != center,
              let first = lineModel.points.first, let last = lineModel.points.last,
              !isCenterInDataGap else { return nil }

        let movingRight = center > previousX
        let endpoints = [CGFloat(first.x), CGFloat(last.x)]
        let crossedLimit = endpoints.contains { endpoint in
            if movingRight { return previousX < endpoint && endpoint <= center }
            return center <= endpoint && endpoint < previousX
        }
        if crossedLimit { return .dataLimit }
        guard vibrationType.contains(.dataPoint) else { return nil }

        let points = lineModel.pointsShouldDraw
        let start = movingRight ? upperBoundIndex(for: previousX, in: points) : lowerBoundIndex(for: center, in: points)
        let end = movingRight ? upperBoundIndex(for: center, in: points) : lowerBoundIndex(for: previousX, in: points)
        return points[start..<end].contains { $0.dataType == .data } ? .point : nil
    }

    /// 用原始数据判断当前中线是否位于 Gap 内，Gap 两端的数据点属于可绘制区域。
    var isCenterInDataGap: Bool {
        guard case .distance(let distance) = gapStyle, distance > 0 else { return false }
        let points = lineModel.points
        let center = dataX(atHorizontalFraction: 0.5)
        let right = lowerBoundIndex(for: center, in: points)
        guard right > 0, right < points.count, points[right].x > center else { return false }
        return points[right].x - points[right - 1].x > distance
    }

    /// 从全部原始点查找吸附目标，允许使用符合距离限制的屏外点。
    /// 返回目标点相对中线的 X 位移。无目标时为 nil，已对齐时为零。
    func centerSnapOffset() -> CGFloat? {
        let points = lineModel.points
        guard let index = nearestCenterPointIndex(in: points, within: points.indices) else {
            return nil
        }
        return points[index].x - (minX + (maxX - minX) * 0.5)
    }

    /// 在给定索引中二分比较中线两侧的普通点，等距时取左侧。
    /// 按当前时间限制时先裁掉时段外的候选点；启用 Gap 时拒绝距中线超过阈值的点。
    /// - Parameters:
    ///   - points: 按 X 升序排列、用于本次计算的点集。
    ///   - indices: 在点数组中查找的半开索引区间。
    /// - Returns: 最接近中线的合格原始点索引，无候选时为 nil。
    private func nearestCenterPointIndex(
        in points: [ChartPointModel],
        within indices: Range<Int>
    ) -> Int? {
        let width = maxX - minX
        guard hasCenterCrossLine, width.isFinite, width > 0, !indices.isEmpty else { return nil }

        let centerX = minX + width * 0.5
        var first = indices.lowerBound
        var end = indices.upperBound
        if case .distaceByNow = XRangeType, let limits = xRangeBounds() {
            if points[first].x < limits.min { first = max(first, lowerBoundIndex(for: limits.min, in: points)) }
            if points[end - 1].x > limits.max { end = min(end, upperBoundIndex(for: limits.max, in: points)) }
            guard first < end else { return nil }
        }

        let split = lowerBoundIndex(for: centerX, in: points, within: first..<end)
        var left = split - 1
        var right = split
        while left >= first, points[left].dataType != .data { left -= 1 }
        while right < end, points[right].dataType != .data { right += 1 }
        let index: Int
        switch (left >= first, right < end) {
        case (true, true):
            index = centerX - points[left].x <= points[right].x - centerX ? left : right
        case (true, false):
            index = left
        case (false, true):
            index = right
        case (false, false):
            return nil
        }
        if case .distance(let gapDistance) = gapStyle,
           abs(points[index].x - centerX) > gapDistance { return nil }
        return index
    }
}

// MARK: - Point Selection

extension ChartModel {

    /// 单击时切换中线气泡，下一帧将状态应用到当前选中绘制点。
    func toggleCenterTooltip() {
        showsCenterTooltip.toggle()
    }

    /// 按数据 X 值在绘制点中找到最近的普通点，将选中样式写回原始点。
    /// - Parameters:
    ///   - x: 用于在有序点集中查找的数据 X 值。
    func selectNearestPoint(to x: Double) {
        let point = nearestItem(in: lineModel.pointsShouldDraw, to: x)
            .flatMap { originalPoint(for: $0) }
        lineModel.points.first { $0.style != .normal }?.style = .normal
        point?.style = .selectionBox
    }

    /// 清除与当前绘制点对应的原始数据点上的高亮。
    /// - Parameters:
    ///   - drawnPoint: 绘制列表中用于定位原始数据点的点。
    func clearSelection(for drawnPoint: ChartPointModel) {
        originalPoint(for: drawnPoint)?.style = .normal
    }

    /// 从绘制列表读取第一个高亮点。详情命中和拖动复用该结果。
    var markedPointToDraw: ChartPointModel? {
        lineModel.pointsShouldDraw.first { $0.style != .normal }
    }

    /// 在同 X 的原始点中先匹配对象身份，绘制副本则以相同的 Y 和数据类型匹配。
    /// - Parameters:
    ///   - drawnPoint: 绘制列表中用于定位原始数据点的点。
    private func originalPoint(for drawnPoint: ChartPointModel) -> ChartPointModel? {
        let source = lineModel.points
        let first = lowerBoundIndex(for: drawnPoint.x, in: source)
        let end = upperBoundIndex(for: drawnPoint.x, in: source)
        let candidates = source[first..<end]
        return candidates.first { $0 === drawnPoint }
            ?? candidates.first { $0.y == drawnPoint.y && $0.dataType == drawnPoint.dataType }
    }

    /// 从绘制点查找 X 距离最近的普通数据点。没有普通点时返回 nil。
    /// - Parameters:
    ///   - items: 按 X 升序排列的候选数据点切片。
    ///   - x: 用于在有序点集中查找的数据 X 值。
    /// - Returns: 候选切片内最接近目标 X 的点，无候选时为 nil。
    private func nearestItem(
        in items: [ChartPointModel],
        to x: Double
    ) -> ChartPointModel? {
        guard !items.isEmpty else { return nil }
        return items.filter({$0.dataType == .data}).min {
            abs($0.x - x) < abs($1.x - x)
        }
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

/// 选中详情的文字和可选图标，供普通详情框和中线气泡使用。
@objcMembers public final class ChartSelectionDetail: NSObject {
    /// X 值富文本，时间图通常显示时间。
    public let xText: NSAttributedString
    /// Y 值富文本，通常包含数据值与单位。
    public let yText: NSAttributedString
    /// 数值前的图标名称，支持主工程的图片资源和 SF Symbol。
    public let imageName: String?

    /// 创建选中详情，未提供图片名时只显示文字。
    /// - Parameters:
    ///   - xText: X 值富文本。
    ///   - yText: Y 值富文本。
    ///   - imageName: 可选的图标名称。
    public init(xText: NSAttributedString, yText: NSAttributedString, imageName: String? = nil) {
        self.xText = xText
        self.yText = yText
        self.imageName = imageName
        super.init()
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

/// 用户操作到达的 X 轴可视跨度限制。
@objc public enum XRangeLimit: Int {
    /// 到达最小可视跨度。
    case minimum
    /// 到达最大可视跨度。
    case maximum
}

public enum XRangeType{
    /// 不限制窗口的 X 轴边界。
    case unlimited
    /// 使用首尾数据点作为 X 轴边界。启用中线后，限制的是窗口中心，两侧各允许留出半个窗口宽度。
    case limitedByData
    /// 使用当前时间向前指定秒数作为 X 轴区间。启用中线后，窗口中心限制在这个区间内。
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
    /// - Parameters:
    ///   - left: 区间左端的数据 X 值，时间图使用 Unix 秒。
    ///   - right: 区间右端的数据 X 值，时间图使用 Unix 秒。
    ///   - tapded: 初始时该 Gap 标记是否被选中。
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
        /// 只绘制圆点。半径和边框宽度以点为单位。
        case circle(radius:CGFloat,width:CGFloat,color:UIColor)
        /// 只绘制小圆点。半径和边框宽度以点为单位。
        case littleCircle(radius: CGFloat, width: CGFloat, color: UIColor)
        /// 绘制圆点和普通详情框。
        case circleWithBox(radius: CGFloat, width: CGFloat, color: UIColor)
        /// 绘制圆点和可超出图表的浮层气泡。
        case circleWithPop(radius: CGFloat, width: CGFloat, color: UIColor)

        /// 默认选中圆点的半径、描边宽度和颜色，尺寸单位为点。
        private static let defaultCircle = (radius: CGFloat(8), width: CGFloat(2), color: UIColor.gray)
        /// 中线无气泡时的圆点，半径 4 点，描边宽度 1 点。
        static let selectionLittleCircle: Self = .littleCircle(radius: 4, width: 1, color: defaultCircle.color)
        /// 普通模式的选中样式，绘制圆点和详情框。
        static let selectionBox: Self = .circleWithBox(
            radius: defaultCircle.radius, width: defaultCircle.width, color: defaultCircle.color
        )
        /// 中线的展开样式，绘制圆点和浮动气泡。
        static let selectionPop: Self = .circleWithPop(
            radius: defaultCircle.radius, width: defaultCircle.width, color: defaultCircle.color
        )

        /// 高亮样式共用圆点参数，详情由各自的枚举成员决定。
        var circleAppearance: (radius: CGFloat, width: CGFloat, color: UIColor)? {
            switch self {
            case .normal:
                return nil
            case let .circle(radius, width, color),
                 let .littleCircle(radius, width, color),
                 let .circleWithBox(radius, width, color),
                 let .circleWithPop(radius, width, color):
                return (radius, width, color)
            }
        }

        /// 按枚举成员比较。圆点的半径、线宽和颜色不参与比较。
        /// - Parameters:
        ///   - lhs: 参与比较的左侧点样式。
        ///   - rhs: 参与比较的右侧点样式。
        public static func == (lhs: Style, rhs: Style) -> Bool {
            switch (lhs, rhs) {
            case (.normal, .normal), (.circle, .circle), (.littleCircle, .littleCircle),
                 (.circleWithBox, .circleWithBox), (.circleWithPop, .circleWithPop):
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
    /// Gap 左边界的数据 X 值，普通数据点不使用。
    public var gapLeft:Double = 0
    /// Gap 右边界的数据 X 值，普通数据点不使用。
    public var gapRight:Double = 0
    /// 创建指定数据坐标的点，默认类型为普通数据且没有高亮。
    /// - Parameters:
    ///   - x: 横轴数据坐标，时间图使用 Unix 秒。
    ///   - y: 纵轴数据坐标，单位与数据源一致。
    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
    /// 创建坐标为零、其余字段为默认值的普通数据点。
    public init() {
    }

    /// 创建同坐标和详情配置的独立绘制副本。
    /// - Parameter style: 副本的绘制样式。
    /// - Returns: 新点对象，可用于改变本帧的高亮而保留原始点状态。
    func copyForDrawing(style: Style) -> ChartPointModel {
        let point = ChartPointModel(x: x, y: y)
        point.dataType = dataType
        point.detailSize = detailSize
        point.detailFont = detailFont
        point.detailColor = detailColor
        point.canTouch = canTouch
        point.style = style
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
    /// - Parameters:
    ///   - showType: 指定区间背景的显示范围或方式。
    ///   - left: 区间左端的数据 X 值，时间图使用 Unix 秒。
    ///   - right: 区间右端的数据 X 值，时间图使用 Unix 秒。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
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
    /// 离散取色时是否包含上边界，默认不包含。
    public var includeTop:Bool
    /// 离散取色时是否包含下边界，默认包含。
    public var includeBottom:Bool

    /// 判断数据值是否属于此区间，用于圆点和气泡取色，不改变曲线色带的裁剪范围。
    /// - Parameter value: 与 top、bottom 使用相同单位的数据 Y 值。
    /// - Returns: 同时满足上下边界规则时返回 true。
    public func contains(_ value:Double)->Bool {
        let aboveBottom = includeBottom ? value >= Double(bottom) : value > Double(bottom)
        let belowTop = includeTop ? value <= Double(top) : value < Double(top)
        return aboveBottom && belowTop
    }

    /// 创建以数据 Y 值定位的色带，分别保存上下边界及其颜色。
    /// - Parameters:
    ///   - top: 区域上边界的数据 Y 值。
    ///   - bottom: 区域下边界的数据 Y 值。
    ///   - topColor: 色带上边界的颜色。
    ///   - bottomColor: 色带下边界的颜色。
    ///   - includeTop: 离散取色时是否包含上边界，默认 false。
    ///   - includeBottom: 离散取色时是否包含下边界，默认 true。
    public init(top: CGFloat, bottom: CGFloat, topColor: UIColor,bottomColor: UIColor,
                includeTop: Bool = true, includeBottom: Bool = false) {
        self.top = top
        self.bottom = bottom
        self.topColor = topColor
        self.bottomColor = bottomColor
        self.includeTop = includeTop
        self.includeBottom = includeBottom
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
    /// - Parameters:
    ///   - y: 纵轴数据坐标，单位与数据源一致。
    ///   - lineStyle: 参考线的线型、线宽和颜色配置。
    ///   - lableStyle: 参考线标签的字体、颜色和相对参考线的位置。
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
    /// - Parameters:
    ///   - x: 横轴数据坐标，时间图使用 Unix 秒。
    ///   - lineStyle: 参考线的线型、线宽和颜色配置。
    public init(x: CGFloat, lineStyle: LineStyle) {
        self.x = x
        self.lineStyle = lineStyle
    }
}

@objc public enum DateMode:Int{
    /// 保留现有窗口跨度。显式切换到此模式时不按日期单位重设左边界。
    case none = 0
    /// 小时窗口。
    case hour = 1
    /// 日窗口。
    case day = 2
    /// 周窗口。
    case week = 3
    /// 月窗口。
    case month = 4
    /// 年窗口。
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
/// 轴标签方向及外观。offset、padding 和 radius 均使用点，backgroundColor 为 nil 时没有背景填充。
public enum AxisLabelStyle {
    /// 保存顶部方向的颜色、字体和偏移。具体绘制位置由调用方决定。
    case top(
        color: UIColor, font: UIFont, offset: CGFloat = 0,
        padding: UIEdgeInsets = .zero, backgroundColor: UIColor? = nil, radius: CGFloat = 0
    )
    /// 保存底部方向的颜色、字体和偏移。用于底部轴标签时，偏移单位为点。
    case bottom(
        color: UIColor, font: UIFont, offset: CGFloat = 0,
        padding: UIEdgeInsets = .zero, backgroundColor: UIColor? = nil, radius: CGFloat = 0
    )
    /// 保存左侧方向的颜色、字体和偏移。用于右轴时，标签从轴线向左展开。
    case left(
        color: UIColor, font: UIFont, offset: CGFloat = 0,
        padding: UIEdgeInsets = .zero, backgroundColor: UIColor? = nil, radius: CGFloat = 0
    )
    /// 保存右侧方向的颜色、字体和偏移。用于右轴时，标签从轴线向右展开。
    case right(
        color: UIColor, font: UIFont, offset: CGFloat = 0,
        padding: UIEdgeInsets = .zero, backgroundColor: UIColor? = nil, radius: CGFloat = 0
    )
    /// 不绘制标签。
    case none

    /// 标签尺寸计算使用的四边内边距。
    var labelPadding: UIEdgeInsets {
        switch self {
        case .top(_, _, _, let padding, _, _),
             .bottom(_, _, _, let padding, _, _),
             .left(_, _, _, let padding, _, _),
             .right(_, _, _, let padding, _, _):
            return padding
        case .none:
            return .zero
        }
    }
}

/// 底轴浮动日期和年份的定位及避让规则。
public enum BottomAxisFlowDateAvoidance {
    /// 文字中点跟随日期或年份的实际刻度，不吸附也不推挤。
    case none
    /// 按 horizontalAxisFullFrame 确定横轴边界，沿指定方向吸附和推挤。
    case boundary(BottomAxisFlowDateDirection)
    /// 在横轴与原始数据首尾范围的交集内吸附，内部 Gap 不影响边界。
    case boundarAndData(BottomAxisFlowDateDirection)
}

/// 浮动日期或年份标签在底轴上的吸附方向。
@objc public enum BottomAxisFlowDateDirection: Int {
    /// 标签贴左，遇到下一个区间边界时向左避让。
    case fromLeft
    /// 标签贴右，遇到当前区间起点时向右避让。
    case fromRight
}

/// 折线图双击时如何调整 X 轴窗口。
@objc public enum DoubleTapBehavior:Int{
    /// 不响应双击。
    case none
    /// 依次切换年、月、周、日、小时，到达小时后停止。
    case dateMode
    /// 以双击位置为锚，将 X 轴跨度缩至一半。
    case zoomIn
    /// 以双击位置为锚，将 X 轴跨度扩大至两倍。
    case zoomOut
}
/// 本帧中线反馈，数据端点优先。
enum CenterVibration {
    case point
    case dataLimit
}

/// 横向交互的触觉反馈选项，可叠加数据点和数据端点反馈。
public struct VibrationType: OptionSet {
    /// 可传给 Objective-C 的选项位掩码。
    public let rawValue: Int

    /// 使用位掩码创建配置。
    /// - Parameter rawValue: 由各选项原始值按位或组成，0 表示全部关闭。
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// 关闭所有触觉反馈。
    public static let none: Self = []
    /// 中线经过绘制点或原始数据端点时振动一次。
    public static let dataPoint = Self(rawValue: 1 << 0)
    /// 中线经过原始数据端点时额外振动一次。
    public static let dataLimit = Self(rawValue: 1 << 1)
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

public extension UIColor {
    /// 将低 24 位的 0xRRGGBB 转为 UIColor。alpha 单独传入，默认完全不透明。
    /// - Parameters:
    ///   - hexValue: 编码为 0xRRGGBB 的 RGB 整数。
    ///   - alpha: 颜色透明度，0 为全透明，1 为完全不透明。
    static func hex(_ hexValue: Int , alpha: CGFloat = 1.0) -> UIColor {
        return UIColor(red: (CGFloat)((hexValue & 0xFF0000) >> 16) / 255.0, green: (CGFloat)((hexValue & 0xFF00) >> 8) / 255.0, blue: (CGFloat)(hexValue & 0xFF) / 255.0, alpha: alpha)
    }
    
    /// 使用 0xRRGGBB 与独立的 alpha 初始化 UIColor。RGB 各通道从整数拆出并归一化到 0 至 1。
    /// - Parameters:
    ///   - hex: 编码为 0xRRGGBB 的 RGB 整数。
    ///   - alpha: 颜色透明度，0 为全透明，1 为完全不透明。
    convenience init(hex: Int, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}
