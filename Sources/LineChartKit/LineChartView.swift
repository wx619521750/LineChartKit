//
//  LineChartView.swift
//  ChartTest
//
//  Created by Carlo on 1/13/26.
//

import UIKit

@objc public protocol LineChartViewDelegate:NSObjectProtocol{
    //日历模式变更回调
    @objc optional func lineChartViewDateModeChanged(chartView:LineChartView,mode:DateMode)
    //显示窗口最大最小X值回调
    @objc optional func lineChartViewXRangeChanged(chartView:LineChartView,min:Double,max:Double)
    //用户拖动、缩放或惯性滑动后的显示窗口回调
    @objc optional func lineChartViewXRangeChangedByUserInteraction(chartView:LineChartView,min:Double,max:Double)
    //显示窗口最大最小Y值回调
    @objc optional func lineChartViewYRangeChanged(chartView:LineChartView,min:Double,max:Double)
    //回调横向线段 Y 值，同时传入当前标签配置的颜色和字体
    @objc optional func lineChartViewHLineFormatAttributeStr(chartView:LineChartView,y:Double,color:UIColor,font:UIFont)->NSAttributedString
    //回调右侧最值标签 Y 值，同时传入当前标签配置的颜色和字体
    @objc optional func lineChartViewRightAxisDataMaxMinFormatStr(chartView:LineChartView,min:Double,max:Double,color:UIColor,font:UIFont)->MaxMinAttrModel
    //回调当前可视数据平均值，返回平均值富文本
    @objc optional func lineChartViewRightAxisDataAverageFormatStr(chartView:LineChartView,value:Double,color:UIColor,font:UIFont)->NSAttributedString
    //回调坐标轴刻度值，同时传入对应方向标签配置的颜色和字体
    @objc optional func lineChartViewAxisGraduationFormatStr(chartView:LineChartView,direction:AxisDirection,value:Double,color:UIColor,font:UIFont)->NSAttributedString?
    //回调底部首尾时间标签 X 值，同时传入当前标签配置的颜色和字体
    @objc optional func lineChartViewBottomAxisMaxMinFormatStr(chartView:LineChartView,x:Double,color:UIColor,font:UIFont)->NSAttributedString

    //回调日期自适应刻度；未实现或返回 nil 时使用默认日期刻度
    @objc optional func lineChartViewDateAdaptStamps(chartView:LineChartView,minX:Double,maxX:Double)->DateAdaptStampsModel?

    /// 当前点击的点的格式化字符串
    /// - Parameters:
    ///   - x: 当前点击的数据的x
    ///   - y: 当前点击的数据的x
    ///   - color: 当前点详情配置的文字颜色
    ///   - font: 当前点详情配置的字体
    /// - Returns: 格式化后的 X、Y 富文本
    @objc optional func lineChartViewTapedItemFormatStrs(chartView:LineChartView,x:Double,y:Double,color:UIColor,font:UIFont)->XYAttrModel

}


@objcMembers public class LineChartView: UIView,UIGestureRecognizerDelegate {
    public weak var delegate:LineChartViewDelegate?
    private lazy var drawer = LineChartDrawer(chartView: self)
    public var chartModel = ChartModel(){
        didSet{
            dealData()
        }
    }
    //用于保存手势的临时位置
    private var tempMinX:CGFloat = 0
    //用于保存手势的临时位置
    private var tempMaxX:CGFloat = 0
    //用于保存手势的临时位置
    private var pinchLocation:CGPoint = .zero
    // 标记是否正在拖动选中点的文本框
    private var isLabelPaning = false
    // 模拟 UIScrollView 横向减速效果
    private var horizontalMotionDisplayLink: CADisplayLink?
    private var shouldSnapAfterTap = false
    private var decelerationVelocityX: CGFloat = 0
    private var lastDecelerationTimestamp: CFTimeInterval = 0
    private let decelerationStartVelocityThreshold: CGFloat = 120
    private let decelerationStopVelocityThreshold: CGFloat = 5
    private var centerSnap: CenterSnap?

