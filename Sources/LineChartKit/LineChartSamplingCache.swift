import CoreGraphics

/// 管理单个图表窗口的采样点。缓存覆盖当前窗口及左右预取区，窗口移动时尽可能复用现有采样。
final class LineChartSamplingCache {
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
    /// 每屏目标保留的采样点数。采样可补入极值，选中点和 Gap 随后加入绘制列表。
    private let samplingTargetPointCount = 200
    /// 在窗口两侧各预取的屏数，以当前 X 轴窗口宽度为一屏。
    private let samplingOverscanScreenCount: CGFloat = 1

    /// 返回窗口内的采样点及曲线边界参考点。source 需要按 X 升序排列。
    /// 捏合期间只检查数据源和覆盖范围。缓存为空时返回 nil，由调用方使用原始点。
    /// - Parameters:
    ///   - source: 按 X 升序排列的原始数据源。
    ///   - window: 当前可视窗口的最小和最大数据 X 值。
    ///   - isPinching: 当前是否正在捏合，用于选择采样缓存的复用规则。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    /// - Returns: 窗口采样点及必要的参考点，无可用缓存时为 nil。
    func sampledPoints(
        from source: [ChartPointModel],
        in window: (min: CGFloat, max: CGFloat),
        isPinching: Bool,
        referencePointCount: Int
    ) -> [ChartPointModel]? {
        if !isSamplingCacheValid(for: source, window: window, isPinching: isPinching) {
            rebuildSamplingCache(
                from: source,
                window: window,
                isPinching: isPinching,
                referencePointCount: referencePointCount
            )
        }
        guard !sampledPointsCache.isEmpty else { return nil }

        return points(
            in: window.min...window.max,
            from: sampledPointsCache,
            referencePointCount: referencePointCount
        )
    }

    /// 清除采样点、覆盖边界、数据源信息和基准宽度，下次取绘制点时重建。
    func invalidate() {
        sampledPointsCache.removeAll(keepingCapacity: true)
        samplingCacheMinX = nil
        samplingCacheMaxX = nil
        samplingBaseVisibleRange = 0
        samplingSourceCount = 0
        samplingSourceFirstIdentifier = nil
        samplingSourceLastIdentifier = nil
    }

    /// 检查数据源和覆盖范围，边界比较容许少量误差。捏合以外还检查窗口宽度是否为原采样宽度的 0.5 至 2 倍。
    /// - Parameters:
    ///   - source: 按 X 升序排列的原始数据源。
    ///   - window: 当前可视窗口的最小和最大数据 X 值。
    ///   - isPinching: 当前是否正在捏合，用于选择采样缓存的复用规则。
    /// - Returns: 当前缓存满足复用条件时为 true。
    private func isSamplingCacheValid(
        for source: [ChartPointModel],
        window: (min: CGFloat, max: CGFloat),
        isPinching: Bool
    ) -> Bool {
        guard !sampledPointsCache.isEmpty,
              samplingSourceMatches(source),
              let cacheMinX = samplingCacheMinX,
              let cacheMaxX = samplingCacheMaxX else { return false }

        let visibleRange = window.max - window.min
        let tolerance = max(visibleRange * 0.000001, 0.0001)
        guard window.min >= cacheMinX - tolerance,
              window.max <= cacheMaxX + tolerance else { return false }
        guard !isPinching, samplingBaseVisibleRange > 0 else { return true }
        let scale = visibleRange / samplingBaseVisibleRange
        return scale >= 0.5 && scale <= 2
    }

    /// 按原始点数量和首尾对象身份判断是否可复用缓存。原地更新数据后由 reloadData 主动清理。
    /// - Parameters:
    ///   - source: 按 X 升序排列的原始数据源。
    private func samplingSourceMatches(_ source: [ChartPointModel]) -> Bool {
        samplingSourceCount == source.count
            && samplingSourceFirstIdentifier == source.first.map { ObjectIdentifier($0) }
            && samplingSourceLastIdentifier == source.last.map { ObjectIdentifier($0) }
    }

