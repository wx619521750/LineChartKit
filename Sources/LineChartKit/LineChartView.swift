//
//  LineChartView.swift
//  ChartTest
//
//  Created by Carlo on 1/13/26.
//

import UIKit

@objc public protocol LineChartViewDelegate:NSObjectProtocol{
    /// 初始化数据或交互改变日期模式时，报告当前 mode。
    @objc optional func lineChartViewDateModeChanged(chartView:LineChartView,mode:DateMode)
    /// 报告模型中实际的窗口 X 范围。时间图中单位为 Unix 秒，范围可包含中线留白。
    @objc optional func lineChartViewXRangeChanged(chartView:LineChartView,min:Double,max:Double)
    /// 拖动、捏合、惯性或吸附改变窗口范围时，在普通 X 回调之外触发。
    @objc optional func lineChartViewXRangeChangedByUserInteraction(chartView:LineChartView,min:Double,max:Double)
    /// 报告应用固定或自适应策略后的 Y 轴边界。计算绘制模型时可能重复回调。
    @objc optional func lineChartViewYRangeChanged(chartView:LineChartView,min:Double,max:Double)
    /// 为数据 Y 值指定的水平参考线返回富文本，color 和 font 是配置提供的默认样式。
    @objc optional func lineChartViewHLineFormatAttributeStr(chartView:LineChartView,y:Double,color:UIColor,font:UIFont)->NSAttributedString
    /// 格式化当前绘制点的最小和最大 Y 值。返回富文本的实际尺寸用于标签避让。
    @objc optional func lineChartViewRightAxisDataMaxMinFormatStr(chartView:LineChartView,min:Double,max:Double,color:UIColor,font:UIFont)->MaxMinAttrModel
    /// 格式化当前窗口原始普通点的平均 Y 值，value 使用数据源的 Y 轴单位。
    @objc optional func lineChartViewRightAxisDataAverageFormatStr(chartView:LineChartView,value:Double,color:UIColor,font:UIFont)->NSAttributedString
    /// 格式化给定轴方向和数据刻度值的富文本，返回 nil 时使用默认内容。
    @objc optional func lineChartViewAxisGraduationFormatStr(chartView:LineChartView,direction:AxisDirection,value:Double,color:UIColor,font:UIFont)->NSAttributedString?
    /// 格式化底部窗口端点的标签。时间图的 x 为 Unix 秒，颜色和字体取自标签样式。
    @objc optional func lineChartViewBottomAxisMaxMinFormatStr(chartView:LineChartView,x:Double,color:UIColor,font:UIFont)->NSAttributedString

    /// 按给定窗口的起止 X 值生成日期刻度及日期模板。未实现或返回 nil 时使用默认刻度。
    @objc optional func lineChartViewDateAdaptStamps(chartView:LineChartView,minX:Double,maxX:Double)->DateAdaptStampsModel?

    /// 为普通数据点的点击详情返回 X、Y 两行富文本。
    /// - Parameters:
    ///   - chartView: 请求格式化的图表。
    ///   - x: 数据点 X 值，时间图中为 Unix 秒。
    ///   - y: 数据点原始 Y 值。
    ///   - color: 详情的默认文字颜色。
    ///   - font: 详情的默认字体。
    /// - Returns: 详情框的两行富文本。
    @objc optional func lineChartViewTapedItemFormatStrs(chartView:LineChartView,x:Double,y:Double,color:UIColor,font:UIFont)->XYAttrModel

}


@objcMembers public class LineChartView: UIView,UIGestureRecognizerDelegate {
    /// 格式化和范围通知的接收方。视图使用弱引用，使用方负责代理的生命周期。
    public weak var delegate:LineChartViewDelegate?
    /// 首次使用时绑定当前视图的绘制器。绘制与详情框位置计算共用该实例。
    private lazy var drawer = LineChartDrawer(chartView: self)
    /// 图表配置和数据。替换模型时重新处理数据，原地修改数据后可调用 reloadData。
    public var chartModel = ChartModel(){
        didSet{
            dealData()
        }
    }
    /// 捏合开始时的窗口左侧 X 值，是整段缩放的固定基准。
    private var tempMinX:CGFloat = 0
    /// 捏合开始时的窗口右侧 X 值，与 tempMinX 一起确定原始跨度。
    private var tempMaxX:CGFloat = 0
    /// 捏合开始时的触点在视图内的位置，缩放围绕该位置进行。
    private var pinchLocation:CGPoint = .zero
    /// 当前拖动是否从详情框中开始。为 true 时更新选点，否则平移窗口。
    private var isLabelPaning = false
    /// 惯性滑动和中线吸附共享的逐帧回调，同一时间只推进一种水平运动。
    private var horizontalMotionDisplayLink: CADisplayLink?
    /// 记录本次触摸是否打断水平运动。最终识别为轻点时会重新吸附，拖动或缩放开始时清除。
    private var shouldSnapAfterTap = false
    /// 当前惯性速度，单位为屏幕点每秒。每帧按减速率更新。
    private var decelerationVelocityX: CGFloat = 0
    /// 上一帧惯性的时间戳，单位为秒。为 0 时下一帧只初始化计时。
    private var lastDecelerationTimestamp: CFTimeInterval = 0
    /// 启动惯性的速度阈值，单位为点每秒。离手速度绝对值须严格超过此值。
    private let decelerationStartVelocityThreshold: CGFloat = 120
    /// 停止惯性的速度阈值，单位为点每秒。速度绝对值低于此值或平移触边时停止。
    private let decelerationStopVelocityThreshold: CGFloat = 5
    /// 当前中线吸附的参数。逐帧回调运行时，此项为 nil 表示正在推进惯性。
    private var centerSnap: CenterSnap?