    private struct CenterSnap {
        let startMinX: CGFloat
        let startMaxX: CGFloat
        let offset: CGFloat
        let startTime: CFTimeInterval
        static let duration: CFTimeInterval = 0.3
    }
    // 采样缓存覆盖当前窗口及左右各一屏，平移期间复用同一批采样点。
    private var sampledPointsCache: [ChartPointModel] = []
    private var samplingCacheMinX: CGFloat?
    private var samplingCacheMaxX: CGFloat?
    private var samplingBaseVisibleRange: CGFloat = 0
    private var samplingSourceCount = 0
    private var samplingSourceFirstIdentifier: ObjectIdentifier?
    private var samplingSourceLastIdentifier: ObjectIdentifier?
    private var isPinchingChart = false
    private let samplingTargetPointCount = 200
    private let samplingOverscanScreenCount: CGFloat = 1

    // MARK: - Lifecycle and Rendering

    /// 在 Core Animation 提供的上下文中更新模型并完成整张图表绘制。
    public override func draw(_ layer: CALayer, in ctx: CGContext) {
        super.draw(layer, in: ctx)
        dealModels()
        drawer.draw(layer: layer, ctx: ctx, chartModel: chartModel)
    }

    /// 保留 UIView 的矩形绘制入口，由图层代理绘制入口负责实际绘制。
    public override func draw(_ rect: CGRect) {
        super.draw(rect)
    }

    /// 用户开始直接触摸时停止正在运行的惯性或对齐动画。
    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        shouldSnapAfterTap = chartModel.hasCenterCrossLine && horizontalMotionDisplayLink != nil
        stopHorizontalMotion()
        super.touchesBegan(touches, with: event)
    }

    /// 创建图表视图并安装点击、拖动和缩放手势。
    public override init(frame: CGRect) {
        super.init(frame: frame)
        addTapGesture()
        setupPanGesture()
        setupPinchGesture()
    }

    /// Storyboard 初始化暂未支持。
    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 视图释放前停止 CADisplayLink，避免惯性回调继续触发。
    deinit {
        stopHorizontalMotion()
    }

    /// 仅允许水平方向明显大于垂直方向的拖动手势开始识别。
    public override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer,pan.view == self else {
            return true
        }
        let velocity = pan.velocity(in: self)
        // 横向滑动才触发
        return abs(velocity.x) > abs(velocity.y)
    }

    /// 按日历单位生成对齐的日期刻度，可用于实现自定义日期刻度代理。
    public func alignedTimestamps(
        start: TimeInterval,
        end: TimeInterval,
        step: TimeIntervalStep,
        calendar: Calendar = .current
    ) -> [TimeInterval] {
        drawer.alignedTimestamps(start: start, end: end, step: step, calendar: calendar)
    }

    /// 重新处理当前数据并请求视图重绘。
    public func reloadData() {
        dealData()
        setNeedsDisplay()
    }
}

// MARK: - Data Processing

extension LineChartView {

    /// 排序原始数据、初始化显示范围并通知相关代理。
    func dealData(){
        if centerSnap != nil { stopHorizontalMotion() }
        let xs = chartModel.lineModel.points.map { $0.x }
        let now = Date().timeIntervalSince1970
        //xRangeType = .distaceByNow的时候，数据超出当前时间，初始拖动会闪动，考虑到数据一般不会超出当前时间，暂不修改
        chartModel.minX = xs.min() ?? now
        chartModel.maxX = xs.max() ?? now
        chartModel.lineModel.points.sort(by: {$0.x<$1.x})
        invalidateSamplingCache()
        dealModels()
        changeDateMode(mode: chartModel.dateMode)
        delegate?.lineChartViewDateModeChanged?(chartView: self, mode: chartModel.dateMode)
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
    }

    /// 根据当前可视范围生成最终参与绘制的数据模型。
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