    /// 扩展窗口两侧的预取范围，尝试增量补点，不能复用时整段采样。最后更新缓存覆盖范围、基准宽度和数据源信息。
    /// - Parameters:
    ///   - source: 按 X 升序排列的原始数据源。
    ///   - window: 当前可视窗口的最小和最大数据 X 值。
    ///   - isPinching: 当前是否正在捏合，用于选择采样缓存的复用规则。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    private func rebuildSamplingCache(
        from source: [ChartPointModel],
        window: (min: CGFloat, max: CGFloat),
        isPinching: Bool,
        referencePointCount: Int
    ) {
        let visibleRange = window.max - window.min
        guard !source.isEmpty, visibleRange > 0 else {
            invalidate()
            return
        }

        let overscanDistance = visibleRange * samplingOverscanScreenCount
        let cacheRange = (window.min - overscanDistance)...(window.max + overscanDistance)

        if let extended = extendSamplingCache(
            to: cacheRange,
            from: source,
            window: window,
            isPinching: isPinching,
            referencePointCount: referencePointCount
        ) {
            sampledPointsCache = extended
        } else {
            let expandedData = points(in: cacheRange, from: source, referencePointCount: referencePointCount)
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
    /// - Parameters:
    ///   - data: 用于本次处理的图表数据点，按数据 X 值排序。
    ///   - range: 需要截取、保留或采样的 X 轴范围。
    ///   - visibleRange: 可视窗口的 X 轴跨度，单位与窗口端点一致。
    /// - Returns: 根据窗口覆盖屏数得到的目标采样点数。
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
    /// - Parameters:
    ///   - range: 需要截取、保留或采样的 X 轴范围。
    ///   - source: 按 X 升序排列的原始数据源。
    ///   - window: 当前可视窗口的最小和最大数据 X 值。
    ///   - isPinching: 当前是否正在捏合，用于选择采样缓存的复用规则。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    /// - Returns: 复用并合并后的有序采样点。无法增量更新时为 nil。
    private func extendSamplingCache(
        to range: ClosedRange<CGFloat>,
        from source: [ChartPointModel],
        window: (min: CGFloat, max: CGFloat),
        isPinching: Bool,
        referencePointCount: Int
    ) -> [ChartPointModel]? {
        let visibleRange = window.max - window.min
        let tolerance = max(visibleRange * 0.000001, 0.0001)
        guard !isPinching, !sampledPointsCache.isEmpty, samplingSourceMatches(source),
              abs(visibleRange - samplingBaseVisibleRange) <= tolerance,
              let oldMinX = samplingCacheMinX, let oldMaxX = samplingCacheMaxX else { return nil }

        let overlapMin = max(range.lowerBound, oldMinX)
        let overlapMax = min(range.upperBound, oldMaxX)
        guard overlapMin < overlapMax else { return nil }

        let overlap = retainedSampleIndices(
            in: overlapMin...overlapMax,
            from: sampledPointsCache,
            referencePointCount: referencePointCount
        )
        var merged = Array(sampledPointsCache[overlap])
        // 以重叠区端点作为新采样段的锚点，拼接时去掉重复的锚点。
        if range.lowerBound < oldMinX, let anchor = merged.first {
            let incomingRange = range.lowerBound...oldMinX
            let boundary = min(oldMinX, anchor.x)
            let incomingPoints = points(in: incomingRange, from: source, referencePointCount: referencePointCount)
            let incoming = Array(incomingPoints.prefix { $0.x < boundary })
            let budget = max(2, samplingBudget(for: incoming, in: incomingRange, visibleRange: visibleRange))
            let samples = resampleLTTB(data: incoming + [anchor], threshold: budget + 1)
            merged.insert(contentsOf: samples.dropLast(), at: 0)
        }
        if range.upperBound > oldMaxX, let anchor = merged.last {
            let incomingRange = oldMaxX...range.upperBound
            let boundary = max(oldMaxX, anchor.x)
            let incomingPoints = points(in: incomingRange, from: source, referencePointCount: referencePointCount)
            let incoming = Array(incomingPoints.drop { $0.x <= boundary })
            let budget = max(2, samplingBudget(for: incoming, in: incomingRange, visibleRange: visibleRange))
            let samples = resampleLTTB(data: [anchor] + incoming, threshold: budget + 1)
            merged.append(contentsOf: samples.dropFirst())
        }

        return compactSamplingOverscan(merged, window: window, referencePointCount: referencePointCount)
    }

    /// 返回目标范围连同曲线参考点在采样数组中的索引，边界处的所有同 X 点也保留。
    /// - Parameters:
    ///   - range: 需要截取、保留或采样的 X 轴范围。
    ///   - samples: 当前按 X 升序排列的缓存采样点。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    private func retainedSampleIndices(
        in range: ClosedRange<CGFloat>,
        from samples: [ChartPointModel],
        referencePointCount: Int
    ) -> Range<Int> {
        let references = pointIndices(in: range, from: samples, referencePointCount: referencePointCount)
        let first = lowerBoundIndex(for: range.lowerBound, in: samples)
        let end = upperBoundIndex(for: range.upperBound, in: samples)
        return min(first, references.lowerBound)..<max(end, references.upperBound)
    }

    /// 合并后的点数超出预算时，按两侧屏外点数量分配预算并重采样。窗口内的点和参考点全部保留，点数仍可能超标。
    /// - Parameters:
    ///   - samples: 当前按 X 升序排列的缓存采样点。
    ///   - window: 当前可视窗口的最小和最大数据 X 值。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    private func compactSamplingOverscan(
        _ samples: [ChartPointModel],
        window: (min: CGFloat, max: CGFloat),
        referencePointCount: Int
    ) -> [ChartPointModel] {
        let target = Int(ceil(CGFloat(samplingTargetPointCount) * (1 + samplingOverscanScreenCount * 2))) + 2
        guard samples.count > target else { return samples }

        let visible = retainedSampleIndices(
            in: window.min...window.max,
            from: samples,
            referencePointCount: referencePointCount
        )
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
    /// - Parameters:
    ///   - data: 用于本次处理的图表数据点，按数据 X 值排序。
    ///   - threshold: 采样期望保留的点数，首尾点和极值保护由方法内部处理。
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
    /// - Parameters:
    ///   - data: 用于本次处理的图表数据点，按数据 X 值排序。
    ///   - range: 当前采样桶在数据数组中的索引范围。
    /// - Returns: 采样桶内数据点的平均 X 和平均 Y。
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
    /// - Parameters:
    ///   - data: 用于本次处理的图表数据点，按数据 X 值排序。
    ///   - candidateRange: 当前采样桶在数据数组中的候选索引范围。
    ///   - previousIndex: 上一个已保留采样点在数据数组中的索引。
    ///   - averagePoint: 下一桶采样点的平均坐标，用作计算三角形面积的第三个顶点。
    /// - Returns: 面积最大的候选点在源数组中的索引。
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

    /// 从已排序数组取得窗口内的点及曲线边缘所需的参考点，并生成独立数组。
    /// - Parameters:
    ///   - range: 需要截取、保留或采样的 X 轴范围。
    ///   - points: 按 X 升序排列、用于本次计算的点集。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    private func points(
        in range: ClosedRange<CGFloat>,
        from points: [ChartPointModel],
        referencePointCount: Int
    ) -> [ChartPointModel] {
        Array(points[pointIndices(in: range, from: points, referencePointCount: referencePointCount)])
    }

    /// 二分定位两个窗口边界，按插值方式扩展参考点，返回源数组索引。无点时返回空范围。
    /// - Parameters:
    ///   - range: 需要截取、保留或采样的 X 轴范围。
    ///   - points: 按 X 升序排列、用于本次计算的点集。
    ///   - referencePointCount: 在可视范围两侧各保留的曲线参考点数量。
    private func pointIndices(
        in range: ClosedRange<CGFloat>,
        from points: [ChartPointModel],
        referencePointCount: Int
    ) -> Range<Int> {
        guard !points.isEmpty else { return 0..<0 }

        let extraReferenceCount = referencePointCount - 1
        let leftIndex = max(0, upperBoundIndex(for: range.lowerBound, in: points) - 1)
        let rightIndex = min(points.count - 1, lowerBoundIndex(for: range.upperBound, in: points))
        let startIndex = max(0, leftIndex - extraReferenceCount)
        let endIndex = min(points.count - 1, rightIndex + extraReferenceCount)
        return min(startIndex, endIndex)..<(endIndex + 1)
    }
}