    /// 中线对齐动画的起始窗口、位移和时间。
    private struct CenterSnap {
        /// 中线吸附开始时的窗口左侧 X 值。
        let startMinX: CGFloat
        /// 中线吸附开始时的窗口右侧 X 值。
        let startMaxX: CGFloat
        /// 目标点 X 减去中线 X 的有符号差值，两个窗口边界共用该偏移。
        let offset: CGFloat
        /// 动画开始时的单调时钟时间，与 CADisplayLink 的时间戳同源。
        let startTime: CFTimeInterval
        /// 中线吸附动画的时长，单位为秒。
        static let duration: CFTimeInterval = 0.3
    }
    /// 有序采样缓存，覆盖当前窗口及左右各一屏，并可能额外含曲线参考点。
    private var sampledPointsCache: [ChartPointModel] = []
    /// 缓存逻辑范围的左边界，未建立缓存时为 nil。参考点可以位于该边界之外。
    private var samplingCacheMinX: CGFloat?
    /// 缓存逻辑范围的右边界，未建立缓存时为 nil。参考点可以位于该边界之外。
    private var samplingCacheMaxX: CGFloat?
    /// 建立缓存时的窗口宽度，用于判断缩放后是否能复用当前采样密度。
    private var samplingBaseVisibleRange: CGFloat = 0
    /// 建立缓存时的原始点数量，结合首尾对象身份判断数据源是否匹配。
    private var samplingSourceCount = 0
    /// 建立缓存时首个原始点的对象身份，空数据时为 nil。
    private var samplingSourceFirstIdentifier: ObjectIdentifier?
    /// 建立缓存时最后一个原始点的对象身份，空数据时为 nil。
    private var samplingSourceLastIdentifier: ObjectIdentifier?
    /// 是否处于捏合中。期间缓存跳过缩放倍率检查，仍检查数据源和覆盖范围。
    private var isPinchingChart = false
    /// 每屏目标保留的采样点数。采样可补入极值，选中点和 Gap 随后加入绘制列表。
    private let samplingTargetPointCount = 200
    /// 在窗口两侧各预取的屏数，以当前 X 轴窗口宽度为一屏。
    private let samplingOverscanScreenCount: CGFloat = 1

    // MARK: - Lifecycle and Rendering

    /// 图层绘制入口。先更新当前窗口的派生数据，再把图层、当前 CGContext 和模型交给绘制器。
    public override func draw(_ layer: CALayer, in ctx: CGContext) {
        super.draw(layer, in: ctx)
        dealModels()
        drawer.draw(layer: layer, ctx: ctx, chartModel: chartModel)
    }

    /// UIView 的矩形绘制入口，仅转发给父类。曲线由图层绘制回调完成。
    public override func draw(_ rect: CGRect) {
        super.draw(rect)
    }

    /// 触摸开始时停止惯性或吸附，并记录中线模式是否需在轻点确认后重新吸附。
    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        shouldSnapAfterTap = chartModel.hasCenterCrossLine && horizontalMotionDisplayLink != nil
        stopHorizontalMotion()
        super.touchesBegan(touches, with: event)
    }

    /// 使用给定 frame 初始化视图，并安装点击、拖动和捏合手势。
    public override init(frame: CGRect) {
        super.init(frame: frame)
        addTapGesture()
        setupPanGesture()
        setupPinchGesture()
    }

    /// 归档或 Storyboard 初始化入口。当前实现会触发 fatalError，应使用 init(frame:)。
    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 视图释放时使 CADisplayLink 失效并清理动画状态。
    deinit {
        stopHorizontalMotion()
    }

    /// 本视图的拖动识别器在横向速度绝对值大于纵向时才开始识别，其他识别器直接放行。
    public override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer,pan.view == self else {
            return true
        }
        let velocity = pan.velocity(in: self)
        // 横向滑动才触发
        return abs(velocity.x) > abs(velocity.y)
    }

    /// 按日历步长生成底部轴刻度，开启全宽轴线时可向两侧内边距延伸。
    /// - Parameters:
    ///   - start: 开始的 Unix 时间戳，单位为秒。
    ///   - end: 结束的 Unix 时间戳，单位为秒。
    ///   - step: 分钟、小时、天或月的正整数步长。
    ///   - calendar: 用于对齐和推进刻度的日历及其时区。
    /// - Returns: 从早到晚的 Unix 时间戳，输入无效时返回空数组。
    public func alignedTimestamps(
        start: TimeInterval,
        end: TimeInterval,
        step: TimeIntervalStep,
        calendar: Calendar = .current
    ) -> [TimeInterval] {
        drawer.alignedTimestamps(start: start, end: end, step: step, calendar: calendar)
    }

    /// 原地修改数据后重新排序、重置采样缓存和初始窗口，并请求重绘。
    public func reloadData() {
        dealData()
        setNeedsDisplay()
    }
}

// MARK: - Data Processing

extension LineChartView {

    /// 初始化数据的绘图状态。排序原始点、清除缓存、更新绘制模型、应用日期模式，然后通知代理。
    func dealData(){
        if centerSnap != nil { stopHorizontalMotion() }
        let xs = chartModel.lineModel.points.map { $0.x }
        let now = Date().timeIntervalSince1970
        // 初始窗口使用原始数据的首尾 X 值，后续窗口更新时才应用 X 轴边界策略。
        chartModel.minX = xs.min() ?? now
        chartModel.maxX = xs.max() ?? now
        chartModel.lineModel.points.sort(by: {$0.x<$1.x})
        invalidateSamplingCache()
        dealModels()
        changeDateMode(mode: chartModel.dateMode)
        delegate?.lineChartViewDateModeChanged?(chartView: self, mode: chartModel.dateMode)
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
    }

    /// 处理当前窗口的数据。先从原始点计算 Y 轴范围、平均值与 Gap，再根据采样后的绘制点生成极值及中线高亮。
    func dealModels() {
        let lineModel = chartModel.lineModel
        let source = lineModel.points
        let ranges = visiblePointRanges(in: source)
        let visibleData = source[ranges.includingReferences]
        let statistics = visibleYStatistics(in: visibleData)
        let range = yRange(using: statistics.extrema)
        chartModel.minY = range.min
        chartModel.maxY = range.max
        lineModel.visibleAverageY = statistics.average
        updateGapAreas(using: visibleData)
        delegate?.lineChartViewYRangeChanged?(chartView: self, min: chartModel.minY, max: chartModel.maxY)

        lineModel.pointsShouldDraw = sampledVisibleData(
            visibleIndices: ranges.visible,
            indicesIncludingReferences: ranges.includingReferences
        )
        if case .distance = chartModel.gapStyle, !lineModel.emptyAreas.isEmpty {
            addGapModel()
        }
        markCenterSelectionForDrawing(in: source, within: ranges.visible)
        let drawnExtrema = drawnYExtrema()
        lineModel.drawnMinY = drawnExtrema?.min
        lineModel.drawnMaxY = drawnExtrema?.max
    }