    private func markCenterSelectionForDrawing(in source: [ChartPointModel], within indices: Range<Int>) {
        guard chartModel.hasCenterCrossLine else { return }
        let lineModel = chartModel.lineModel
        let selectedPoint = nearestCenterPointIndex(in: source, within: indices).map { source[$0] }
        let selection = selectedPoint?.copyForDrawing(style: .selection, showsSelectionTooltip: false)
        insertIfMissing(selectedPoint, into: &lineModel.pointsShouldDraw)

        // 中线模式只在绘制列表里标记选中点，保留原始点的点击状态。
        for index in lineModel.pointsShouldDraw.indices {
            let point = lineModel.pointsShouldDraw[index]
            if let selection, point === selectedPoint {
                lineModel.pointsShouldDraw[index] = selection
            } else if point.style != .normal {
                lineModel.pointsShouldDraw[index] = point.copyForDrawing(style: .normal, showsSelectionTooltip: false)
            }
        }
    }

    /// 返回可视范围，以及包含曲线边界参考点的范围。
    private func visiblePointRanges(
        in source: [ChartPointModel]
    ) -> (visible: Range<Int>, includingReferences: Range<Int>) {
        let minX = chartModel.minX
        let maxX = chartModel.maxX
        let first = lowerBoundIndex(for: minX, in: source)
        let end = upperBoundIndex(for: maxX, in: source)
        guard first <= end, !source.isEmpty else { return (0..<0, 0..<0) }
        let visibleIndices = first..<end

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

    /// 从指定有序数据中截取范围内的点，并保留曲线计算所需的边界参考点。
    private func points(
        in range: ClosedRange<CGFloat>,
        from points: [ChartPointModel]
    ) -> [ChartPointModel] {
        Array(points[pointIndices(in: range, from: points)])
    }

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

    /// 返回当前曲线算法在可视区两侧需要保留的参考点数量。
    private func curveReferencePointCount() -> Int {
        switch chartModel.lineModel.datalineStyle {
        case .monotoneCubic, .catmullRom:
            return 2
        case .straight, .bezier:
            return 1
        }
    }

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

    /// 按 Y 轴配置应用预先计算的范围。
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

    /// 根据 Gap 配置更新当前可视范围内的空数据区域。
    private func updateGapAreas(using visibleData: ArraySlice<ChartPointModel>) {
        switch chartModel.gapStyle {
        case .none:
            chartModel.lineModel.emptyAreas.removeAll()
        case .distance(let distance):
            chartModel.lineModel.emptyAreas = filterPointsByXDistance(visibleData, threshold: distance)
        }
    }

    /// 找出相邻点 X 距离超过阈值的区间并转换为 Gap 模型。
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


    /// 添加gap模型，便于使用chartpointmodel一样的交互逻辑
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

    /// 清空采样缓存，使下一次绘制按最新数据和范围重新采样。
    private func invalidateSamplingCache() {
        sampledPointsCache.removeAll(keepingCapacity: true)
        samplingCacheMinX = nil
        samplingCacheMaxX = nil
        samplingBaseVisibleRange = 0
        samplingSourceCount = 0
        samplingSourceFirstIdentifier = nil
        samplingSourceLastIdentifier = nil
    }

    /// 截取可视范围的采样点，并补回需要高亮的原始数据点。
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

    /// 在数据源或显示窗口超出缓存条件时重建扩展范围采样缓存。
    private func ensureSamplingCache() {
        guard !isSamplingCacheValid() else { return }
        rebuildSamplingCache()
    }

    /// 判断当前数据源、可视范围和缩放比例是否仍可复用现有缓存。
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

    private func samplingSourceMatches(_ source: [ChartPointModel]) -> Bool {
        samplingSourceCount == source.count
            && samplingSourceFirstIdentifier == source.first.map { ObjectIdentifier($0) }
            && samplingSourceLastIdentifier == source.last.map { ObjectIdentifier($0) }
    }

    /// 对当前窗口左右各扩展一屏。等宽平移时复用重叠区并采样新进入的数据。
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

    private func samplingBudget(
        for data: [ChartPointModel], in range: ClosedRange<CGFloat>, visibleRange: CGFloat
    ) -> Int {
        let minX = max(range.lowerBound, data.first?.x ?? range.lowerBound)
        let maxX = min(range.upperBound, data.last?.x ?? range.upperBound)
        let screens = min(1 + samplingOverscanScreenCount * 2, max(0, (maxX - minX) / visibleRange))
        return Int(ceil(CGFloat(samplingTargetPointCount) * screens))
    }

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

    /// 保留范围内的全部旧点（包括边界上相同 X 的点）和曲线参考点。
    private func retainedSampleIndices(
        in range: ClosedRange<CGFloat>, from samples: [ChartPointModel]
    ) -> Range<Int> {
        let references = pointIndices(in: range, from: samples)
        let first = lowerBoundIndex(for: range.lowerBound, in: samples)
        let end = upperBoundIndex(for: range.upperBound, in: samples)
        return min(first, references.lowerBound)..<max(end, references.upperBound)
    }

    /// 缓存预算不足时，只从屏外已有的采样点中重新取点，保留屏内和曲线参考点。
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

    /// 对扩展可视范围执行一次 LTTB，结果会一直复用到缓存失效。
    /// - Parameters:
    ///   - data: 扩展可视范围内的原始数据。
    ///   - threshold: 扩展范围内保留的目标点数。
    /// - Returns: 当前缓存周期内保持不变的采样结果。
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

    /// 计算指定索引区间内数据点的平均坐标。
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

    /// 在候选桶中选择与前一点和下一桶均值构成最大三角形的点。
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

    /// 将极值点按 X 顺序插入结果，并避免同一个模型被重复添加。
    private func insertIfMissing(
        _ point: ChartPointModel?,
        into result: inout [ChartPointModel]
    ) {
        guard let point, !result.contains(where: { $0 === point }) else { return }
        let insertionIndex = lowerBoundIndex(for: point.x, in: result)
        result.insert(point, at: insertionIndex)
    }

    /// 返回第一个 X 大于等于目标值的数据索引。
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

    /// 返回第一个 X 大于目标值的数据索引。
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

    /// 设置窗口最大最小X
    /// - Parameters:
    ///   - min: 最小X
    ///   - max: 最大X
    public func changeXRange(min:Double,max:Double){
        if centerSnap != nil { stopHorizontalMotion() }
        updateXRange(min: min, max: max, isUserInteraction: false)
    }

    /// 更新由手势交互产生的可视 X 轴范围。
    private func changeXRangeByUserInteraction(min: Double, max: Double) {
        updateXRange(min: min, max: max, isUserInteraction: true)
    }

    /// 统一约束和应用 X 轴范围，并发送对应的范围变化回调。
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

    /// 根据配置集中约束 X 轴范围，外部设置、拖动和缩放共用同一套边界。
    private func constrainedXRange(min: Double, max: Double) -> (min: CGFloat, max: CGFloat) {
        let padding = centerRangePadding(forWidth: max - min)
        guard let bounds = xRangeBounds(centerPadding: padding) else { return (min, max) }
        return (Swift.max(min, bounds.min), Swift.min(max, bounds.max))
    }

    /// 允许窗口在边界外留半屏，让首尾可选点也能与中线对齐。
    private func centerRangePadding(forWidth width: CGFloat) -> CGFloat {
        chartModel.hasCenterCrossLine ? max(0, width * 0.5) : 0
    }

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

    /// 通知普通范围变化，并在手动交互时额外通知交互范围变化。
    private func notifyXRangeChanged(isUserInteraction: Bool) {
        delegate?.lineChartViewXRangeChanged?(chartView: self, min: chartModel.minX, max: chartModel.maxX)
        guard isUserInteraction else { return }
        delegate?.lineChartViewXRangeChangedByUserInteraction?(
            chartView: self,
            min: chartModel.minX,
            max: chartModel.maxX
        )
    }
    /// 切换日期模式，并按该模式更新当前显示时间跨度。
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


    /// 根据当前 X 轴跨度自动选择日期显示模式。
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

    /// 安装用于选择或关闭 Tooltip 的点击手势。
    private func addTapGesture(){
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        addGestureRecognizer(tap)
    }
    ///处理点击事件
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

    /// 点击落在当前 Tooltip 内时取消选中并返回 true。
    private func dismissTooltipIfNeeded(at location: CGPoint) -> Bool {
        guard let item = markedPointToDraw, item.showsSelectionTooltip,
              tooltipFrame(item).contains(location) else { return false }
        originalPoint(for: item)?.style = .normal
        setNeedsDisplay()
        return true
    }

    /// 选择与触摸位置 X 坐标最近的数据点并显示 Tooltip。
    private func selectNearestItem(at location: CGPoint) {
        let dataPoint = dataPointFromPointInView(point: location)
        let point = nearestItem(in: chartModel.lineModel.pointsShouldDraw, to: dataPoint.x)
            .flatMap { originalPoint(for: $0) }
        chartModel.lineModel.points.first { $0.style != .normal }?.style = .normal
        point?.style = .selection
        setNeedsDisplay()
    }

    private var markedPointToDraw: ChartPointModel? {
        chartModel.lineModel.pointsShouldDraw.first { $0.style != .normal }
    }

    /// 从绘制点找到原始对象，切换中线模式后也只修改原始数据。
    private func originalPoint(for drawnPoint: ChartPointModel) -> ChartPointModel? {
        let source = chartModel.lineModel.points
        let first = lowerBoundIndex(for: drawnPoint.x, in: source)
        let end = upperBoundIndex(for: drawnPoint.x, in: source)
        let candidates = source[first..<end]
        return candidates.first { $0 === drawnPoint }
            ?? candidates.first { $0.y == drawnPoint.y && $0.dataType == drawnPoint.dataType }
    }

    /// 计算指定选中项对应 Tooltip 的实际视图区域。
    private func tooltipFrame(_ item: ChartPointModel) -> CGRect {
        let center = drawer.deteminItemDetailCenter(item: item)
        return CGRect(
            x: center.x - item.detailSize.width * 0.5,
            y: center.y - item.detailSize.height * 0.5,
            width: item.detailSize.width,
            height: item.detailSize.height
        )
    }

    //数据点和view的pt之间的转换
    private func dataPointFromPointInView(point:CGPoint)->CGPoint{
        let x = chartModel.minX + (point.x-chartModel.chartContentInsert.left)/(self.bounds.width-chartModel.chartContentInsert.left-chartModel.chartContentInsert.right)*(chartModel.maxX-chartModel.minX)
        let y = chartModel.minY + (self.bounds.height-point.y-chartModel.chartContentInsert.bottom)/(self.bounds.height-chartModel.chartContentInsert.top-chartModel.chartContentInsert.bottom)*(chartModel.maxY-chartModel.minY)
        return CGPoint.init(x: x, y: y)
    }
    //获取最近点击事件的位置最近的一个数据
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

    /// 在已按 X 排序的原始点中查找中线两侧最近的有效数据点。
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

    /// 拖动、惯性或缩放结束后，按最终范围吸附到符合距离限制的最近数据点。
    private func startCenterSnap() {
        guard chartModel.hasCenterCrossLine else { return }
        let lineModel = chartModel.lineModel
        // 手势结束可能早于下一帧绘制，用最终范围查找，空白窗口也能对齐到相邻数据。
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

    /// 安装负责 Tooltip 拖动和图表平移的 Pan 手势。
    private func setupPanGesture() {
        let panGesture = UIPanGestureRecognizer(
            target: self,
            action: #selector(handlePan(_:))
        )
        self.addGestureRecognizer(panGesture)
        panGesture.delegate = self
        self.isUserInteractionEnabled = true
    }
    /// 根据 Pan 手势状态分发开始、变化、结束和取消逻辑。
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

    /// 开始拖动时判断本次手势操作 Tooltip 还是平移图表。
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

    /// 拖动过程中更新 Tooltip 选中项或移动图表可视范围。
    private func changePan(_ gesture: UIPanGestureRecognizer) {
        guard !isLabelPaning else {
            selectNearestItem(at: gesture.location(in: self))
            return
        }
        let translation = gesture.translation(in: self)
        gesture.setTranslation(.zero, in: self)
        _ = shiftVisibleRange(by: dataOffsetFromViewTranslation(translation.x))
    }

    /// 结束图表拖动后按配置启动惯性，或者直接对齐中线。
    private func endPan(_ gesture: UIPanGestureRecognizer) {
        let wasPanningLabel = isLabelPaning
        isLabelPaning = false
        guard !wasPanningLabel else { return }
        startDeceleration(with: gesture.velocity(in: self).x)
    }

    /// 安装用于缩放 X 轴范围的 Pinch 手势。
    private func setupPinchGesture() {
        // 创建 Pinch 手势识别器
        let pinchGesture = UIPinchGestureRecognizer(
            target: self,
            action: #selector(handlePinch(_:))
        )
        // 将手势添加到视图
        self.addGestureRecognizer(pinchGesture)
    }

    /// 根据 Pinch 手势状态分发缩放开始和变化逻辑。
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

    /// 记录缩放锚点和手势开始时的 X 轴范围。
    private func beginPinch(_ gesture: UIPinchGestureRecognizer) {
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        isPinchingChart = true
        pinchLocation = gesture.location(in: self)
        tempMaxX = chartModel.maxX
        tempMinX = chartModel.minX
    }

    /// 围绕缩放锚点计算并应用新的 X 轴范围。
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

    /// 缩放结束后按最终范围重建一次采样缓存。
    private func endPinch() {
        isPinchingChart = false
        invalidateSamplingCache()
        setNeedsDisplay()
    }

    /// 将视图坐标中的触摸位置换算为指定范围内的数据 X 值。
    private func dataX(at location: CGPoint, minX: CGFloat, maxX: CGFloat) -> CGFloat {
        let contentWidth = bounds.width - chartModel.chartContentInsert.left - chartModel.chartContentInsert.right
        guard contentWidth > 0 else { return minX }
        let ratio = (location.x - chartModel.chartContentInsert.left) / contentWidth
        return ratio * (maxX - minX) + minX
    }

    /// 当缩放结果过小时，围绕锚点恢复到允许的最小范围宽度。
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

    /// 将屏幕上的水平位移换算为数据坐标中的 X 偏移量。
    private func dataOffsetFromViewTranslation(_ translationX: CGFloat) -> Double {
        guard self.layer.bounds.width > 0 else { return 0 }
        return Double((translationX / self.layer.bounds.width) * CGFloat(chartModel.maxX - chartModel.minX))
    }

    @discardableResult
    /// 按数据偏移移动可视范围，并返回是否完整应用了本次移动。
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

    /// 在给定上下边界内移动范围，越界时吸附到对应边界。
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

    /// 将当前范围整体移动指定距离以完成边界吸附。
    private func applyBoundaryShift(_ distance: CGFloat) {
        guard distance != 0 else { return }
        changeXRangeByUserInteraction(
            min: chartModel.minX + distance,
            max: chartModel.maxX + distance
        )
    }

    /// 使用手指离开时的速度启动横向惯性滑动。
    private func startDeceleration(with velocityX: CGFloat) {
        stopHorizontalMotion()
        guard chartModel.enableDeceleration, abs(velocityX) > decelerationStartVelocityThreshold else {
            startCenterSnap()
            return
        }
        decelerationVelocityX = velocityX
        startHorizontalMotion()
    }

    private func startHorizontalMotion() {
        let displayLink = CADisplayLink(target: self, selector: #selector(handleHorizontalMotionTick(_:)))
        displayLink.add(to: .main, forMode: .common)
        horizontalMotionDisplayLink = displayLink
    }

    /// 停止当前惯性或对齐动画。
    private func stopHorizontalMotion() {
        horizontalMotionDisplayLink?.invalidate()
        horizontalMotionDisplayLink = nil
        decelerationVelocityX = 0
        lastDecelerationTimestamp = 0
        centerSnap = nil
    }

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
        guard displayLink === horizontalMotionDisplayLink else { return }

        let rate = CGFloat(pow(Double(UIScrollView.DecelerationRate.normal.rawValue), deltaTime * 1000))
        decelerationVelocityX *= rate
        if !didMove || abs(decelerationVelocityX) < decelerationStopVelocityThreshold {
            stopHorizontalMotion()
            startCenterSnap()
        }
    }


}