/// 按 X 插入可选点。nil 或同一对象已存在时跳过，同 X 的不同对象仍可插入。
/// - Parameters:
///   - point: 待补入的原始点，nil 时不修改结果。
///   - result: 按 X 排序的采样结果数组，找到遗漏点时会原地插入。
func insertIfMissing(
    _ point: ChartPointModel?,
    into result: inout [ChartPointModel]
) {
    guard let point, !result.contains(where: { $0 === point }) else { return }
    let insertionIndex = lowerBoundIndex(for: point.x, in: result)
    result.insert(point, at: insertionIndex)
}

/// 在有序数组或指定索引区间内二分查找第一个 X 大于等于目标值的位置，无匹配时返回区间上界。
/// - Parameters:
///   - x: 用于在有序点集中查找的数据 X 值。
///   - points: 按 X 升序排列、用于本次计算的点集。
///   - indices: 在点数组中查找的半开索引区间。
/// - Returns: 第一个 X 大于或等于目标的索引，未找到时为搜索上界。
func lowerBoundIndex(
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
/// - Parameters:
///   - x: 用于在有序点集中查找的数据 X 值。
///   - points: 按 X 升序排列、用于本次计算的点集。
/// - Returns: 第一个 X 严格大于目标的索引，未找到时为数组 endIndex。
func upperBoundIndex(for x: CGFloat, in points: [ChartPointModel]) -> Int {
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