    /// 从窗口内原始点中找出距中线最近的点，补回可能被采样省略的对象。
    /// 以独立副本显示中线圆点，并清除绘制列表中的其他高亮，保留原始点上的点击状态。
    private func markCenterSelectionForDrawing(in source: [ChartPointModel], within indices: Range<Int>) {
        guard chartModel.hasCenterCrossLine else { return }
        let lineModel = chartModel.lineModel
        let selectedPoint = nearestCenterPointIndex(in: source, within: indices).map { source[$0] }
        let selection = selectedPoint?.copyForDrawing(style: .selection, showsSelectionTooltip: false)
        insertIfMissing(selectedPoint, into: &lineModel.pointsShouldDraw)

        // 中线模式只在绘制列表保留中线圆点。找不到合格的点时清除绘制列表里的高亮。
        for index in lineModel.pointsShouldDraw.indices {
            let point = lineModel.pointsShouldDraw[index]
            if let selection, point === selectedPoint {
                lineModel.pointsShouldDraw[index] = selection
            } else if point.style != .normal {
                lineModel.pointsShouldDraw[index] = point.copyForDrawing(style: .normal, showsSelectionTooltip: false)
            }
        }
    }

    /// 从按 X 排序的原始数组计算两段半开索引。visible 包含两端 X 边界，includingReferences 则保留用于曲线、Y 轴范围和 Gap 的邻点。
    private func visiblePointRanges(
        in source: [ChartPointModel]
    ) -> (visible: Range<Int>, includingReferences: Range<Int>) {
        let minX = chartModel.minX
        let maxX = chartModel.maxX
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

    /// 从已排序数组取得窗口内的点及曲线边缘所需的参考点，并生成独立数组。
    private func points(
        in range: ClosedRange<CGFloat>,
        from points: [ChartPointModel]
    ) -> [ChartPointModel] {
        Array(points[pointIndices(in: range, from: points)])
    }

    /// 二分定位两个窗口边界，按插值方式扩展参考点，返回源数组索引。无点时返回空范围。
    private func pointIndices(
        in range: ClosedRange<CGFloat>,
        from points: [ChartPointModel]
    ) -> Range<Int> {
        guard !points.isEmpty else { return 0..<0 }

        let extraReferenceCount = curveReferencePointCount() - 1
        let leftIndex = max(0, upperBoundIndex(for: range.lowerBound, in: points) - 1)
        let rightIndex = min(points.count - 1, lowerBoundIndex(for: range.upperBound, in: points))
        let startIndex = max(0, leftIndex - extraReferenceCount)
        let endIndex = min(points.count - 1, rightIndex + extraReferenceCount)
        return min(startIndex, endIndex)..<(endIndex + 1)
    }

    /// 单侧曲线参考点数量。直线和普通贝塞尔各需一个，单调三次和 Catmull–Rom 各需两个。
    private func curveReferencePointCount() -> Int {
        switch chartModel.lineModel.datalineStyle {
        case .monotoneCubic, .catmullRom:
            return 2
        case .straight, .bezier:
            return 1
        }
    }

    /// 按配置单次扫描原始点切片。Y 轴自适应极值计入参考点，平均值只计入窗口内的普通数据点。
    private func visibleYStatistics(
        in points: ArraySlice<ChartPointModel>
    ) -> (extrema: (min: Double, max: Double), average: CGFloat?) {
        let needsAverage: Bool
        switch chartModel.rightAxisDataAvarageStyle {
        case .left, .right: needsAverage = true
        default: needsAverage = false
        }
        let needsExtrema: Bool
        switch chartModel.yRangeType {
        case .fixed, .selfAdaptAll: needsExtrema = false
        default: needsExtrema = true
        }
        guard needsExtrema || needsAverage else { return ((0, 0), nil) }

        let minX = chartModel.minX
        let maxX = chartModel.maxX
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
    private func yRange(using visibleExtrema: (min: Double, max: Double)) -> (min: CGFloat, max: CGFloat) {
        let (minY, maxY) = visibleExtrema
        switch chartModel.yRangeType {
        case .selfAdaptAll:
            let extrema = yExtrema(in: chartModel.lineModel.points)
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
        let lineModel = chartModel.lineModel
        switch chartModel.rightAxisDataMaxMinStyel {
        case .left, .right:
            let minX = chartModel.minX
            let maxX = chartModel.maxX
            let data = lineModel.pointsShouldDraw.lazy.filter {
                $0.x >= minX && $0.x <= maxX && $0.dataType == .data
            }
            return yExtrema(in: data)
        default:
            return nil
        }
    }

    /// 用可视区及其参考点更新空白区间，便于保留横跨边界的 Gap。关闭 Gap 时清空旧结果。
    private func updateGapAreas(using visibleData: ArraySlice<ChartPointModel>) {
        switch chartModel.gapStyle {
        case .none:
            chartModel.lineModel.emptyAreas.removeAll()
        case .distance(let distance):
            chartModel.lineModel.emptyAreas = filterPointsByXDistance(visibleData, threshold: distance)
        }
    }

    /// 比较有序切片中每对相邻点。X 差值大于 threshold 时返回对应空白区间，结果按原扫描顺序排列。
    /// 阈值不大于零或不足两个点时返回空数组。
    func filterPointsByXDistance(_ points: ArraySlice<ChartPointModel>, threshold: CGFloat) -> [horizontalEmptyAreaModel] {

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
    func addGapModel(){
        for arer in chartModel.lineModel.emptyAreas{
            let model = ChartPointModel()
            model.dataType = .gap
            model.x = (arer.left+arer.right)*0.5
            model.y = chartModel.maxY
            model.gapLeft = arer.left
            model.gapRight = arer.right
            chartModel.lineModel.pointsShouldDraw.append(model)
        }
        chartModel.lineModel.pointsShouldDraw.sort(by: {$0.x<$1.x})
    }

    /// 清除采样点、覆盖边界、数据源信息和基准宽度，下次取绘制点时重建。
    private func invalidateSamplingCache() {
        sampledPointsCache.removeAll(keepingCapacity: true)
        samplingCacheMinX = nil
        samplingCacheMaxX = nil
        samplingBaseVisibleRange = 0
        samplingSourceCount = 0
        samplingSourceFirstIdentifier = nil
        samplingSourceLastIdentifier = nil
    }

    /// 从采样缓存取窗口内的点及参考点。visibleIndices 用来补回普通点击选中点；缓存为空时按 indicesIncludingReferences 直接取原始点。
    private func sampledVisibleData(
        visibleIndices: Range<Int>,
        indicesIncludingReferences: Range<Int>
    ) -> [ChartPointModel] {
        ensureSamplingCache()
        let source = chartModel.lineModel.points
        guard !sampledPointsCache.isEmpty else {
            return Array(source[indicesIncludingReferences.clamped(to: source.indices)])
        }

        var result = points(
            in: chartModel.minX...chartModel.maxX,
            from: sampledPointsCache
        )
        if !chartModel.hasCenterCrossLine {
            // 选中状态保留在原始数据中，可视区的选中点需要补回采样结果。
            let indices = visibleIndices.clamped(to: source.indices)
            let markedPoint = source[indices].first { $0.style != .normal }
            insertIfMissing(markedPoint, into: &result)
        }
        return result
    }

    /// 检查缓存是否可用。失效时优先对等宽平移增量补点，其他情况重新采样。
    private func ensureSamplingCache() {
        guard !isSamplingCacheValid() else { return }
        rebuildSamplingCache()
    }

    /// 检查数据源和覆盖范围，边界比较容许少量误差。捏合以外还检查窗口宽度是否为原采样宽度的 0.5 至 2 倍。
    private func isSamplingCacheValid() -> Bool {
        let source = chartModel.lineModel.points
        guard !sampledPointsCache.isEmpty,
              samplingSourceMatches(source),
              let cacheMinX = samplingCacheMinX,
              let cacheMaxX = samplingCacheMaxX else { return false }

        let visibleRange = chartModel.maxX - chartModel.minX
        let tolerance = max(visibleRange * 0.000001, 0.0001)
        guard chartModel.minX >= cacheMinX - tolerance,
              chartModel.maxX <= cacheMaxX + tolerance else { return false }
        guard !isPinchingChart, samplingBaseVisibleRange > 0 else { return true }
        let scale = visibleRange / samplingBaseVisibleRange
        return scale >= 0.5 && scale <= 2
    }

    /// 按原始点数量和首尾对象身份判断是否可复用缓存。原地更新数据后由 reloadData 主动清理。
    private func samplingSourceMatches(_ source: [ChartPointModel]) -> Bool {
        samplingSourceCount == source.count
            && samplingSourceFirstIdentifier == source.first.map { ObjectIdentifier($0) }
            && samplingSourceLastIdentifier == source.last.map { ObjectIdentifier($0) }
    }

    /// 扩展窗口两侧的预取范围，尝试增量补点，不能复用时整段采样。最后更新缓存覆盖范围、基准宽度和数据源信息。
    private func rebuildSamplingCache() {
        let source = chartModel.lineModel.points
        let visibleRange = chartModel.maxX - chartModel.minX
        guard !source.isEmpty, visibleRange > 0 else {
            invalidateSamplingCache()
            return
        }

        let overscanDistance = visibleRange * samplingOverscanScreenCount
        let cacheRange = (chartModel.minX - overscanDistance)...(chartModel.maxX + overscanDistance)

        if let extended = extendSamplingCache(to: cacheRange, from: source, visibleRange: visibleRange) {
            sampledPointsCache = extended
        } else {
            let expandedData = points(in: cacheRange, from: source)
            let budget = samplingBudget(for: expandedData, in: cacheRange, visibleRange: visibleRange)
            sampledPointsCache = resampleLTTB(data: expandedData, threshold: max(samplingTargetPointCount, budget))
        }

        samplingSourceCount = source.count
        samplingSourceFirstIdentifier = source.first.map { ObjectIdentifier($0) }
        samplingSourceLastIdentifier = source.last.map { ObjectIdentifier($0) }
        samplingCacheMinX = cacheRange.lowerBound
        samplingCacheMaxX = cacheRange.upperBound
        samplingBaseVisibleRange = visibleRange
    }

    /// 以截在目标区间内的首尾 X 跨度换算屏数，再向上取整得到采样预算。完整重采样另设一屏下限。
    private func samplingBudget(
        for data: [ChartPointModel], in range: ClosedRange<CGFloat>, visibleRange: CGFloat
    ) -> Int {
        let minX = max(range.lowerBound, data.first?.x ?? range.lowerBound)
        let maxX = min(range.upperBound, data.last?.x ?? range.upperBound)
        let screens = min(1 + samplingOverscanScreenCount * 2, max(0, (maxX - minX) / visibleRange))
        return Int(ceil(CGFloat(samplingTargetPointCount) * screens))
    }

    /// 对数据源相同、窗口等宽且缓存范围有重叠的平移增量采样。
    /// 复用重叠区并以两端锚点拼接新段，只压缩屏外点。条件不满足时返回 nil。
    private func extendSamplingCache(
        to range: ClosedRange<CGFloat>, from source: [ChartPointModel], visibleRange: CGFloat
    ) -> [ChartPointModel]? {
        let tolerance = max(visibleRange * 0.000001, 0.0001)
        guard !isPinchingChart, !sampledPointsCache.isEmpty, samplingSourceMatches(source),
              abs(visibleRange - samplingBaseVisibleRange) <= tolerance,
              let oldMinX = samplingCacheMinX, let oldMaxX = samplingCacheMaxX else { return nil }

        let overlapMin = max(range.lowerBound, oldMinX)
        let overlapMax = min(range.upperBound, oldMaxX)
        guard overlapMin < overlapMax else { return nil }

        let overlap = retainedSampleIndices(in: overlapMin...overlapMax, from: sampledPointsCache)
        var merged = Array(sampledPointsCache[overlap])
        // 以重叠区端点作为新采样段的锚点，拼接时去掉重复的锚点。
        if range.lowerBound < oldMinX, let anchor = merged.first {
            let incomingRange = range.lowerBound...oldMinX
            let boundary = min(oldMinX, anchor.x)
            let incoming = Array(points(in: incomingRange, from: source).prefix { $0.x < boundary })
            let budget = max(2, samplingBudget(for: incoming, in: incomingRange, visibleRange: visibleRange))
            let samples = resampleLTTB(data: incoming + [anchor], threshold: budget + 1)
            merged.insert(contentsOf: samples.dropLast(), at: 0)
        }
        if range.upperBound > oldMaxX, let anchor = merged.last {
            let incomingRange = oldMaxX...range.upperBound
            let boundary = max(oldMaxX, anchor.x)
            let incoming = Array(points(in: incomingRange, from: source).drop { $0.x <= boundary })
            let budget = max(2, samplingBudget(for: incoming, in: incomingRange, visibleRange: visibleRange))
            let samples = resampleLTTB(data: [anchor] + incoming, threshold: budget + 1)
            merged.append(contentsOf: samples.dropFirst())
        }

        return compactSamplingOverscan(merged)
    }

    /// 返回目标范围连同曲线参考点在采样数组中的索引，边界处的所有同 X 点也保留。
    private func retainedSampleIndices(
        in range: ClosedRange<CGFloat>, from samples: [ChartPointModel]
    ) -> Range<Int> {
        let references = pointIndices(in: range, from: samples)
        let first = lowerBoundIndex(for: range.lowerBound, in: samples)
        let end = upperBoundIndex(for: range.upperBound, in: samples)
        return min(first, references.lowerBound)..<max(end, references.upperBound)
    }

    /// 合并后的点数超出预算时，按两侧屏外点数量分配预算并重采样。窗口内的点和参考点全部保留，点数仍可能超标。
    private func compactSamplingOverscan(_ samples: [ChartPointModel]) -> [ChartPointModel] {
        let target = Int(ceil(CGFloat(samplingTargetPointCount) * (1 + samplingOverscanScreenCount * 2))) + 2
        guard samples.count > target else { return samples }

        let visible = retainedSampleIndices(in: chartModel.minX...chartModel.maxX, from: samples)
        let before = samples[..<visible.lowerBound]
        let after = samples[visible.upperBound...]
        let offscreenCount = before.count + after.count
        guard offscreenCount > 0 else { return samples }

        let remaining = max(0, target - visible.count)
        let leftBudget = Int(CGFloat(remaining) * CGFloat(before.count) / CGFloat(offscreenCount))
        var result = resampleLTTB(data: Array(before), threshold: max(3, leftBudget))
        result.append(contentsOf: samples[visible])
        result.append(contentsOf: resampleLTTB(data: Array(after), threshold: max(3, remaining - leftBudget)))
        return result
    }

    /// 对有序点执行 LTTB。保留首尾，内部按点数分桶，用上一个选中点和下一桶均值选择面积最大的候选点。
    /// threshold 是补入 Y 极值前的目标点数。无需压缩或阈值小于 3 时直接返回输入。
    private func resampleLTTB(
        data: [ChartPointModel],
        threshold: Int
    ) -> [ChartPointModel] {
        guard threshold < data.count else { return data }
        guard threshold > 2, let firstPoint = data.first, let lastPoint = data.last else { return data }

        let bucketSize = Double(data.count - 2) / Double(threshold - 2)
        var result = [firstPoint]
        var previousSelectedIndex = 0

        for i in 0..<(threshold - 2) {
            let candidateStart = Int(Double(i) * bucketSize) + 1
            let candidateEnd = min(Int(Double(i + 1) * bucketSize) + 1, data.count - 1)
            let averageStart = Int(Double(i + 1) * bucketSize) + 1
            let averageEnd = min(Int(Double(i + 2) * bucketSize) + 1, data.count)
            let candidateRange = candidateStart..<candidateEnd
            let averageRange = averageStart..<averageEnd
            let averagePoint = averagePoint(
                in: data,
                range: averageRange
            )
            let selectedIndex = largestTrianglePointIndex(
                in: data,
                candidateRange: candidateRange,
                previousIndex: previousSelectedIndex,
                averagePoint: averagePoint
            )

            result.append(data[selectedIndex])
            previousSelectedIndex = selectedIndex
        }

        result.append(lastPoint)
        insertIfMissing(data.min(by: { $0.y < $1.y }), into: &result)
        insertIfMissing(data.max(by: { $0.y < $1.y }), into: &result)
        return result
    }

    /// 计算采样桶内 X、Y 的算术平均值。range 必须是数组内的有效非空区间。
    private func averagePoint(
        in data: [ChartPointModel],
        range: Range<Int>
    ) -> CGPoint {
        var totalX: CGFloat = 0
        var totalY: CGFloat = 0
        for index in range {
            totalX += data[index].x
            totalY += data[index].y
        }
        let count = CGFloat(range.count)
        return CGPoint(x: totalX / count, y: totalY / count)
    }

    /// 查找与上一选中点及下一桶均值构成最大三角形的候选点，等面积时保留先遇到的索引。
    private func largestTrianglePointIndex(
        in data: [ChartPointModel],
        candidateRange: Range<Int>,
        previousIndex: Int,
        averagePoint: CGPoint
    ) -> Int {
        var largestArea: CGFloat = -1
        var selectedIndex = candidateRange.lowerBound
        let previousPoint = data[previousIndex]

        for index in candidateRange {
            let point = data[index]
            let area = abs(
                (previousPoint.x - averagePoint.x) * (point.y - previousPoint.y) -
                (previousPoint.x - point.x) * (averagePoint.y - previousPoint.y)
            )
            guard area > largestArea else { continue }
            largestArea = area
            selectedIndex = index
        }
        return selectedIndex
    }

    /// 按 X 插入可选点。nil 或同一对象已存在时跳过，同 X 的不同对象仍可插入。
    private func insertIfMissing(
        _ point: ChartPointModel?,
        into result: inout [ChartPointModel]
    ) {
        guard let point, !result.contains(where: { $0 === point }) else { return }
        let insertionIndex = lowerBoundIndex(for: point.x, in: result)
        result.insert(point, at: insertionIndex)
    }

    /// 在有序数组或指定索引区间内二分查找第一个 X 大于等于目标值的位置，无匹配时返回区间上界。
    private func lowerBoundIndex(
        for x: CGFloat, in points: [ChartPointModel], within indices: Range<Int>? = nil
    ) -> Int {
        var lower = indices?.lowerBound ?? 0
        var upper = indices?.upperBound ?? points.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if points[middle].x < x {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return lower
    }

    /// 在有序数组中二分查找首个 X 严格大于目标值的位置，无匹配时返回 endIndex。
    private func upperBoundIndex(for x: CGFloat, in points: [ChartPointModel]) -> Int {
        var lower = 0
        var upper = points.count
        while lower < upper {
            let middle = lower + (upper - lower) / 2
            if points[middle].x <= x {
                lower = middle + 1
            } else {
                upper = middle
            }
        }
        return lower
    }


}

// MARK: - Visible Range

extension LineChartView {

    /// 从外部设置窗口，停止进行中的中线吸附。
    /// - Parameters:
    ///   - min: 请求的左侧 X 值，时间图中为 Unix 秒。
    ///   - max: 请求的右侧 X 值，时间图中为 Unix 秒。
    /// 应用边界策略后，如范围变化则通知普通范围代理。
    public func changeXRange(min:Double,max:Double){
        if centerSnap != nil { stopHorizontalMotion() }
        updateXRange(min: min, max: max, isUserInteraction: false)
    }

    /// 应用手势或运动产生的 X 范围，变化时额外通知交互代理。
    private func changeXRangeByUserInteraction(min: Double, max: Double) {
        updateXRange(min: min, max: max, isUserInteraction: true)
    }

    /// 裁剪请求范围后写回模型，实际变化时请求重绘并回调，最后按窗口跨度检查日期模式。
    private func updateXRange(min: Double, max: Double, isUserInteraction: Bool) {
        let range = constrainedXRange(min: min, max: max)
        guard range.min != chartModel.minX || range.max != chartModel.maxX else {
            autoChangeDateMode()
            return
        }
        chartModel.minX = range.min
        chartModel.maxX = range.max
        setNeedsDisplay()
        notifyXRangeChanged(isUserInteraction: isUserInteraction)
        autoChangeDateMode()
    }

    /// 计算请求窗口的中线留白量，再分别限制左右端点。
    private func constrainedXRange(min: Double, max: Double) -> (min: CGFloat, max: CGFloat) {
        let padding = centerRangePadding(forWidth: max - min)
        guard let bounds = xRangeBounds(centerPadding: padding) else { return (min, max) }
        return (Swift.max(min, bounds.min), Swift.min(max, bounds.max))
    }

    /// 中线开启时返回半个窗口的留白宽度，使边缘点也可居中。参数和返回值均使用 X 轴单位。
    private func centerRangePadding(forWidth width: CGFloat) -> CGFloat {
        chartModel.hasCenterCrossLine ? max(0, width * 0.5) : 0
    }

    /// 返回有界策略的边界，并按需加上两侧留白。无限制或数据边界不可用时返回 nil。
    private func xRangeBounds(centerPadding: CGFloat = 0) -> (min: CGFloat, max: CGFloat)? {
        switch chartModel.XRangeType {
        case .unlimited:
            return nil
        case .limitedByData:
            guard let first = chartModel.lineModel.points.first,
                  let last = chartModel.lineModel.points.last else { return nil }
            return (first.x - centerPadding, last.x + centerPadding)
        case .distaceByNow(let distance):
            let now = Date().timeIntervalSince1970
            return (now - distance - centerPadding, now + centerPadding)
        }
    }

    /// 将模型中的实际范围发给普通代理。如果 isUserInteraction 为 true，也发送交互范围回调。
    private func notifyXRangeChanged(isUserInteraction: Bool) {
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
        guard isUserInteraction else { return }
        delegate?.lineChartViewXRangeChangedByUserInteraction?(
            chartView: self,
            min: chartModel.minX,
            max: chartModel.maxX
        )
    }
    /// 按日期模式以当前 maxX 为右端重设窗口。hour 至 year 使用固定秒数；none 保留范围。随后重绘并通知 X 范围。
    public func changeDateMode(mode:DateMode){
        if centerSnap != nil { stopHorizontalMotion() }
        chartModel.dateMode = mode
        switch chartModel.dateMode {
        case .hour:
            chartModel.minX = chartModel.maxX-3600
        case .day:
            chartModel.minX = chartModel.maxX-3600*24
        case .week:
            chartModel.minX = chartModel.maxX-3600*24*7
        case .month:
            chartModel.minX = chartModel.maxX-3600*24*30
        case .year:
            chartModel.minX = chartModel.maxX-3600*24*30*12
        case .none:
            break
        }
        self.setNeedsDisplay()
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
    }


    /// 按实际 X 跨度推断日期模式，结果变化时回调。跨度超过年模式阈值时保留现有模式。
    private func autoChangeDateMode() {
        let previousMode = chartModel.dateMode
        let range = chartModel.maxX - chartModel.minX
        if range <= 3600 {
            chartModel.dateMode = .hour
        } else if range <= 3600 * 24 {
            chartModel.dateMode = .day
        } else if range <= 3600 * 24 * 7 {
            chartModel.dateMode = .week
        } else if range <= 3600 * 24 * 30 {
            chartModel.dateMode = .month
        } else if range <= 3600 * 24 * 30 * 12 {
            chartModel.dateMode = .year
        }
        guard chartModel.dateMode != previousMode else { return }
        delegate?.lineChartViewDateModeChanged?(chartView: self, mode: chartModel.dateMode)
    }
}

// MARK: - Tooltip Selection

extension LineChartView {

    /// 安装点击识别器，用于选点、关闭详情或恢复被轻点打断的中线吸附。
    private func addTapGesture(){
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        addGestureRecognizer(tap)
    }
    /// 普通模式下优先关闭被命中的详情，否则选择最近绘制点。中线模式下只有点击打断水平运动后才重新吸附。
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let interruptedMotion = shouldSnapAfterTap || horizontalMotionDisplayLink != nil
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        if chartModel.hasCenterCrossLine {
            if interruptedMotion { startCenterSnap() }
            return
        }
        let location = gesture.location(in: self)
        guard !dismissTooltipIfNeeded(at: location) else { return }
        selectNearestItem(at: location)
    }

    /// 点击命中可见详情时清除原始点样式并重绘。返回 true 表示点击已处理。
    private func dismissTooltipIfNeeded(at location: CGPoint) -> Bool {
        guard let item = markedPointToDraw, item.showsSelectionTooltip,
              tooltipFrame(item).contains(location) else { return false }
        originalPoint(for: item)?.style = .normal
        setNeedsDisplay()
        return true
    }

    /// 通过绘制点命中最近的普通数据点，再清除旧高亮并将新样式写入原始点。
    private func selectNearestItem(at location: CGPoint) {
        let dataPoint = dataPointFromPointInView(point: location)
        let point = nearestItem(in: chartModel.lineModel.pointsShouldDraw, to: dataPoint.x)
            .flatMap { originalPoint(for: $0) }
        chartModel.lineModel.points.first { $0.style != .normal }?.style = .normal
        point?.style = .selection
        setNeedsDisplay()
    }

    /// 从绘制列表读取第一个高亮点。详情命中和拖动复用该结果。
    private var markedPointToDraw: ChartPointModel? {
        chartModel.lineModel.pointsShouldDraw.first { $0.style != .normal }
    }

    /// 在同 X 的原始点中先匹配对象身份，绘制副本则以相同的 Y 和数据类型匹配。
    private func originalPoint(for drawnPoint: ChartPointModel) -> ChartPointModel? {
        let source = chartModel.lineModel.points
        let first = lowerBoundIndex(for: drawnPoint.x, in: source)
        let end = upperBoundIndex(for: drawnPoint.x, in: source)
        let candidates = source[first..<end]
        return candidates.first { $0 === drawnPoint }
            ?? candidates.first { $0.y == drawnPoint.y && $0.dataType == drawnPoint.dataType }
    }

    /// 以详情框中心与已保存尺寸构建命中区域，返回视图坐标中的矩形。
    private func tooltipFrame(_ item: ChartPointModel) -> CGRect {
        let center = drawer.deteminItemDetailCenter(item: item)
        return CGRect(
            x: center.x - item.detailSize.width * 0.5,
            y: center.y - item.detailSize.height * 0.5,
            width: item.detailSize.width,
            height: item.detailSize.height
        )
    }

    /// 扣除内边距并翻转屏幕 Y 方向，将视图触点换算成数据坐标。绘图区宽高需有效。
    private func dataPointFromPointInView(point:CGPoint)->CGPoint{
        let x = chartModel.minX + (point.x-chartModel.chartContentInsert.left)/(self.bounds.width-chartModel.chartContentInsert.left-chartModel.chartContentInsert.right)*(chartModel.maxX-chartModel.minX)
        let y = chartModel.minY + (self.bounds.height-point.y-chartModel.chartContentInsert.bottom)/(self.bounds.height-chartModel.chartContentInsert.top-chartModel.chartContentInsert.bottom)*(chartModel.maxY-chartModel.minY)
        return CGPoint.init(x: x, y: y)
    }
    /// 从绘制点查找 X 距离最近的普通数据点。没有普通点时返回 nil。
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

// MARK: - Center Cross Line

extension LineChartView {

    /// 在给定索引中二分比较中线两侧的普通点，等距时取左侧。
    /// 按当前时间限制时先裁掉时段外的候选点；启用 Gap 时拒绝距中线超过阈值的点。
    private func nearestCenterPointIndex(in points: [ChartPointModel], within indices: Range<Int>) -> Int? {
        let width = chartModel.maxX - chartModel.minX
        let insets = chartModel.chartContentInsert
        guard chartModel.hasCenterCrossLine, width.isFinite, width > 0, !indices.isEmpty,
              bounds.width > insets.left + insets.right,
              bounds.height > insets.top + insets.bottom else { return nil }

        let centerX = chartModel.minX + width * 0.5
        var first = indices.lowerBound
        var end = indices.upperBound
        if case .distaceByNow = chartModel.XRangeType, let limits = xRangeBounds() {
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
        if case .distance(let gapDistance) = chartModel.gapStyle,
           abs(points[index].x - centerX) > gapDistance { return nil }
        return index
    }

    /// 以交互结束后的实际窗口从原始点寻找目标，符合条件的屏外点也可用于吸附。无目标则重绘以清掉圆点，已对齐时跳过动画。
    private func startCenterSnap() {
        guard chartModel.hasCenterCrossLine else { return }
        let lineModel = chartModel.lineModel
        // 用手势结束时的窗口直接查原始点，所以符合限制的屏外点也可吸附。
        // 找不到目标时请求重绘，清除上一帧的选中圆点。
        guard let index = nearestCenterPointIndex(in: lineModel.points, within: lineModel.points.indices) else {
            setNeedsDisplay()
            return
        }
        let point = lineModel.points[index]
        let minX = chartModel.minX
        let maxX = chartModel.maxX
        let offset = point.x - (minX + (maxX - minX) * 0.5)
        guard offset != 0 else { return }
        centerSnap = CenterSnap(startMinX: minX, startMaxX: maxX, offset: offset, startTime: CACurrentMediaTime())
        startHorizontalMotion()
    }

    /// 按时间戳推进 0.3 秒三次缓出动画，并以相同位移更新两端。动画完成或关闭中线后清理逐帧回调。
    private func updateCenterSnap(_ snap: CenterSnap, at timestamp: CFTimeInterval) {
        guard chartModel.hasCenterCrossLine else {
            stopHorizontalMotion()
            return
        }
        let progress = min(max((timestamp - snap.startTime) / CenterSnap.duration, 0), 1)
        let distance = snap.offset * (1 - pow(1 - progress, 3))
        if progress == 1 { stopHorizontalMotion() }
        changeXRangeByUserInteraction(min: snap.startMinX + distance, max: snap.startMaxX + distance)
    }
}

// MARK: - Gestures

extension LineChartView {

    /// 安装负责水平窗口平移和详情拖动的 Pan 手势。
    private func setupPanGesture() {
        let panGesture = UIPanGestureRecognizer(
            target: self,
            action: #selector(handlePan(_:))
        )
        self.addGestureRecognizer(panGesture)
        panGesture.delegate = self
        self.isUserInteractionEnabled = true
    }
    /// 按手势状态分发拖动处理。正常结束可启动惯性或吸附，取消与失败时只清理状态。
    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        switch gesture.state {
        case .began:
            beginPan(gesture)
        case .changed:
            changePan(gesture)
        case .ended:
            endPan(gesture)
        case .cancelled, .failed:
            // 惯性由平移正常结束时启动，取消时只清理平移状态。
            isLabelPaning = false
        default:
            break
        }
    }

    /// 停止已有的水平动画，并按起始触点是否命中普通模式下的详情，决定此次拖动的用途。
    private func beginPan(_ gesture: UIPanGestureRecognizer) {
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        guard !chartModel.hasCenterCrossLine,
              let item = markedPointToDraw, item.showsSelectionTooltip else {
            isLabelPaning = false
            return
        }
        isLabelPaning = tooltipFrame(item).contains(gesture.location(in: self))
    }

    /// 详情拖动时更新选点。窗口平移时将横向手势增量换为数据位移，并清零已使用的增量。
    private func changePan(_ gesture: UIPanGestureRecognizer) {
        guard !isLabelPaning else {
            selectNearestItem(at: gesture.location(in: self))
            return
        }
        let translation = gesture.translation(in: self)
        gesture.setTranslation(.zero, in: self)
        _ = shiftVisibleRange(by: dataOffsetFromViewTranslation(translation.x))
    }

    /// 清除详情拖动标记。若结束的是窗口平移，则以松手速度决定惯性或吸附。
    private func endPan(_ gesture: UIPanGestureRecognizer) {
        let wasPanningLabel = isLabelPaning
        isLabelPaning = false
        guard !wasPanningLabel else { return }
        startDeceleration(with: gesture.velocity(in: self).x)
    }

    /// 安装用于 X 轴缩放的捏合识别器。
    private func setupPinchGesture() {
        // 创建 Pinch 手势识别器
        let pinchGesture = UIPinchGestureRecognizer(
            target: self,
            action: #selector(handlePinch(_:))
        )
        // 将手势添加到视图
        self.addGestureRecognizer(pinchGesture)
    }

    /// 捏合正常结束时清理缩放并尝试吸附，取消或失败只清理缩放状态和缓存。
    @objc private func handlePinch(_ gesture: UIPinchGestureRecognizer) {
        switch gesture.state {
        case .began:
            beginPinch(gesture)
        case .changed:
            changePinch(gesture)
        case .ended:
            endPinch()
            startCenterSnap()
        case .cancelled, .failed:
            endPinch()
        default:
            break
        }
    }

    /// 停止水平运动，记录起始触点和 X 范围，开启捏合期间的缓存复用规则。
    private func beginPinch(_ gesture: UIPinchGestureRecognizer) {
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        isPinchingChart = true
        pinchLocation = gesture.location(in: self)
        tempMaxX = chartModel.maxX
        tempMinX = chartModel.minX
    }

    /// 使用手势缩放比例的倒数，以初始触点为锚计算窗口，再应用最小跨度和范围边界。
    private func changePinch(_ gesture: UIPinchGestureRecognizer) {
        let locationX = dataX(at: pinchLocation, minX: tempMinX, maxX: tempMaxX)
        let scale = 1 / gesture.scale
        let proposedRange = (
            min: locationX - (locationX - tempMinX) * scale,
            max: locationX + (tempMaxX - locationX) * scale
        )
        let range = rangeRespectingMinimumWidth(proposedRange, anchorX: locationX)
        changeXRangeByUserInteraction(min: range.min, max: range.max)
    }

    /// 清理捏合状态与旧缓存，请求下一次绘制按窗口宽度重新采样。
    private func endPinch() {
        isPinchingChart = false
        invalidateSamplingCache()
        setNeedsDisplay()
    }

    /// 将视图触点的 X 映射到指定数据范围。绘图区宽度不大于零时，直接返回 minX。
    private func dataX(at location: CGPoint, minX: CGFloat, maxX: CGFloat) -> CGFloat {
        let contentWidth = bounds.width - chartModel.chartContentInsert.left - chartModel.chartContentInsert.right
        guard contentWidth > 0 else { return minX }
        let ratio = (location.x - chartModel.chartContentInsert.left) / contentWidth
        return ratio * (maxX - minX) + minX
    }

    /// 缩放提议小于最小跨度时，按锚点在原窗口中的相对位置构造最小宽度窗口。
    private func rangeRespectingMinimumWidth(
        _ range: (min: CGFloat, max: CGFloat),
        anchorX: CGFloat
    ) -> (min: CGFloat, max: CGFloat) {
        let minimumWidth = max(chartModel.minimumXRange, 0)
        guard minimumWidth > 0, range.max - range.min < minimumWidth else { return range }

        let originalWidth = tempMaxX - tempMinX
        let anchorRatio = originalWidth > 0
            ? min(max((anchorX - tempMinX) / originalWidth, 0), 1)
            : 0.5
        let minX = anchorX - minimumWidth * anchorRatio
        return (minX, minX + minimumWidth)
    }

    /// 按图层总宽度将屏幕水平位移换算为数据 X 偏移。图层宽度不大于零时返回 0。
    private func dataOffsetFromViewTranslation(_ translationX: CGFloat) -> Double {
        guard self.layer.bounds.width > 0 else { return 0 }
        return Double((translationX / self.layer.bounds.width) * CGFloat(chartModel.maxX - chartModel.minX))
    }

    /// 从窗口两端减去数据偏移来平移范围。返回 false 表示触及边界，可用于停止惯性。
    @discardableResult
    private func shiftVisibleRange(by dataOffset: Double) -> Bool {
        let newMinX = chartModel.minX - dataOffset
        let newMaxX = chartModel.maxX - dataOffset

        let padding = centerRangePadding(forWidth: chartModel.maxX - chartModel.minX)
        guard let bounds = xRangeBounds(centerPadding: padding) else {
            changeXRangeByUserInteraction(min: newMinX, max: newMaxX)
            return true
        }
        return shiftRange(newMinX: newMinX, newMaxX: newMaxX, lowerBound: bounds.min, upperBound: bounds.max)
    }

    /// 尝试移动到指定窗口位置。越界时平移到相应边界并返回 false。
    private func shiftRange(
        newMinX: CGFloat,
        newMaxX: CGFloat,
        lowerBound: CGFloat,
        upperBound: CGFloat
    ) -> Bool {
        if newMinX < lowerBound {
            applyBoundaryShift(lowerBound - chartModel.minX)
            return false
        }
        if newMaxX > upperBound {
            applyBoundaryShift(upperBound - chartModel.maxX)
            return false
        }
        changeXRangeByUserInteraction(min: newMinX, max: newMaxX)
        return true
    }

    /// 将有符号的 X 位移同时加到窗口两端，让窗口保持宽度并贴齐边界。
    private func applyBoundaryShift(_ distance: CGFloat) {
        guard distance != 0 else { return }
        changeXRangeByUserInteraction(
            min: chartModel.minX + distance,
            max: chartModel.maxX + distance
        )
    }

    /// 惯性开启且离手速度绝对值超过启动阈值时开始逐帧减速，其余情况直接尝试中线吸附。
    private func startDeceleration(with velocityX: CGFloat) {
        stopHorizontalMotion()
        guard chartModel.enableDeceleration, abs(velocityX) > decelerationStartVelocityThreshold else {
            startCenterSnap()
            return
        }
        decelerationVelocityX = velocityX
        startHorizontalMotion()
    }

    /// 在主运行循环的 common 模式安装共用的 CADisplayLink。
    private func startHorizontalMotion() {
        let displayLink = CADisplayLink(target: self, selector: #selector(handleHorizontalMotionTick(_:)))
        displayLink.add(to: .main, forMode: .common)
        horizontalMotionDisplayLink = displayLink
    }

    /// 使逐帧回调失效，清除惯性速度、计时和中线吸附状态。
    private func stopHorizontalMotion() {
        horizontalMotionDisplayLink?.invalidate()
        horizontalMotionDisplayLink = nil
        decelerationVelocityX = 0
        lastDecelerationTimestamp = 0
        centerSnap = nil
    }

    /// 逐帧推进当前中线吸附，或按 UIScrollView 的减速率更新惯性。碰到边界或不足停止速度时转入吸附。
    @objc private func handleHorizontalMotionTick(_ displayLink: CADisplayLink) {
        if let centerSnap {
            updateCenterSnap(centerSnap, at: displayLink.targetTimestamp)
            return
        }
        if lastDecelerationTimestamp == 0 {
            lastDecelerationTimestamp = displayLink.timestamp
            return
        }

        let deltaTime = displayLink.timestamp - lastDecelerationTimestamp
        lastDecelerationTimestamp = displayLink.timestamp

        let didMove = shiftVisibleRange(by: dataOffsetFromViewTranslation(decelerationVelocityX * CGFloat(deltaTime)))
        // 范围变化的代理回调可能已打断本次惯性。
        guard displayLink === horizontalMotionDisplayLink else { return }

        let rate = CGFloat(pow(Double(UIScrollView.DecelerationRate.normal.rawValue), deltaTime * 1000))
        decelerationVelocityX *= rate
        if !didMove || abs(decelerationVelocityX) < decelerationStopVelocityThreshold {
            stopHorizontalMotion()
            startCenterSnap()
        }
    }


}
