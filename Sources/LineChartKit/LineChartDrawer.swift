//
//  LineChartDrawer.swift
//  ChartTest
//
//  Created by Carlo on 1/14/26.
//

import UIKit

class LineChartDrawer {
    private typealias SelectionText = (x: NSAttributedString, y: NSAttributedString)

    /// 气泡的绘制结果放在独立画布上，使它能越出图表边界。
    private var centerTooltipView: UIView?
    /// 记录上一帧的开关状态，区分单击切换与中线经过 Gap。
    private var wasCenterTooltipEnabled = false
    /// 只有本帧实际绘制了气泡，画布才应可见。
    private var didDrawCenterTooltip = false

    /// 本轮绘制使用的图表模型，由 draw 更新。各绘制步骤从这里取样式、坐标范围与处理好的数据。
    var chartModel = ChartModel()
    /// 当前绘制目标图层。bounds 提供坐标换算、裁剪和标签布局的尺寸。
    var layer = CALayer()

    /// 创建绘制器的视图，用于访问格式化代理和计算全宽日期刻度。视图持有绘制器，绘制器使用 unowned 避免循环引用。
    private unowned let chartView: LineChartView

    // MARK: - Lifecycle and Drawing Pipeline

    /// 绑定持有该绘制器的图表视图。传入的视图需要在绘制器使用期间保持有效。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    init(chartView: LineChartView) {
        self.chartView = chartView
    }
    /// 绘制一帧完整的图表。保存 layer 和 chartModel 供各步骤读取，ctx 由调用方提供并随本轮绘制传递。
    /// 绘制顺序为轴线、曲线、空白区、标签、参考线和选中点，后画的内容叠在前者上面。
    /// - Parameters:
    ///   - layer: 承载图表绘制结果的图层，其 bounds 用于坐标换算。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    ///   - chartModel: 本帧使用的图表数据和样式配置。
    func draw(
        layer: CALayer,
        ctx: CGContext,
        chartModel: ChartModel
    ) {
        self.chartModel = chartModel
        self.layer = layer
        drawAxis(ctx: ctx)
        let linePath = drawLine(ctx: ctx)
        if case .distance = chartModel.gapStyle, !chartModel.lineModel.emptyAreas.isEmpty {
            drawEmptyArea(ctx: ctx)
        }
        drawAxisLable(ctx: ctx)
        drawAxisMaxMinLable(ctx: ctx)
        drawAxisDataMaxMinLable(ctx: ctx)
        drawAxisDataAverageLabel(ctx: ctx)
        drawHVLine(ctx: ctx)
        drawSelection(on: linePath, ctx: ctx)
    }
}

// MARK: - Coordinate Axis Frame

extension LineChartDrawer {

    /// 根据模型绘制四条边缘轴线。全宽或全高开关只调整轴线的延伸范围，每条轴线独立应用颜色、线宽和虚线样式。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    func drawAxis(ctx: CGContext) {
        ctx.saveGState()
        switch chartModel.topAxisLineStyle {
        case .line(let width, let color):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            if chartModel.horizontalAxisFullFrame{
                ctx.move(to: CGPoint(x: 0, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: layer.bounds.width, y: chartModel.chartContentInsert.top))
                
            }else{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: chartModel.chartContentInsert.top))
            }
            ctx.strokePath()
        case .dashLine(let width, let color, let lengths):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineDash(phase: 0, lengths: lengths)
            if chartModel.horizontalAxisFullFrame{
                ctx.move(to: CGPoint(x: 0, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: layer.bounds.width, y: chartModel.chartContentInsert.top))
                
            }else{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: chartModel.chartContentInsert.top))
            }
            ctx.strokePath()
        case .none:
            break
        }
        ctx.restoreGState()
        ctx.saveGState()
        switch chartModel.bottomAxisLineStyle {
        case .line(let width, let color):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            if chartModel.horizontalAxisFullFrame{
                ctx.move(to: CGPoint(x: 0, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
                ctx.addLine(to: CGPoint(x: layer.bounds.width, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }else{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }
            ctx.strokePath()
        case .dashLine(let width, let color, let lengths):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineDash(phase: 0, lengths: lengths)
            if chartModel.horizontalAxisFullFrame{
                ctx.move(to: CGPoint(x: 0, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
                ctx.addLine(to: CGPoint(x: layer.bounds.width, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }else{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }
            ctx.strokePath()
        case .none:
            break
        }
        ctx.restoreGState()
        ctx.saveGState()
        switch chartModel.leftAxisLineStyle {
        case .line(let width, let color):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            if chartModel.verticalAxisFullFrame{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: 0))
                ctx.addLine(to: CGPoint(x: chartModel.chartContentInsert.left, y: layer.bounds.height))
            }else{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: chartModel.chartContentInsert.left, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }
            ctx.strokePath()
        case .dashLine(let width, let color, let lengths):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineDash(phase: 0, lengths: lengths)
            if chartModel.verticalAxisFullFrame{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: 0))
                ctx.addLine(to: CGPoint(x: chartModel.chartContentInsert.left, y: layer.bounds.height))
            }else{
                ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: chartModel.chartContentInsert.left, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }
            ctx.strokePath()
        case .none:
            break
        }
        ctx.restoreGState()
        ctx.saveGState()
        switch chartModel.rightAxisLineStyle {
        case .line(let width, let color):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            if chartModel.verticalAxisFullFrame{
                ctx.move(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: 0))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: layer.bounds.height))
            }else{
                ctx.move(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }
            ctx.strokePath()
        case .dashLine(let width, let color, let lengths):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineDash(phase: 0, lengths: lengths)
            if chartModel.verticalAxisFullFrame{
                ctx.move(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: 0))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: layer.bounds.height))
            }else{
                ctx.move(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: chartModel.chartContentInsert.top))
                ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: layer.bounds.height-chartModel.chartContentInsert.bottom))
            }
            ctx.strokePath()
        case .none:
            break
        }
        ctx.restoreGState()
        
    }
}

// MARK: - Curve Paths and Gaps

extension LineChartDrawer {

    /// 用同一套曲线几何绘制填充、阴影与描边，内容区和 Gap 参与裁剪。
    /// 色带为空时用默认线色。色带全为纯色时分带描边，否则以描边轮廓裁剪渐变。
    /// 返回同一条描边路径，供中线圆点求交。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    /// - Returns: 绘制使用的曲线路径，未生成可用曲线时为 nil。
    private func drawLine(ctx: CGContext) -> CGPath? {
        guard !chartModel.lineModel.pointsShouldDraw.isEmpty else { return nil }
        ctx.saveGState()
        defer { ctx.restoreGState() }
        let lineWidth = getLineWidth()

        let clipRect = chartContentRect.insetBy(dx: 0, dy: -lineWidth / 2)
        ctx.clip(to: clipRect)
        
        if case .distance = chartModel.gapStyle, !chartModel.lineModel.emptyAreas.isEmpty {
            ctx.addRect(clipRect)
            for point in chartModel.lineModel.emptyAreas{
                let point1 = ptPointFromPoint(point: .init(x: point.left, y: 0))
                let point2 = ptPointFromPoint(point: .init(x: point.right, y: 0))
                let gapRect:CGRect = .init(x: point1.x, y:chartModel.chartContentInsert.top-lineWidth*0.5, width: point2.x-point1.x, height: layer.bounds.height-chartModel.chartContentInsert.top-chartModel.chartContentInsert.bottom+lineWidth)
                ctx.addRect(gapRect)
            }
            // 用奇偶规则从绘图区扣除 Gap，避免背景、阴影和描边跨过空白。
            ctx.clip(using: .evenOdd)
        }

        let paths = makeLineAndAreaPaths()

        if let areaPath = paths.areaPath,
           let verticalBGColorRnages = chartModel.verticalBGColorRnages,
           !verticalBGColorRnages.isEmpty {
            drawLineBottomGradient(
                ctx: ctx,
                areaPath: areaPath,
                colorRanges: verticalBGColorRnages
            )
        }

        if let shadow = chartModel.lineModel.dataLineShadow {
            drawDataLineShadow(
                ctx: ctx,
                path: paths.linePath,
                lineWidth: lineWidth,
                shadow: shadow
            )
        }

        ctx.setLineWidth(lineWidth)
        let lineColor: UIColor
        switch chartModel.lineModel.datalineStyle {
        case .straight(_, let color):
            lineColor = color
        case .bezier(_, let color), .monotoneCubic(_, let color), .catmullRom(_, let color):
            lineColor = color
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
        }

        let colorRanges = chartModel.verticalColorRnages
        // 未配置分色时，整条曲线使用 datalineStyle 的颜色。
        if colorRanges.isEmpty {
            ctx.setStrokeColor(lineColor.cgColor)
            ctx.addPath(paths.linePath)
            ctx.strokePath()
            return paths.linePath
        }

        let solidColors = colorRanges.allSatisfy { $0.topColor.cgColor == $0.bottomColor.cgColor }
        // 有渐变色带时，将描边轮廓作为蒙版，限制渐变只画在线条内部。
        if !solidColors {
            ctx.addPath(paths.linePath)
            ctx.replacePathWithStrokedPath()
            ctx.clip()
        }

        for (index, range) in colorRanges.enumerated() {
            let top = ptPointFromPoint(point: CGPoint(x: 0, y: range.top)).y
            let bottom = ptPointFromPoint(point: CGPoint(x: 0, y: range.bottom)).y
            let topY = index == 0 ? top - lineWidth * 0.5 : top
            let bottomY = index == colorRanges.count - 1 ? bottom + lineWidth : bottom
            if solidColors {
                // 纯色区间直接描边，避免将密集曲线展开成裁剪蒙版。
                let band = CGRect(
                    x: clipRect.minX,
                    y: min(topY, bottomY),
                    width: clipRect.width,
                    height: abs(bottomY - topY)
                ).intersection(clipRect)
                guard !band.isEmpty else { continue }
                ctx.saveGState()
                ctx.clip(to: band)
                ctx.setStrokeColor(range.topColor.cgColor)
                ctx.addPath(paths.linePath)
                ctx.strokePath()
                ctx.restoreGState()
            } else {
                let colors = [range.topColor.cgColor, range.bottomColor.cgColor]
                let gradient = CGGradient(
                    colorsSpace: CGColorSpaceCreateDeviceRGB(),
                    colors: colors as CFArray,
                    locations: [0, 1]
                )!
                ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: topY), end: CGPoint(x: 0, y: bottomY), options: [])
            }
        }
        return paths.linePath
    }

    /// 沿曲线路径单独描画阴影，避免后续渐变描边的裁剪遮掉阴影。lineWidth 以点为单位，方法结束时恢复图形状态。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    ///   - path: 要描边的曲线路径。
    ///   - lineWidth: 描边线宽，单位为点。
    ///   - shadow: 曲线阴影的颜色、偏移和模糊配置。
    private func drawDataLineShadow(
        ctx: CGContext,
        path: CGPath,
        lineWidth: CGFloat,
        shadow: DataLineShadow
    ) {
        ctx.saveGState()
        ctx.setLineWidth(lineWidth)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.setStrokeColor(shadow.color.cgColor)
        ctx.setShadow(offset: shadow.offset, blur: shadow.blur, color: shadow.color.cgColor)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// 按 Gap 将绘制点分段，将数据坐标转换为屏幕点，并同时生成描边路径和下方面积路径。没有可闭合的段时，areaPath 为 nil。
    private func makeLineAndAreaPaths() -> (linePath: CGPath, areaPath: CGPath?) {
        let data = chartModel.lineModel.pointsShouldDraw
        let segments: [[ChartPointModel]]
        switch chartModel.gapStyle {
        case .none:
            segments = [data]
        case .distance:
            segments = continuousDataSegments(data)
        }
        let linePath = CGMutablePath()
        let areaPath = CGMutablePath()
        let bottomY = layer.bounds.height - chartModel.chartContentInsert.bottom
        var hasAreaPath = false

        for segment in segments {
            let points = segment.map {
                ptPointFromPoint(point: .init(x: $0.x, y: $0.y))
            }
            hasAreaPath = appendDataSegment(
                points,
                linePath: linePath,
                areaPath: areaPath,
                bottomY: bottomY
            ) || hasAreaPath
        }

        return (linePath, hasAreaPath ? areaPath : nil)
    }

    /// 将一段连续的屏幕坐标追加到描边和面积路径。首尾连至 bottomY 形成下方填充区域。空段或单点段不形成面积并返回 false。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    ///   - linePath: 原地追加线段的描边路径。
    ///   - areaPath: 原地追加同一线段的填充轮廓路径。
    ///   - bottomY: 图表内容区底边在绘图坐标中的 Y 值。
    /// - Returns: 是否向填充路径加入了可闭合的区域。
    @discardableResult
    private func appendDataSegment(
        _ points: [CGPoint],
        linePath: CGMutablePath,
        areaPath: CGMutablePath,
        bottomY: CGFloat
    ) -> Bool {
        guard let firstPoint = points.first else { return false }
        linePath.move(to: firstPoint)
        guard points.count > 1, let lastPoint = points.last else { return false }

        areaPath.move(to: CGPoint(x: firstPoint.x, y: bottomY))
        areaPath.addLine(to: firstPoint)
        appendStyledPath(points, linePath: linePath, areaPath: areaPath)
        areaPath.addLine(to: CGPoint(x: lastPoint.x, y: bottomY))
        areaPath.closeSubpath()
        return true
    }

    /// 根据曲线样式选择直线、普通贝塞尔、单调三次或 Catmull–Rom 算法，并将结果同时追加至两条路径。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    ///   - linePath: 原地追加线段的描边路径。
    ///   - areaPath: 原地追加同一线段的填充轮廓路径。
    private func appendStyledPath(
        _ points: [CGPoint],
        linePath: CGMutablePath,
        areaPath: CGMutablePath
    ) {
        switch chartModel.lineModel.datalineStyle {
        case .straight:
            appendStraightPath(points, linePath: linePath, areaPath: areaPath)
        case .bezier:
            appendBezierPath(points, linePath: linePath, areaPath: areaPath)
        case .monotoneCubic:
            appendControlledPath(
                points,
                controls: monotoneCubicControlPoints(points),
                linePath: linePath,
                areaPath: areaPath
            )
        case .catmullRom:
            appendControlledPath(
                points,
                controls: catmullRomControlPoints(points),
                linePath: linePath,
                areaPath: areaPath
            )
        }
    }

    /// 从已经设定的路径起点开始，用直线连接其余屏幕点，并同步更新描边与面积路径。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    ///   - linePath: 原地追加线段的描边路径。
    ///   - areaPath: 原地追加同一线段的填充轮廓路径。
    private func appendStraightPath(
        _ points: [CGPoint],
        linePath: CGMutablePath,
        areaPath: CGMutablePath
    ) {
        for point in points.dropFirst() {
            linePath.addLine(to: point)
            areaPath.addLine(to: point)
        }
    }

    /// 为每对相邻屏幕点计算三次贝塞尔控制点。两控制点位于水平中点，Y 值分别取自各自端点。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    ///   - linePath: 原地追加线段的描边路径。
    ///   - areaPath: 原地追加同一线段的填充轮廓路径。
    private func appendBezierPath(
        _ points: [CGPoint],
        linePath: CGMutablePath,
        areaPath: CGMutablePath
    ) {
        for index in 1..<points.count {
            let startPoint = points[index - 1]
            let endPoint = points[index]
            let control1 = CGPoint(
                x: startPoint.x + (endPoint.x - startPoint.x) * 0.5,
                y: startPoint.y
            )
            let control2 = CGPoint(
                x: endPoint.x - (endPoint.x - startPoint.x) * 0.5,
                y: endPoint.y
            )
            appendCurveOrLine(
                from: startPoint,
                to: endPoint,
                control1: control1,
                control2: control2,
                linePath: linePath,
                areaPath: areaPath
            )
        }
    }

    /// 用 controls 中每对控制点连接相邻屏幕点。controls 的第 i 项用于 points[i] 到 points[i + 1]。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    ///   - controls: 每两个相邻点之间的一对贝塞尔控制点，依次对应各线段。
    ///   - linePath: 原地追加线段的描边路径。
    ///   - areaPath: 原地追加同一线段的填充轮廓路径。
    private func appendControlledPath(
        _ points: [CGPoint],
        controls: [(control1: CGPoint, control2: CGPoint)],
        linePath: CGMutablePath,
        areaPath: CGMutablePath
    ) {
        for index in controls.indices {
            appendCurveOrLine(
                from: points[index],
                to: points[index + 1],
                control1: controls[index].control1,
                control2: controls[index].control2,
                linePath: linePath,
                areaPath: areaPath
            )
        }
    }
    
    /// 扣除模型配置的内边距后得到的绘图区。
    private var chartContentRect: CGRect {
        let insets = chartModel.chartContentInsert
        return CGRect(
            x: insets.left,
            y: insets.top,
            width: layer.bounds.width - insets.left - insets.right,
            height: layer.bounds.height - insets.top - insets.bottom
        )
    }

    /// 同步向描边与填充路径追加一个线段。水平距离小于阈值时追加直线，否则使用指定控制点添加三次贝塞尔段。
    /// - Parameters:
    ///   - startPoint: 线段起点的屏幕坐标。
    ///   - endPoint: 线段终点的屏幕坐标。
    ///   - control1: 三次贝塞尔曲线靠近起点的控制点。
    ///   - control2: 三次贝塞尔曲线靠近终点的控制点。
    ///   - linePath: 原地追加线段的描边路径。
    ///   - areaPath: 原地追加同一线段的填充轮廓路径。
    private func appendCurveOrLine(
        from startPoint: CGPoint,
        to endPoint: CGPoint,
        control1: CGPoint,
        control2: CGPoint,
        linePath: CGMutablePath,
        areaPath: CGMutablePath
    ) {
        guard !shouldFallbackToStraightLine(from: startPoint, to: endPoint) else {
            linePath.addLine(to: endPoint)
            areaPath.addLine(to: endPoint)
            return
        }
        linePath.addCurve(to: endPoint, control1: control1, control2: control2)
        areaPath.addCurve(to: endPoint, control1: control1, control2: control2)
    }

    /// 检查屏幕 X 方向的绝对距离是否严格小于 bezierToLineMinDistance。阈值小于等于零时关闭直线退化。
    /// - Parameters:
    ///   - start: 线段起点的屏幕坐标。
    ///   - end: 线段终点的屏幕坐标。
    /// - Returns: 相邻屏幕点的水平距离低于阈值时为 true。
    private func shouldFallbackToStraightLine(from start: CGPoint, to end: CGPoint) -> Bool {
        let minimumDistance = chartModel.bezierToLineMinDistance
        return minimumDistance > 0 && abs(end.x - start.x) < minimumDistance
    }

    /// 从按 X 排列的屏幕点计算单调三次 Hermite 插值对应的贝塞尔控制点，避免曲线越过相邻端点的 Y 值范围。少于两点时返回空数组。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    /// - Returns: 相邻屏幕点之间各段的两枚控制点，顺序与原点序列一致。
    private func monotoneCubicControlPoints(
        _ points: [CGPoint]
    ) -> [(control1: CGPoint, control2: CGPoint)] {
        guard points.count > 1 else { return [] }

        let minimumDistance: CGFloat = 0.0001
        var intervals = [CGFloat](repeating: 0, count: points.count - 1)
        var slopes = [CGFloat](repeating: 0, count: points.count - 1)

        for index in intervals.indices {
            let distanceX = points[index + 1].x - points[index].x
            intervals[index] = distanceX
            if distanceX > minimumDistance {
                slopes[index] = (points[index + 1].y - points[index].y) / distanceX
            }
        }

        var tangents = [CGFloat](repeating: 0, count: points.count)
        tangents[0] = slopes[0]
        tangents[points.count - 1] = slopes[slopes.count - 1]

        updateInteriorTangents(
            &tangents,
            intervals: intervals,
            slopes: slopes,
            minimumDistance: minimumDistance
        )

        return intervals.indices.map { index in
            let distanceX = intervals[index]
            let controlDistance = distanceX / 3
            return (
                control1: CGPoint(
                    x: points[index].x + controlDistance,
                    y: points[index].y + tangents[index] * controlDistance
                ),
                control2: CGPoint(
                    x: points[index + 1].x - controlDistance,
                    y: points[index + 1].y - tangents[index + 1] * controlDistance
                )
            )
        }
    }

    /// 原地更新内部控制切线。两侧斜率异号或任一为零时将切线归零。
    /// 其余用相邻区间长度作为权重求调和平均，计算权重时对区间长度设下限。
    /// - Parameters:
    ///   - tangents: 各数据点的切线值，内部点的值由方法原地更新。
    ///   - intervals: 相邻点的屏幕 X 距离，一项对应一段。
    ///   - slopes: 相邻线段的斜率，与 intervals 按索引对应。
    ///   - minimumDistance: 计算切线权重使用的区间长度下限，避免过小的分母。
    private func updateInteriorTangents(
        _ tangents: inout [CGFloat],
        intervals: [CGFloat],
        slopes: [CGFloat],
        minimumDistance: CGFloat
    ) {
        guard tangents.count > 2 else { return }
        for index in 1..<(tangents.count - 1) {
            let previousSlope = slopes[index - 1]
            let nextSlope = slopes[index]
            guard previousSlope * nextSlope > 0 else {
                tangents[index] = 0
                continue
            }

            let previousInterval = max(intervals[index - 1], minimumDistance)
            let nextInterval = max(intervals[index], minimumDistance)
            let firstWeight = 2 * nextInterval + previousInterval
            let secondWeight = nextInterval + 2 * previousInterval
            tangents[index] = (firstWeight + secondWeight)
                / (firstWeight / previousSlope + secondWeight / nextSlope)
        }
    }

    /// 将向心 Catmull–Rom 插值转换为每段的一对三次贝塞尔控制点。曲线首尾分别用线性外推的邻点补齐。
    /// - Parameters:
    ///   - points: 曲线段内按 X 排列的屏幕点，顺序与实际绘制方向一致。
    /// - Returns: 相邻屏幕点之间各段的两枚控制点，顺序与原点序列一致。
    private func catmullRomControlPoints(
        _ points: [CGPoint]
    ) -> [(control1: CGPoint, control2: CGPoint)] {
        guard points.count > 1 else { return [] }

        var controls: [(control1: CGPoint, control2: CGPoint)] = []
        controls.reserveCapacity(points.count - 1)

        for index in 0..<(points.count - 1) {
            let point1 = points[index]
            let point2 = points[index + 1]
            let point0 = index > 0
                ? points[index - 1]
                : CGPoint(x: point1.x * 2 - point2.x, y: point1.y * 2 - point2.y)
            let point3 = index + 2 < points.count
                ? points[index + 2]
                : CGPoint(x: point2.x * 2 - point1.x, y: point2.y * 2 - point1.y)

            let time0: CGFloat = 0
            let time1 = time0 + catmullRomParameterDistance(from: point0, to: point1)
            let time2 = time1 + catmullRomParameterDistance(from: point1, to: point2)
            let time3 = time2 + catmullRomParameterDistance(from: point2, to: point3)
            let segmentDuration = time2 - time1

            let firstTangent = catmullRomTangent(
                previous: point0,
                current: point1,
                next: point2,
                previousTime: time0,
                currentTime: time1,
                nextTime: time2
            )
            let secondTangent = catmullRomTangent(
                previous: point1,
                current: point2,
                next: point3,
                previousTime: time1,
                currentTime: time2,
                nextTime: time3
            )
            let tangent1 = CGPoint(
                x: firstTangent.x * segmentDuration,
                y: firstTangent.y * segmentDuration
            )
            let tangent2 = CGPoint(
                x: secondTangent.x * segmentDuration,
                y: secondTangent.y * segmentDuration
            )

            let minimumX = min(point1.x, point2.x)
            let maximumX = max(point1.x, point2.x)
            let control1 = CGPoint(
                x: min(maximumX, max(minimumX, point1.x + tangent1.x / 3)),
                y: point1.y + tangent1.y / 3
            )
            let control2 = CGPoint(
                x: min(maximumX, max(minimumX, point2.x - tangent2.x / 3)),
                y: point2.y - tangent2.y / 3
            )
            controls.append((control1: control1, control2: control2))
        }

        return controls
    }

    /// 根据相邻三点及其递增的曲线参数计算当前点的切线向量。时间参数为插值参数，与数据的时间戳无关。
    /// - Parameters:
    ///   - previous: 上一个插值点的屏幕坐标。
    ///   - current: 当前插值点的屏幕坐标。
    ///   - next: 下一个插值点的屏幕坐标。
    ///   - previousTime: 上一个点的向心插值参数。
    ///   - currentTime: 当前点的向心插值参数。
    ///   - nextTime: 下一个点的向心插值参数。
    /// - Returns: 当前点的切线向量，分量对应屏幕 X、Y 方向。
    private func catmullRomTangent(
        previous: CGPoint,
        current: CGPoint,
        next: CGPoint,
        previousTime: CGFloat,
        currentTime: CGFloat,
        nextTime: CGFloat
    ) -> CGPoint {
        let previousDuration = currentTime - previousTime
        let nextDuration = nextTime - currentTime
        let totalDuration = nextTime - previousTime

        let previousX = (current.x - previous.x) / previousDuration
        let previousY = (current.y - previous.y) / previousDuration
        let totalX = (next.x - previous.x) / totalDuration
        let totalY = (next.y - previous.y) / totalDuration
        let nextX = (next.x - current.x) / nextDuration
        let nextY = (next.y - current.y) / nextDuration

        return CGPoint(
            x: previousX - totalX + nextX,
            y: previousY - totalY + nextY
        )
    }

    /// 用屏幕欧氏距离的平方根计算向心 Catmull–Rom 的参数间隔。设最小值 0.0001，避免重合点造成零分母。
    /// - Parameters:
    ///   - start: 线段起点的屏幕坐标。
    ///   - end: 线段终点的屏幕坐标。
    private func catmullRomParameterDistance(from start: CGPoint, to end: CGPoint) -> CGFloat {
        let distance = hypot(end.x - start.x, end.y - start.y)
        return max(sqrt(distance), 0.0001)
    }

    /// 用 areaPath 裁剪上下渐变，将各色带的 Y 边界换算成屏幕位置。色带之外不延伸颜色，绘制完成后恢复上下文。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    ///   - areaPath: 曲线下方填充区域的路径，使用绘图坐标。
    ///   - colorRanges: 按数据 Y 区间配置的填充色带。
    private func drawLineBottomGradient(
        ctx: CGContext,
        areaPath: CGPath,
        colorRanges: [VerticalColorRange]
    ) {
        ctx.saveGState()
        ctx.addPath(areaPath)
        ctx.clip()

        for verticalBGColorRnage in colorRanges {
            let topPt = ptPointFromPoint(point: .init(x: 0, y: verticalBGColorRnage.top))
            let bottomPt = ptPointFromPoint(point: .init(x: 0, y: verticalBGColorRnage.bottom))
            let colors = [
                verticalBGColorRnage.topColor.cgColor,
                verticalBGColorRnage.bottomColor.cgColor
            ]

            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors as CFArray,
                locations: [0, 1]
            ) else { continue }

            ctx.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: topPt.y),
                end: CGPoint(x: 0, y: bottomPt.y),
                options: []
            )
        }

        ctx.restoreGState()
    }

    /// 逐个读取绘制点，在 Gap 标记处分段。结果省略 Gap 标记与空分段，保持其他点的原顺序。
    /// - Parameters:
    ///   - data: 用于本次处理的图表数据点，按数据 X 值排序。
    private func continuousDataSegments(_ data: [ChartPointModel]) -> [[ChartPointModel]] {
        var segments: [[ChartPointModel]] = []
        var current: [ChartPointModel] = []

        for item in data {
            guard item.dataType == .gap else {
                current.append(item)
                continue
            }
            guard !current.isEmpty else { continue }
            segments.append(current)
            current.removeAll()
        }

        if !current.isEmpty {
            segments.append(current)
        }

        return segments
    }
    
    /// 返回配置的曲线线宽，单位为点。绘制曲线、裁剪和高亮时可据此定位。
    func getLineWidth()->CGFloat{
        var lineWidth:CGFloat = 1
        switch chartModel.lineModel.datalineStyle{
        case .straight(let width, _):
          lineWidth = width
        case .bezier(let width, _),
             .monotoneCubic(let width, _),
             .catmullRom(let width, _):
            lineWidth = width
        }
        return lineWidth
    }
    
    /// 在可见 Gap 内画斜线底纹，区间两端按绘图区边界截取。截取后的宽度超过 10 点时加上纵排 GAP 文字。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    func drawEmptyArea(ctx: CGContext) {
        ctx.saveGState()

        let clipRect = chartContentRect
        let left = clipRect.origin.x
        let right = left + clipRect.size.width
        ctx.clip(to: clipRect)
        for point in chartModel.lineModel.emptyAreas{
            var point1 = ptPointFromPoint(point: .init(x: point.left, y: 0))
            if point1.x < left {
                point1.x = left
            }
            var point2 = ptPointFromPoint(point: .init(x: point.right, y: 0))
            if point2.x > right {
                point2.x = right
            }
            let gapRect = CGRect(
                x: point1.x,
                y: clipRect.origin.y,
                width: point2.x - point1.x,
                height: clipRect.size.height
            )
            
            drawDiagonalLines(in: ctx, rect: gapRect, spacing: 10)
            UIGraphicsPushContext(ctx)
            if gapRect.width>10{
                drawText(NSAttributedString.init(string: "G\nA\nP",attributes: [.foregroundColor:UIColor(red: 153/255.0, green: 153/255.0, blue: 153/255.0, alpha: 1.0),.font:UIFont.systemFont(ofSize: 13)]), point: .init(x: gapRect.minX+gapRect.width*0.5, y: gapRect.minY+gapRect.height*0.5), anchor: .center)
            }
            UIGraphicsPopContext()
        }
        
        ctx.restoreGState()
        
    }
    
    /// 以 spacing 为屏幕 Y 方向的步长，把贯穿 rect 宽度的 45 度斜线合并成一次描边。调用方负责将绘制限制在内容区内。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    ///   - rect: 限制斜线绘制范围的矩形，使用图层本地坐标。
    ///   - spacing: 相邻斜线在绘图坐标中的间隔，单位为点。
    private func drawDiagonalLines(in ctx: CGContext, rect: CGRect, spacing: CGFloat) {
        ctx.setLineWidth(1)
        ctx.setStrokeColor(UIColor(red: 234/255.0, green: 234/255.0, blue: 234/255.0, alpha: 1.0).cgColor)
        var y = rect.minY - rect.width
        while y <= rect.maxY {
            ctx.move(to: CGPoint(x: rect.origin.x, y: y))
            ctx.addLine(to: CGPoint(x: rect.origin.x + rect.width, y: y + rect.width))
            y += spacing
        }
        ctx.strokePath()
        
    }
}

// MARK: - Axis Reference Lines

extension LineChartDrawer {

    /// 在内容区绘制垂直参考线和中线，底轴下方另外绘制中线标记。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    func drawHVLine(ctx: CGContext) {
        for horizontalLine in chartModel.horizontalLines {
            drawHorizontalLine(horizontalLine, ctx: ctx)
        }

        ctx.saveGState()
        let clipRect = chartContentRect
        ctx.clip(to: clipRect)
        for verticalLine in chartModel.verticalLines {
            drawVerticalLine(verticalLine, ctx: ctx)
        }
        ctx.restoreGState()
        drawCenterCrossLine(in: clipRect, ctx: ctx)
    }

    /// 在内容区中央绘制垂直中线，圆角三角形的顶部贴在底轴下沿。
    /// - Parameters:
    ///   - contentRect: 绘图区在图层本地坐标中的矩形。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawCenterCrossLine(in contentRect: CGRect, ctx: CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        guard contentRect.width > 0, contentRect.height > 0,
              let color = configureLineStyle(chartModel.xAxisCenterCrossLineStyle, ctx: ctx) else { return }

        let centerX = contentRect.midX
        let desiredRadius = lineWidth(for: chartModel.xAxisCenterCrossLineStyle) * 0.5
        ctx.saveGState()
        ctx.clip(to: contentRect)
        ctx.move(to: CGPoint(x: centerX, y: contentRect.minY))
        ctx.addLine(to: CGPoint(x: centerX, y: contentRect.maxY))
        ctx.strokePath()
        ctx.restoreGState()

        let axisBottom = contentRect.maxY + lineWidth(for: chartModel.bottomAxisLineStyle) * 0.5
        let availableHeight = layer.bounds.height - axisBottom
        guard availableHeight > 0 else { return }

        // 圆角最大为等边三角形的内切圆半径，高度不足时按可用空间缩小。
        let heightRatio = CGFloat(3).squareRoot()
        let maxHeight = min(availableHeight + desiredRadius, availableHeight * 1.5)
        let halfWidth = min(5, contentRect.width * 0.5, contentRect.height / heightRatio, maxHeight / heightRatio)
        let height = halfWidth * heightRatio
        let radius = min(desiredRadius, height / 3)
        // 60° 顶角圆角的最高点比尖角低一个半径。
        let tip = CGPoint(x: centerX, y: axisBottom - radius)
        let bottom = tip.y + height
        let left = CGPoint(x: centerX - halfWidth, y: bottom)
        let right = CGPoint(x: centerX + halfWidth, y: bottom)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: centerX, y: bottom))
        if radius > 0 {
            path.addArc(tangent1End: left, tangent2End: tip, radius: radius)
            path.addArc(tangent1End: tip, tangent2End: right, radius: radius)
            path.addArc(tangent1End: right, tangent2End: left, radius: radius)
        } else {
            path.addLine(to: left)
            path.addLine(to: tip)
            path.addLine(to: right)
        }
        path.closeSubpath()
        ctx.setFillColor(color.cgColor)
        ctx.addPath(path)
        ctx.fillPath()
    }

    /// 取轴线或参考线的线宽。隐藏的线没有描边宽度。
    /// - Parameters:
    ///   - style: 包含实线、虚线或隐藏类型的线条样式。
    /// - Returns: 线宽，单位为点。隐藏样式的线宽为 0。
    private func lineWidth(for style: LineStyle) -> CGFloat {
        switch style {
        case .line(let width, _), .dashLine(let width, _, _): return width
        case .none: return 0
        }
    }

    /// 将水平参考线的 Y 值换算为屏幕坐标，绘制线条；线条样式可见时再按配置处理标签。
    /// - Parameters:
    ///   - line: 水平参考线配置，包含数据 Y 值及线条和标签样式。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawHorizontalLine(_ line: HorizontalLine, ctx: CGContext) {
        let point = ptPointFromPoint(point: .init(x: 0, y: line.y))
        guard drawHorizontalLineStroke(line, y: point.y, ctx: ctx) else { return }
        drawHorizontalLineLabel(line, point: point, ctx: ctx)
    }

    /// 在屏幕 Y 上从绘图区左边缘描至右边缘。线型为 .none 时返回 false，调用方据此跳过标签。
    /// - Parameters:
    ///   - line: 水平参考线配置，包含数据 Y 值及线条和标签样式。
    ///   - y: 绘图坐标中的 Y 值，单位为点。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    /// - Returns: 实际画出参考线时为 true。
    @discardableResult
    private func drawHorizontalLineStroke(_ line: HorizontalLine, y: CGFloat, ctx: CGContext) -> Bool {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        guard configureLineStyle(line.lineStyle, ctx: ctx) != nil else { return false }
        ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: y))
        ctx.addLine(to: CGPoint(x: layer.bounds.width - chartModel.chartContentInsert.right, y: y))
        ctx.strokePath()
        return true
    }

    /// 参考线 Y 位置落在内容区内时，按 .left 或 .right 样式选择标签的锚点、字体、颜色和偏移。
    /// - Parameters:
    ///   - line: 水平参考线配置，包含数据 Y 值及线条和标签样式。
    ///   - point: 用于本次处理的屏幕坐标。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawHorizontalLineLabel(
        _ line: HorizontalLine,
        point: CGPoint,
        ctx: CGContext
    ) {
        let contentBottom = layer.bounds.height - chartModel.chartContentInsert.bottom
        guard point.y >= chartModel.chartContentInsert.top, point.y <= contentBottom else { return }

        switch line.lableStyle {
        case .left(let color, let font, let offset, let padding, let backgroundColor, let radius):
            drawHorizontalLineLabel(
                line,
                x: chartModel.chartContentInsert.left + offset,
                anchor: .maxxcentery,
                color: color,
                font: font, padding: padding, backgroundColor: backgroundColor, radius: radius,
                ctx: ctx
            )
        case .right(let color, let font, let offset, let padding, let backgroundColor, let radius):
            drawHorizontalLineLabel(
                line,
                x: layer.bounds.width - chartModel.chartContentInsert.right + offset,
                anchor: .minxcentery,
                color: color,
                font: font, padding: padding, backgroundColor: backgroundColor, radius: radius,
                ctx: ctx
            )
        default:
            return
        }
    }

    /// 生成并绘制单个水平参考线标签。传入 x 和 anchor 决定横向位置，纵向位置采用首尾参考线的避让结果。
    /// - Parameters:
    ///   - line: 水平参考线配置，包含数据 Y 值及线条和标签样式。
    ///   - x: 绘图坐标中的 X 值，单位为点。
    ///   - anchor: 文字或文字背景相对锚点的对齐方式。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    ///   - padding: 标签的四边内边距。
    ///   - backgroundColor: 标签的背景填充色。
    ///   - radius: 标签的背景圆角半径。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawHorizontalLineLabel(
        _ line: HorizontalLine,
        x: CGFloat,
        anchor: TextDrawAnchor,
        color: UIColor,
        font: UIFont,
        padding: UIEdgeInsets,
        backgroundColor: UIColor?,
        radius: CGFloat,
        ctx: CGContext
    ) {
        let positions = horizontalLinesMaxMinDrawY(distance: 4)
        let y = line.y == chartModel.horizontalLines.map(\.y).min() ? positions.0 : positions.1
        let text = horizontalLineAttributedText(line, color: color, font: font)
        UIGraphicsPushContext(ctx)
        _ = drawText(
            text,
            point: CGPoint(x: x, y: y),
            anchor: anchor,
            backgroundColor: backgroundColor,
            cornerRadius: radius,
            padding: padding
        )
        UIGraphicsPopContext()
    }

    /// 在垂直参考线对应的屏幕 X 位置画线，范围从内容区顶到底，外层上下文负责裁剪。
    /// - Parameters:
    ///   - line: 垂直参考线配置，包含数据 X 值及线型。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawVerticalLine(_ line: VerticalLine, ctx: CGContext) {
        guard configureLineStyle(line.lineStyle, ctx: ctx) != nil else { return }
        let x = ptPointFromPoint(point: .init(x: line.x, y: 0)).x
        ctx.move(to: CGPoint(x: x, y: chartModel.chartContentInsert.top))
        ctx.addLine(to: CGPoint(x: x, y: layer.bounds.height - chartModel.chartContentInsert.bottom))
        ctx.strokePath()
    }

    /// 将实线或虚线的线宽、颜色和线型写入 CGContext，并返回供后续绘制使用的颜色。.none 返回 nil。
    /// - Parameters:
    ///   - style: 包含实线、虚线或隐藏类型的线条样式。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    /// - Returns: 用于描边的颜色。样式隐藏时返回 nil。
    private func configureLineStyle(_ style: LineStyle, ctx: CGContext) -> UIColor? {
        switch style {
        case .line(let width, let color):
            ctx.setLineWidth(width)
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineDash(phase: 0, lengths: [])
            return color
        case .dashLine(let width, let color, let lengths):
            ctx.setLineWidth(width)
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineDash(phase: 0, lengths: lengths)
            return color
        case .none:
            return nil
        }
    }
}

// MARK: - Tooltip Selection

extension LineChartDrawer {

    /// 中线模式在曲线路径交点画圆。普通模式从绘制列表取高亮点，按配置显示圆点和详情。
    /// - Parameters:
    ///   - linePath: 本帧实际绘制的曲线路径，nil 时无法查找中线交点。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawSelection(on linePath: CGPath?, ctx: CGContext) {
        didDrawCenterTooltip = false
        defer { updateCenterTooltipVisibility() }
        if chartModel.hasCenterCrossLine {
            guard let linePath else { return }
            drawCenterIntersection(on: linePath, ctx: ctx)
            return
        }

        guard let item = chartModel.markedPointToDraw else { return }
        let point = ptPointFromPoint(point: CGPoint(x: item.x, y: item.y))
        guard isInsideChartContent(point) else { return }
        drawSelectedPoint(item, at: point, dataX: item.x, dataY: item.y, style: item.style, ctx: ctx)
    }

    /// 在实际曲线交点绘制圆点，并读取用户打开的详情。Gap 内隐藏圆点和气泡。
    /// - Parameters:
    ///   - linePath: 折线描边路径，使用图层本地坐标。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawCenterIntersection(on linePath: CGPath, ctx: CGContext) {
        let rect = chartContentRect
        guard rect.size.width > 0, rect.size.height > 0 else { return }

        let centerX = chartModel.dataX(atHorizontalFraction: 0.5)
        if case .distance = chartModel.gapStyle,
           chartModel.lineModel.emptyAreas.contains(where: { $0.left < centerX && centerX < $0.right }) {
            return
        }

        guard let y = linePath.intersectionY(atX: rect.midX, within: rect.minY...rect.maxY) else { return }
        let dataY = selectionDataY(at: y, in: rect)
        let item = chartModel.markedPointToDraw
        drawSelectedPoint(
            item, at: CGPoint(x: rect.midX, y: y), dataX: centerX, dataY: dataY,
            style: item?.style ?? .selectionLittleCircle, ctx: ctx
        )
    }

    /// 将交点反算为数据值，仅修正坐标变换产生的机器舍入误差。
    /// - Parameters:
    ///   - y: 交点在图层本地坐标中的 Y 值，单位为点。
    ///   - rect: 本帧绘图区，要求高度大于零。
    /// - Returns: 对齐到数值误差范围内最近模型边界的数据值；不修改色带的开闭规则。
    private func selectionDataY(at y: CGFloat, in rect: CGRect) -> Double {
        let minY = Double(chartModel.minY)
        let maxY = Double(chartModel.maxY)
        let span = maxY - minY
        let value = minY + Double((rect.maxY - y) / rect.height) * span
        guard value.isFinite, span.isFinite else { return value }

        // 容差由数据尺度和机器精度决定，与像素吸附距离及显示小数位无关。
        let scale = max(abs(minY), abs(maxY), abs(span))
        let tolerance = scale * Double.ulpOfOne * 8
        var result = value
        var nearestDistance = Double.infinity
        func consider(_ boundary: Double) {
            let distance = abs(value - boundary)
            if boundary.isFinite, distance <= tolerance, distance < nearestDistance {
                result = boundary
                nearestDistance = distance
            }
        }
        consider(minY)
        consider(maxY)
        for range in chartModel.verticalColorRnages {
            consider(Double(range.bottom))
            consider(Double(range.top))
        }
        return result
    }

    /// 选中点样式统一决定圆点、普通详情框和浮层气泡的绘制方式。
    /// - Parameters:
    ///   - item: 选中的数据点或 Gap 标记，nil 时只按传入样式画交点。
    ///   - point: 用于本次处理的屏幕坐标。
    ///   - dataX: 选中位置对应的数据 X 值，时间图使用 Unix 秒。
    ///   - dataY: 选中位置对应的数据 Y 值。
    ///   - style: 选中点的显示方式，决定是否绘制圆点、详情框或气泡。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawSelectedPoint(
        _ item: ChartPointModel?, at point: CGPoint, dataX: Double, dataY: Double,
        style: ChartPointModel.Style, ctx: CGContext
    ) {
        guard let appearance = style.circleAppearance else { return }
        let showsBox = style == .selectionBox
        if let item, item.dataType == .gap {
            if showsBox { drawGapTooltip(item: item, ctx: ctx) }
            return
        }

        drawSelectedDataIndicator(
            point: point, dataY: dataY, radius: appearance.radius, width: appearance.width,
            defaultColor: appearance.color, showsGuide: showsBox, ctx: ctx
        )
        guard let item else { return }
        switch style {
        case .circleWithBox:
            drawDataTooltip(item: item, ctx: ctx)
        case .circleWithPop:
            let lightStyle = UITraitCollection(userInterfaceStyle: .light)
            let valueColor = chartModel.verticalColorRnages
                .first { $0.contains(dataY) }?.topColor ?? UIColor.label.resolvedColor(with: lightStyle)
            let detail = selectionDetail(
                x: dataX, y: dataY, font: item.detailFont, color: valueColor,
                timeColor: UIColor.secondaryLabel.resolvedColor(with: lightStyle)
            )
            drawCenterTooltip(
                detail, at: CGPoint(x: point.x, y: point.y - appearance.radius - 4),
                font: item.detailFont, color: valueColor
            )
        case .normal, .circle, .littleCircle:
            return
        }
    }

    /// 判断屏幕点是否落在内容区的四条边界内，边界点也视为在内。
    /// - Parameters:
    ///   - point: 用于本次处理的屏幕坐标。
    /// - Returns: 点在绘图区内或恰好落在边界上时为 true。
    private func isInsideChartContent(_ point: CGPoint) -> Bool {
        let rect = chartContentRect
        return point.x >= rect.origin.x &&
            point.x <= rect.origin.x + rect.size.width &&
            point.y >= rect.origin.y &&
            point.y <= rect.origin.y + rect.size.height
    }

    /// 绘制圆形标记并按需补画辅助虚线。命中色带时用色带上端颜色搭配白色边框。
    /// - Parameters:
    ///   - point: 用于本次处理的屏幕坐标。
    ///   - dataY: 选中位置对应的数据 Y 值。
    ///   - radius: 圆点的外半径，单位为点。
    ///   - width: 圆点描边的线宽，单位为点。
    ///   - defaultColor: 当前 Y 值没有匹配色带时使用的候选颜色。
    ///   - showsGuide: 是否同时沿选中位置画竖向参考线。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawSelectedDataIndicator(
        point: CGPoint,
        dataY: Double,
        radius: CGFloat,
        width: CGFloat,
        defaultColor: UIColor,
        showsGuide: Bool,
        ctx: CGContext
    ) {
        let rangeColor = chartModel.verticalColorRnages
            .first(where: { $0.contains(dataY) })?
            .topColor
        let strokeColor = rangeColor == nil ? defaultColor : .white
        let fillColor = rangeColor ?? .white
        let guideColor = rangeColor ?? defaultColor

        ctx.saveGState()
        defer { ctx.restoreGState() }
        drawSelectionCircle(
            point: point,
            radius: radius,
            width: width,
            strokeColor: strokeColor,
            fillColor: fillColor,
            ctx: ctx
        )
        if showsGuide {
            drawSelectionGuideLine(atX: point.x, color: guideColor, ctx: ctx)
        }
    }

    /// 在屏幕坐标 point 绘制选中圆点的外圈和内圈，半径与边框宽度均使用点。
    /// - Parameters:
    ///   - point: 用于本次处理的屏幕坐标。
    ///   - radius: 圆点的外半径，单位为点。
    ///   - width: 圆点描边的线宽，单位为点。
    ///   - strokeColor: 圆点边框的描边颜色。
    ///   - fillColor: 圆点内部填充色。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawSelectionCircle(
        point: CGPoint,
        radius: CGFloat,
        width: CGFloat,
        strokeColor: UIColor,
        fillColor: UIColor,
        ctx: CGContext
    ) {
        ctx.setLineWidth(width)
        ctx.setLineDash(phase: 0, lengths: [])
        ctx.setStrokeColor(strokeColor.cgColor)
        ctx.addEllipse(in: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        ctx.strokePath()

        let fillRadius = radius - width * 0.5
        ctx.setLineWidth(radius - width)
        ctx.setFillColor(fillColor.cgColor)
        ctx.addEllipse(in: CGRect(
            x: point.x - fillRadius,
            y: point.y - fillRadius,
            width: fillRadius * 2,
            height: fillRadius * 2
        ))
        ctx.fillPath()
    }

    /// 从屏幕 X 位置沿绘图区顶底画一条选中点的垂直虚线，颜色由选中样式或色带决定。
    /// - Parameters:
    ///   - x: 选中圆点的屏幕 X 值，单位为点。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawSelectionGuideLine(atX x: CGFloat, color: UIColor, ctx: CGContext) {
        ctx.setStrokeColor(color.cgColor)
        ctx.setLineWidth(1)
        ctx.setLineDash(phase: 0, lengths: [6, 3])
        ctx.move(to: CGPoint(x: x, y: chartModel.chartContentInsert.top))
        ctx.addLine(to: CGPoint(x: x, y: layer.bounds.height - chartModel.chartContentInsert.bottom))
        ctx.strokePath()
    }

    /// 优先读取代理格式化的 X、Y 富文本，其次生成默认详情。按文字调整 detailSize 后重新定位并绘制背景及文字。
    /// - Parameters:
    ///   - item: 当前选中的绘制点或 Gap 标记，包含详情样式及位置。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawDataTooltip(item: ChartPointModel, ctx: CGContext) {
        let detail = selectionDetail(
            x: item.x, y: item.y, font: item.detailFont, color: item.detailColor, timeColor: item.detailColor
        )
        let text: SelectionText = (detail.xText, selectionValueText(detail, color: item.detailColor, font: item.detailFont))
        item.detailSize = deteminItemDetaiFrameSize(strs: [text.y, text.x])
        let detailPoint = deteminItemDetailCenter(item: item)
        drawTooltip(ctx: ctx, center: detailPoint, size: item.detailSize)
        drawDataTooltipText(text, center: detailPoint, ctx: ctx)
    }

    /// 普通详情和中线气泡共用富文本代理，分别提供合适的默认前景色。
    /// - Parameters:
    ///   - x: 选中原始点或中线交点的数据 X 值，时间图使用 Unix 秒。
    ///   - y: 选中原始点或中线交点的数据 Y 值。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - timeColor: 未实现代理时，默认时间文字使用的颜色。
    /// - Returns: 选中详情包含 X、Y 富文本及可选图标名。
    private func selectionDetail(x: Double, y: Double, font: UIFont, color: UIColor, timeColor: UIColor) -> ChartSelectionDetail {
        if let detail = chartView.delegate?.lineChartViewSelectionDetailText?(
            chartView: chartView, x: x, y: y, color: color, font: font
        ) {
            return detail
        }
        return ChartSelectionDetail(
            xText: NSAttributedString(
                string: LineChartDateFormatter.string(from: x, format: "yyyy/MM/dd HH:mm"),
                attributes: [.font: font, .foregroundColor: timeColor]
            ),
            yText: NSAttributedString(
                string: String(format: "%.1f", y),
                attributes: [.font: font, .foregroundColor: color]
            )
        )
    }

    /// 优先使用工程内的图片资源，其次读取带默认前景色的 SF Symbol。
    /// - Parameters:
    ///   - imageName: 工程图片资源名称或 SF Symbol 名称，nil 表示无图标。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    /// - Returns: 图片资源或着色后的 SF Symbol，未找到时为 nil。
    private func selectionImage(named imageName: String?, color: UIColor) -> UIImage? {
        guard let imageName, !imageName.isEmpty,
              let image = UIImage(named: imageName) ?? UIImage(systemName: imageName)?.withTintColor(
                color, renderingMode: .alwaysOriginal
              ),
              image.size.width > 0, image.size.height > 0 else { return nil }
        return image
    }

    /// 普通详情框仍将图标放在富文本内，按数值字体的字高限制附件尺寸。
    /// - Parameters:
    ///   - detail: 包含 X、Y 富文本及可选资源图标名的详情。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    /// - Returns: 可直接绘制的数值富文本，存在有效图标时带附件。
    private func selectionValueText(_ detail: ChartSelectionDetail, color: UIColor, font: UIFont) -> NSAttributedString {
        guard let image = selectionImage(named: detail.imageName, color: color) else { return detail.yText }

        let attributes = detail.yText.length > 0 ? detail.yText.attributes(at: 0, effectiveRange: nil) : [:]
        let valueFont = attributes[.font] as? UIFont ?? font
        let attachment = NSTextAttachment()
        attachment.image = image
        let scale = valueFont.capHeight / max(image.size.width, image.size.height)
        let height = image.size.height * scale
        attachment.bounds = CGRect(
            x: 0, y: (valueFont.capHeight - height) * 0.5, width: image.size.width * scale, height: height
        )
        let value = NSMutableAttributedString(attachment: attachment)
        value.append(NSAttributedString(string: " "))
        let prefix = NSRange(location: 0, length: value.length)
        value.addAttribute(.font, value: valueFont, range: prefix)
        for key in [NSAttributedString.Key.paragraphStyle, .baselineOffset] {
            if let attribute = attributes[key] { value.addAttribute(key, value: attribute, range: prefix) }
        }
        value.append(detail.yText)
        return value
    }

    /// 在透明画布上一次画完中线气泡的阴影、轮廓、图标和富文本。画布向外留出阴影空间。
    /// - Parameters:
    ///   - detail: 包含 X、Y 富文本及可选资源图标名的详情。
    ///   - tip: 箭头尖端在图表坐标系中的位置，可位于图表边界外。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    private func drawCenterTooltip(_ detail: ChartSelectionDetail, at tip: CGPoint, font: UIFont, color: UIColor) {
        let horizontalPadding: CGFloat = 12
        let verticalPadding: CGFloat = 8
        let columnSpacing: CGFloat = 16
        let arrowHeight: CGFloat = 8
        let shadowPadding: CGFloat = 20
        let valueSize = detail.yText.size()
        let timeSize = detail.xText.size()

        let image = selectionImage(named: detail.imageName, color: color)
        let attributes = detail.yText.length > 0 ? detail.yText.attributes(at: 0, effectiveRange: nil) : [:]
        let valueFont = attributes[.font] as? UIFont ?? font
        let iconSpacing: CGFloat = image == nil ? 0 : 4
        let imageSize = image.map {
            let scale = valueFont.capHeight / max($0.size.width, $0.size.height)
            return CGSize(width: $0.size.width * scale, height: $0.size.height * scale)
        } ?? .zero

        let width = ceil(valueSize.width + timeSize.width + imageSize.width + iconSpacing + horizontalPadding * 2 + columnSpacing)
        let height = ceil(max(valueSize.height, timeSize.height, imageSize.height) + verticalPadding * 2)
        let preferredX = tip.x - width * 0.5
        let x = width <= layer.bounds.width
            ? min(max(preferredX, layer.bounds.minX), layer.bounds.maxX - width)
            : preferredX
        let bubbleFrame = CGRect(x: x, y: tip.y - height - arrowHeight, width: width, height: height + arrowHeight)
        let canvasFrame = bubbleFrame.insetBy(dx: -shadowPadding, dy: -shadowPadding)

        let format = UIGraphicsImageRendererFormat()
        let displayScale = chartView.traitCollection.displayScale
        if displayScale > 0 { format.scale = displayScale }
        let contents = UIGraphicsImageRenderer(size: canvasFrame.size, format: format).image { renderer in
            let ctx = renderer.cgContext
            ctx.translateBy(x: shadowPadding, y: shadowPadding)
            ctx.saveGState()
            ctx.setShadow(offset: CGSize(width: 0, height: 0), blur: 16, color: UIColor.black.withAlphaComponent(0.24).cgColor)
            ctx.setFillColor(UIColor.white.cgColor)
            ctx.addPath(centerTooltipPath(bodySize: CGSize(width: width, height: height), tip: CGPoint(x: tip.x - x, y: bubbleFrame.height)))
            ctx.fillPath()
            ctx.restoreGState()

            let valueY = (height - valueSize.height) * 0.5
            if let image {
                let baselineOffset = attributes[.baselineOffset] as? CGFloat ?? 0
                let iconY = valueY + valueFont.ascender - baselineOffset - (valueFont.capHeight + imageSize.height) * 0.5
                image.draw(in: CGRect(x: horizontalPadding, y: iconY, width: imageSize.width, height: imageSize.height))
            }
            detail.yText.draw(at: CGPoint(x: horizontalPadding + imageSize.width + iconSpacing, y: valueY))
            detail.xText.draw(at: CGPoint(x: width - horizontalPadding - timeSize.width, y: (height - timeSize.height) * 0.5))
        }

        let canvas = centerTooltipView ?? UIView()
        if centerTooltipView == nil {
            canvas.isUserInteractionEnabled = false
            canvas.isAccessibilityElement = true
            canvas.alpha = 0
            chartView.addSubview(canvas)
            centerTooltipView = canvas
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // 画布包含阴影留白，缩放中心取实际箭头尖端。动画中直接更新位置，避免跟随曲线时产生滞后。
        canvas.bounds = CGRect(origin: .zero, size: canvasFrame.size)
        canvas.layer.anchorPoint = CGPoint(
            x: (tip.x - canvasFrame.minX) / canvasFrame.width,
            y: (tip.y - canvasFrame.minY) / canvasFrame.height
        )
        canvas.layer.position = tip
        canvas.layer.contentsScale = contents.scale
        canvas.layer.contents = contents.cgImage
        canvas.accessibilityLabel = [detail.yText.string, detail.xText.string].joined(separator: ", ")
        didDrawCenterTooltip = true
        CATransaction.commit()
    }

    /// 只在可见性变化时过渡。单击从箭头处弹出或收起，经过 Gap 只做淡入淡出。
    private func updateCenterTooltipVisibility() {
        let enabled = chartModel.hasCenterCrossLine && chartModel.showsCenterTooltip
        let toggled = enabled != wasCenterTooltipEnabled
        wasCenterTooltipEnabled = enabled
        let visible = didDrawCenterTooltip
        let alpha: CGFloat = visible ? 1 : 0
        guard let canvas = centerTooltipView, canvas.alpha != alpha else { return }

        canvas.accessibilityElementsHidden = !visible
        let scale = toggled && !UIAccessibility.isReduceMotionEnabled
        let collapsed = CGAffineTransform(scaleX: 0.6, y: 0.6)
        let options: UIView.AnimationOptions = [.beginFromCurrentState, .allowUserInteraction]
        if visible && scale {
            // 快速连点时从正在播放的收起动画接续，首次弹出才设置初始比例。
            if canvas.layer.animationKeys()?.isEmpty != false {
                canvas.transform = collapsed
            }
            UIView.animate(
                withDuration: 0.3, delay: 0, usingSpringWithDamping: 0.78,
                initialSpringVelocity: 0.5, options: options
            ) {
                canvas.transform = .identity
                canvas.alpha = 1
            }
        } else {
            UIView.animate(withDuration: scale ? 0.2 : 0.15, delay: 0, options: options) {
                canvas.transform = scale ? collapsed : .identity
                canvas.alpha = alpha
            }
        }
    }

    /// 使用一条轮廓绘制圆角背景和下方箭头，阴影沿同一轮廓绘制。
    /// - Parameters:
    ///   - bodySize: 气泡主体的宽高，单位为点，不含箭头。
    ///   - tip: 箭头尖端在气泡自身坐标系中的位置。
    /// - Returns: 气泡主体和箭头共用的闭合轮廓。
    private func centerTooltipPath(bodySize: CGSize, tip: CGPoint) -> CGPath {
        let right = bodySize.width
        let bodyHeight = bodySize.height
        let radius = min(10, bodyHeight * 0.5)
        let arrowHalfWidth: CGFloat = 6
        let arrowCenter = min(max(tip.x, radius + arrowHalfWidth), right - radius - arrowHalfWidth)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: radius, y: 0))
        path.addLine(to: CGPoint(x: right - radius, y: 0))
        path.addQuadCurve(to: CGPoint(x: right, y: radius), control: CGPoint(x: right, y: 0))
        path.addLine(to: CGPoint(x: right, y: bodyHeight - radius))
        path.addQuadCurve(to: CGPoint(x: right - radius, y: bodyHeight), control: CGPoint(x: right, y: bodyHeight))
        path.addLine(to: CGPoint(x: arrowCenter + arrowHalfWidth, y: bodyHeight))
        path.addLine(to: tip)
        path.addLine(to: CGPoint(x: arrowCenter - arrowHalfWidth, y: bodyHeight))
        path.addLine(to: CGPoint(x: radius, y: bodyHeight))
        path.addQuadCurve(to: CGPoint(x: 0, y: bodyHeight - radius), control: CGPoint(x: 0, y: bodyHeight))
        path.addLine(to: CGPoint(x: 0, y: radius))
        path.addQuadCurve(to: CGPoint(x: radius, y: 0), control: .zero)
        path.closeSubpath()
        return path
    }

    /// 在详情框中垂直排列两段富文本，Y 值在上、X 值在下，整体以 center 为中心。
    /// - Parameters:
    ///   - text: 详情框使用的 X、Y 两段富文本，Y 值显示在上方。
    ///   - center: 背景或内容中心在绘图坐标中的位置。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawDataTooltipText(_ text: SelectionText, center: CGPoint, ctx: CGContext) {
        let contentHeight = text.y.size().height + text.x.size().height
        let contentTop = center.y - contentHeight * 0.5
        UIGraphicsPushContext(ctx)
        _ = drawText(
            text.y,
            point: CGPoint(x: center.x, y: contentTop + text.y.size().height * 0.5),
            anchor: .center
        )
        _ = drawText(
            text.x,
            point: CGPoint(x: center.x, y: contentTop + text.y.size().height + text.x.size().height * 0.5),
            anchor: .center
        )
        UIGraphicsPopContext()
    }

    /// 用 Gap 标记的两端 X 值生成起止时间说明，并在对应的详情框中绘制。
    /// - Parameters:
    ///   - item: 当前选中的绘制点或 Gap 标记，包含详情样式及位置。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawGapTooltip(item: ChartPointModel, ctx: CGContext) {
        let format = "yyyy/MM/dd HH:mm"
        let leftText = LineChartDateFormatter.string(from: item.gapLeft, format: format)
        let rightText = LineChartDateFormatter.string(from: item.gapRight, format: format)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: item.detailFont,
            .foregroundColor: item.detailColor
        ]
        let texts = [
            NSAttributedString(string: "GAP", attributes: attributes),
            NSAttributedString(string: "\(leftText) ~ \(rightText)", attributes: attributes)
        ]
        item.detailSize = deteminItemDetaiFrameSize(strs: texts)
        let detailPoint = deteminItemDetailCenter(item: item)
        drawTooltip(ctx: ctx, center: detailPoint, size: item.detailSize)
        UIGraphicsPushContext(ctx)
        _ = drawText(texts[0], point: .init(x: detailPoint.x, y: detailPoint.y - 8), anchor: .center)
        _ = drawText(texts[1], point: .init(x: detailPoint.x, y: detailPoint.y + 8), anchor: .center)
        UIGraphicsPopContext()
    }
    
    /// 将详情框优先放在数据点下方 10 点处，触及绘图区底边时改放上方。横向位置按当前 detailSize 向内容区内调整。
    /// - Parameters:
    ///   - item: 当前选中的绘制点或 Gap 标记，包含详情样式及位置。
    /// - Returns: 详情框的中心点，使用图层本地坐标。
    func deteminItemDetailCenter(item:ChartPointModel)->CGPoint{
        let point = ptPointFromPoint(point: .init(x: item.x, y: item.y))
        let yOffset:CGFloat = 10
        var x = point.x
        var y = point.y+item.detailSize.height*0.5+yOffset
        if (x-item.detailSize.width*0.5)<chartModel.chartContentInsert.left{
            x = item.detailSize.width*0.5+chartModel.chartContentInsert.left
        }
        if (x+item.detailSize.width*0.5)>(layer.bounds.width-chartModel.chartContentInsert.right){
            x = layer.bounds.width-chartModel.chartContentInsert.right-item.detailSize.width*0.5
        }
        
        if y+item.detailSize.height*0.5>layer.bounds.height-chartModel.chartContentInsert.bottom{
            y = point.y-item.detailSize.height*0.5-yOffset
        }
        return .init(x: x, y: y)
    }
    
    /// 以各段富文本宽度的最大值和高度的总和计算详情框尺寸，并为宽高各加 12 点。
    /// - Parameters:
    ///   - strs: 准备在详情框中逐行绘制的富文本。
    /// - Returns: 容纳富文本和背景留白所需的尺寸，单位为点。
    func deteminItemDetaiFrameSize(strs:[NSAttributedString])->CGSize{
        var height:CGFloat = 0
        var width:CGFloat = 0
        for str in strs {
            let size = str.size()
            height += size.height
            width = max(size.width, width)
        }
        return .init(width: width+12, height: height+12)
    }
}

// MARK: - Axis Labels and Graduations

extension LineChartDrawer {

    /// 根据样式绘制底部 X 轴和右侧 Y 轴的刻度标签及标线。轴的端点标签另行处理。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    func drawAxisLable(ctx: CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }

        drawBottomAxisLabels(ctx: ctx)
        drawRightAxisLabels(ctx: ctx)
    }

    /// 在底轴按当前刻度策略生成位置及文字，请求代理格式化后以刻度点为中心对齐，最后描画刻度路径。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawBottomAxisLabels(ctx: CGContext) {
        guard case .bottom(let color, let font, let offset, let padding, let backgroundColor, let radius) = chartModel.bottomAxisLabelStyel else { return }
        let labels = bottomAxisLabels()
        let bottomY = layer.bounds.height - chartModel.chartContentInsert.bottom
        let labelY = bottomY + offset
        let verticalPadding = padding.top + padding.bottom
        var labelHeight = font.lineHeight + verticalPadding
        let showsFlowDate: Bool
        if case .bottom = chartModel.bottomAxisFlowDateStyel,
           case .dateAdapt = chartModel.bottomGraduationStepType {
            showsFlowDate = true
        } else {
            showsFlowDate = false
        }

        // 只限制横向范围，保留底轴下方的文字和两侧部分可见的刻度。
        let axis = chartModel.horizontalAxisFullFrame ? layer.bounds : chartContentRect
        ctx.saveGState()
        ctx.clip(to: CGRect(x: axis.minX, y: layer.bounds.minY, width: axis.width, height: layer.bounds.height))
        for label in labels {
            let x = ptPointFromPoint(point: .init(x: label.value, y: 0)).x
            let text = axisGraduationText(
                direction: .bottom,
                value: label.value,
                defaultText: label.text,
                color: color,
                font: font
            )
            if showsFlowDate {
                labelHeight = max(labelHeight, text.size().height + verticalPadding)
            }
            drawAttributedText(
                text,
                point: CGPoint(x: x, y: labelY),
                anchor: .centerxminy,
                padding: padding, backgroundColor: backgroundColor, radius: radius,
                ctx: ctx
            )
            addBottomGraduation(atX: x, bottomY: bottomY, ctx: ctx)
        }
        ctx.strokePath()
        ctx.restoreGState()
        if showsFlowDate {
            drawBottomAxisFlowDate(ticks: labels.map(\.value), below: labelY + labelHeight, ctx: ctx)
        }
    }

    /// 按模型给出的范围生成日期或年份，按实际富文本尺寸处理吸附与推挤。
    /// - Parameters:
    ///   - ticks: 本帧实际用于底轴标签的刻度数据 X 值。
    ///   - labelBottom: 主刻度文字的底部 Y 坐标，用于定位下一行浮动标签。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawBottomAxisFlowDate(ticks: [CGFloat], below labelBottom: CGFloat, ctx: CGContext) {
        let component: Calendar.Component
        switch chartModel.dateMode {
        case .hour, .day: component = .day
        case .week, .month, .year: component = .year
        case .none: return
        }
        guard case .bottom(let color, let font, let offset, let padding, let backgroundColor, let radius) = chartModel.bottomAxisFlowDateStyel else { return }

        let rect = chartContentRect
        let span = chartModel.maxX - chartModel.minX
        let y = labelBottom + offset
        guard rect.width > 0, span.isFinite, span > 0, y < layer.bounds.height else { return }

        let axisLeft = chartModel.horizontalAxisFullFrame ? 0 : rect.minX
        let axisRight = chartModel.horizontalAxisFullFrame ? layer.bounds.width : rect.maxX
        let unitsPerPoint = span / rect.width
        let lower = chartModel.minX + (axisLeft - rect.minX) * unitsPerPoint
        let upper = chartModel.maxX + (axisRight - rect.maxX) * unitsPerPoint
        guard lower.isFinite, upper.isFinite, lower <= upper,
              let layout = chartModel.bottomAxisFlowDateLayout(in: lower...upper) else { return }
        let leftX = layout.range.lowerBound
        let rightX = layout.range.upperBound
        let leftEdge = rect.minX + (leftX - chartModel.minX) / unitsPerPoint
        let rightEdge = rect.minX + (rightX - chartModel.minX) / unitsPerPoint

        let calendar = Calendar.current
        guard var period = calendar.dateInterval(of: component, for: Date(timeIntervalSince1970: leftX))
        else { return }

        var labels: [(x: CGFloat, text: NSAttributedString, halfWidth: CGFloat)] = []
        while period.start.timeIntervalSince1970 <= rightX {
            let boundary = CGFloat(period.start.timeIntervalSince1970)
            let end = CGFloat(period.end.timeIntervalSince1970)
            var anchor = boundary
            if component == .year, boundary > leftX,
               let tick = ticks.filter({ $0 >= boundary && $0 < end && $0 <= rightX }).min() {
                anchor = tick
            }
            let text = chartView.delegate?.lineChartViewBottomAxisFlowDateFormatStr?(
                chartView: chartView, x: boundary, mode: chartModel.dateMode, color: color, font: font
            ) ?? NSAttributedString(
                string: LineChartDateFormatter.string(from: boundary, format: component == .day ? "yyyy/MM/dd" : "yyyy"),
                attributes: [.font: font, .foregroundColor: color]
            )
            let x = rect.minX + (anchor - chartModel.minX) / unitsPerPoint
            labels.append((x, text, text.size().width * 0.5))
            guard end <= rightX, let next = calendar.dateInterval(of: component, for: period.end),
                  next.start > period.start else { break }
            period = next
        }

        // 被推出的部分裁剪在横轴范围内，避免进入非全宽模式的两侧留白。
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.clip(to: CGRect(x: axisLeft, y: y, width: axisRight - axisLeft, height: layer.bounds.height - y))

        // 先放置推入的标签，再用它的实际边缘限制相邻标签，兼容不同宽度的富文本。
        let fromLeft = layout.direction == .fromLeft
        var availableEdge = fromLeft ? CGFloat.infinity : -CGFloat.infinity
        for step in labels.indices {
            let index = fromLeft ? labels.count - 1 - step : step
            let label = labels[index]
            let centerX: CGFloat
            switch layout.direction {
            case nil:
                centerX = label.x
            case .fromLeft:
                let preferred = max(leftEdge + padding.left + label.halfWidth, label.x)
                centerX = min(preferred, availableEdge - label.halfWidth - padding.right)
                availableEdge = centerX - label.halfWidth - padding.left
            case .fromRight:
                let anchor = index + 1 < labels.count ? labels[index + 1].x : rightEdge
                let preferred = min(rightEdge - padding.right - label.halfWidth, anchor)
                centerX = max(preferred, availableEdge + label.halfWidth + padding.left)
                availableEdge = centerX + label.halfWidth + padding.right
            }

            // centerxminy 居中的是含内边距的背景，补偿左右内边距差使文字中点落在锚点上。
            let x = centerX + (padding.right - padding.left) * 0.5
            drawAttributedText(
                label.text, point: CGPoint(x: x, y: y), anchor: .centerxminy,
                padding: padding, backgroundColor: backgroundColor, radius: radius, ctx: ctx
            )
        }
    }

    /// 返回底部刻度的数据 X 值和默认文字。日期模式优先用代理结果，同一组时间戳共用一个日期格式化器。
    private func bottomAxisLabels() -> [(value: CGFloat, text: String)] {
        switch chartModel.bottomGraduationStepType {
        case .dateAdapt:
            let result = chartView.delegate?.lineChartViewDateAdaptStamps?(
                chartView: chartView,
                minX: chartModel.minX,
                maxX: chartModel.maxX
            ) ?? getDateAdaptStamps()
            guard !result.stamps.isEmpty else { return [] }
            let formatter = DateFormatter()
            formatter.dateFormat = result.format
            return result.stamps.map {
                ($0, formatter.string(from: Date(timeIntervalSince1970: $0)))
            }
        case .seprateCountWithAllData(let count):
            return generateBottomAxisStepsWithAllData(count: count).map {
                ($0, String(format: "%.1f", $0))
            }
        case .distance, .seprateCount:
            return generateAxisSteps(
                min: chartModel.minX,
                max: chartModel.maxX,
                type: chartModel.bottomGraduationStepType
            ).map { ($0, String(format: "%.1f", $0)) }
        case .none:
            return []
        }
    }

    /// 在屏幕 x 上追加从底轴向内的标线。未指定长度时延伸至绘图区顶部，由调用方统一描边。
    /// - Parameters:
    ///   - x: 绘图坐标中的 X 值，单位为点。
    ///   - bottomY: 图表内容区底边在绘图坐标中的 Y 值。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func addBottomGraduation(atX x: CGFloat, bottomY: CGFloat, ctx: CGContext) {
        let configuration = configureGraduation(chartModel.bottomGraduationType, ctx: ctx)
        guard configuration.isVisible else { return }
        let endY = configuration.length.map { bottomY - $0 } ?? chartModel.chartContentInsert.top
        ctx.move(to: CGPoint(x: x, y: bottomY))
        ctx.addLine(to: CGPoint(x: x, y: endY))
    }

    /// 生成右侧 Y 轴的可见刻度值，根据标签样式选择内侧或外侧绘制，最后描画累计的刻度路径。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawRightAxisLabels(ctx: CGContext) {
        let steps = generateAxisSteps(
            min: chartModel.minY,
            max: chartModel.maxY,
            type: chartModel.rightGraduationStepType
        )
        switch chartModel.rightAxisLabelStyel {
        case .right(let color, let font, let offset, let padding, let backgroundColor, let radius):
            drawRightAxisOutsideLabels(steps, color: color, font: font, offset: offset, padding: padding, backgroundColor: backgroundColor, radius: radius, ctx: ctx)
        case .left(let color, let font, let offset, let padding, let backgroundColor, let radius):
            drawRightAxisInsideLabels(steps, color: color, font: font, offset: offset, padding: padding, backgroundColor: backgroundColor, radius: radius, ctx: ctx)
        default:
            return
        }
        ctx.strokePath()
    }

    /// 将 steps 中的 Y 值映射到屏幕，标签从右边缘锚点向右展开。刻度线本身从右轴向内容区内延伸。
    /// - Parameters:
    ///   - steps: 要标注的右轴刻度数据 Y 值。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    ///   - offset: 标签相对轴线的偏移量，单位为点。
    ///   - padding: 标签的四边内边距。
    ///   - backgroundColor: 标签背景色，nil 时只绘制文字。
    ///   - radius: 标签背景的圆角半径，单位为点。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawRightAxisOutsideLabels(
        _ steps: [CGFloat],
        color: UIColor,
        font: UIFont,
        offset: CGFloat,
        padding: UIEdgeInsets,
        backgroundColor: UIColor?,
        radius: CGFloat,
        ctx: CGContext
    ) {
        let rightX = layer.bounds.width - chartModel.chartContentInsert.right
        for value in steps {
            let y = ptPointFromPoint(point: .init(x: 0, y: value)).y
            let text = axisGraduationText(
                direction: .right,
                value: value,
                defaultText: String(format: "%.1f", value),
                color: color,
                font: font
            )
            drawAttributedText(
                text,
                point: CGPoint(x: rightX + offset, y: y),
                anchor: .minxcentery,
                padding: padding, backgroundColor: backgroundColor, radius: radius,
                ctx: ctx
            )
            addOutsideRightGraduation(rightX: rightX, y: y, ctx: ctx)
        }
    }

    /// 将右轴标签放在右侧锚点的左边。先给文字留出宽度和 4 点间距，再生成不会压到文字的刻度线。
    /// - Parameters:
    ///   - steps: 要标注的右轴刻度数据 Y 值。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    ///   - offset: 标签相对轴线的偏移量，单位为点。
    ///   - padding: 标签的四边内边距。
    ///   - backgroundColor: 标签背景色，nil 时只绘制文字。
    ///   - radius: 标签背景的圆角半径，单位为点。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawRightAxisInsideLabels(
        _ steps: [CGFloat],
        color: UIColor,
        font: UIFont,
        offset: CGFloat,
        padding: UIEdgeInsets,
        backgroundColor: UIColor?,
        radius: CGFloat,
        ctx: CGContext
    ) {
        let rightX = layer.bounds.width - chartModel.chartContentInsert.right
        for value in steps {
            let y = ptPointFromPoint(point: .init(x: 0, y: value)).y
            let text = axisGraduationText(
                direction: .right,
                value: value,
                defaultText: String(format: "%.1f", value),
                color: color,
                font: font
            )
            let textRightX = rightX + offset
            drawAttributedText(
                text,
                point: CGPoint(x: textRightX, y: y),
                anchor: .maxxcentery,
                padding: padding, backgroundColor: backgroundColor, radius: radius,
                ctx: ctx
            )
            let lineEndX = textRightX - text.size().width - padding.left - padding.right - 4
            guard lineEndX > chartModel.chartContentInsert.left else { continue }
            addInsideRightGraduation(lineEndX: lineEndX, y: y, ctx: ctx)
        }
    }

    /// 为外侧标签追加刻度线，从右轴起向左延伸。长度未设置时到达绘图区左边缘，由调用方统一描边。
    /// - Parameters:
    ///   - rightX: 右轴在图层本地坐标中的 X 值。
    ///   - y: 绘图坐标中的 Y 值，单位为点。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func addOutsideRightGraduation(rightX: CGFloat, y: CGFloat, ctx: CGContext) {
        let configuration = configureGraduation(chartModel.rightGraduationType, ctx: ctx)
        guard configuration.isVisible else { return }
        let endX = configuration.length.map { rightX - $0 } ?? chartModel.chartContentInsert.left
        ctx.move(to: CGPoint(x: rightX, y: y))
        ctx.addLine(to: CGPoint(x: endX, y: y))
    }

    /// 为内侧标签追加截止于 lineEndX 的刻度线。按长度向左推算起点，并限制在绘图区左边界内。
    /// - Parameters:
    ///   - lineEndX: 右轴内侧刻度线的截止 X 屏幕坐标。
    ///   - y: 绘图坐标中的 Y 值，单位为点。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func addInsideRightGraduation(lineEndX: CGFloat, y: CGFloat, ctx: CGContext) {
        let configuration = configureGraduation(chartModel.rightGraduationType, ctx: ctx)
        guard configuration.isVisible else { return }
        let contentLeft = chartModel.chartContentInsert.left
        let lineStartX = configuration.length.map { max(contentLeft, lineEndX - $0) } ?? contentLeft
        ctx.move(to: CGPoint(x: lineStartX, y: y))
        ctx.addLine(to: CGPoint(x: lineEndX, y: y))
    }

    /// 按刻度类型设置上下文的线宽、颜色和虚线。返回可选长度和可见标记，nil 长度交给调用方确定端点。
    /// - Parameters:
    ///   - type: 刻度线配置，包含是否显示、长度及描边样式。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func configureGraduation(
        _ type: GraduationType,
        ctx: CGContext
    ) -> (length: CGFloat?, isVisible: Bool) {
        switch type {
        case .line(let length, let width, let color):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineDash(phase: 0, lengths: [])
            return (length, true)
        case .dashLine(let length, let width, let color, let lengths):
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(width)
            ctx.setLineDash(phase: 0, lengths: lengths)
            return (length, true)
        case .none:
            return (nil, false)
        }
    }

    /// 把轴方向与数据值交给格式化代理。代理无自定义文字时，使用 defaultText 和传入字体、颜色生成富文本。
    /// - Parameters:
    ///   - direction: 生成标签的坐标轴方向。
    ///   - value: 用于当前计算或标签格式化的轴数据值。
    ///   - defaultText: 代理未提供刻度文案时使用的字符串。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    private func axisGraduationText(
        direction: AxisDirection,
        value: CGFloat,
        defaultText: String,
        color: UIColor,
        font: UIFont
    ) -> NSAttributedString {
        chartView.delegate?.lineChartViewAxisGraduationFormatStr?(
            chartView: chartView,
            direction: direction,
            value: value,
            color: color,
            font: font
        ) ?? NSAttributedString(
            string: defaultText,
            attributes: [.foregroundColor: color, .font: font]
        )
    }

    /// 将 ctx 临时设置为 UIKit 绘图上下文，按屏幕坐标和锚点绘制富文本。轴标签允许位于内容区之外。
    /// - Parameters:
    ///   - text: 准备用于绘制的富文本内容。
    ///   - point: 用于本次处理的屏幕坐标。
    ///   - anchor: 文字或文字背景相对锚点的对齐方式。
    ///   - padding: 标签的四边内边距。
    ///   - backgroundColor: 标签的背景填充色。
    ///   - radius: 标签的背景圆角半径。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawAttributedText(
        _ text: NSAttributedString,
        point: CGPoint,
        anchor: TextDrawAnchor,
        padding: UIEdgeInsets,
        backgroundColor: UIColor?,
        radius: CGFloat,
        ctx: CGContext
    ) {
        UIGraphicsPushContext(ctx)
        _ = drawText(text, point: point, anchor: anchor, backgroundColor: backgroundColor,
                     cornerRadius: radius, padding: padding, clampToChartContent: false)
        UIGraphicsPopContext()
    }
    
    /// 根据数值区间和类型生成刻度。固定步距必须大于零，等分包含两端，非法区间或不支持的类型返回空数组。
    /// - Parameters:
    ///   - min: 所处理区间的下界。
    ///   - max: 所处理区间的上界。
    ///   - type: 决定刻度的位置、数量或固定间距。
    /// - Returns: 可以用于绘制标签或刻度线的轴数据值。
    func generateAxisSteps(min: CGFloat, max: CGFloat, type: AxisStepType) -> [CGFloat] {
        guard min < max else {
            return []
        }
        
        switch type {
        case .distance(let distance, let align):
            guard distance > 0 else { return [] }
            guard let align else { return generateDistanceSteps(min: min, max: max, distance: distance) }
            return generateAlignedDistanceSteps(min: min, max: max, distance: distance, align: align)
        case .seprateCount(let count):
            guard count >= 2 else { return [min, max] }
            let step = (max - min) / CGFloat(count - 1)
            return (0..<count).map { min + step * CGFloat($0) }
        case .seprateCountWithAllData:
            // 该类型只支持底部 X 轴，由 generateBottomAxisStepsWithAllData 处理。
            return []
        default:return []
        }
    }

    /// 从 min 起每隔 distance 生成一个刻度，允许比较上界时有少量浮点误差。结果最多 10001 项。
    /// - Parameters:
    ///   - min: 所处理区间的下界。
    ///   - max: 所处理区间的上界。
    ///   - distance: 轴刻度之间的步长，单位与轴值一致。
    /// - Returns: 按固定间距生成的升序刻度数据值。
    private func generateDistanceSteps(
        min: CGFloat,
        max: CGFloat,
        distance: CGFloat
    ) -> [CGFloat] {
        var result: [CGFloat] = []
        var current = min
        while current <= max + 0.0001, result.count <= 10000 {
            result.append(current)
            current += distance
        }
        return result
    }

    /// 从第一个不小于 min 的 align 整倍数起，按 distance 前进，仅保留仍满足对齐条件的刻度。
    /// - Parameters:
    ///   - min: 所处理区间的下界。
    ///   - max: 所处理区间的上界。
    ///   - distance: 轴刻度之间的步长，单位与轴值一致。
    ///   - align: 用于对齐刻度的基准间隔，单位与轴值一致。
    /// - Returns: 符合对齐条件的升序刻度数据值。
    private func generateAlignedDistanceSteps(
        min: CGFloat,
        max: CGFloat,
        distance: CGFloat,
        align: CGFloat
    ) -> [CGFloat] {
        var result: [CGFloat] = []
        var current = ceil(min / align) * align
        while current <= max {
            if current >= min, isAligned(current, to: align) {
                result.append(current)
            }
            current += distance
            guard current <= max + distance else { break }
        }
        return result
    }

    /// 判断 value 是否近似为 alignment 的整数倍，使用 0.0001 的绝对误差容限。
    /// - Parameters:
    ///   - value: 用于当前计算或标签格式化的轴数据值。
    ///   - alignment: 取余时使用的对齐单位。
    private func isAligned(_ value: CGFloat, to alignment: CGFloat) -> Bool {
        let remainder = value.truncatingRemainder(dividingBy: alignment)
        return abs(remainder) < 0.0001 || abs(remainder - alignment) < 0.0001
    }

    /// 按全部原始数据的 X 极差等分，仅返回落在当前窗口附近误差范围内的刻度。零跨度时至多返回唯一的 X 值。
    /// - Parameters:
    ///   - count: 分布在全量数据跨度上的目标刻度数量。
    /// - Returns: 以全量数据为基准生成并筛选到当前窗口附近的 X 刻度。
    private func generateBottomAxisStepsWithAllData(count: UInt8) -> [CGFloat] {
        let xValues = chartModel.lineModel.points.map(\.x)
        guard let dataMinX = xValues.min(), let dataMaxX = xValues.max() else {
            return []
        }
        guard dataMinX < dataMaxX else {
            return dataMinX >= chartModel.minX && dataMinX <= chartModel.maxX ? [dataMinX] : []
        }

        let allSteps = generateAxisSteps(
            min: dataMinX,
            max: dataMaxX,
            type: .seprateCount(count: count)
        )
        let tolerance = max(0.0001, (dataMaxX - dataMinX) * 0.000000001)
        return allSteps.filter {
            $0 >= chartModel.minX - tolerance && $0 <= chartModel.maxX + tolerance
        }
    }
    
    /// 依据可视窗口的秒数跨度选择分钟、小时、天或月的日历步长，并返回配套的日期格式。
    func getDateAdaptStamps() -> DateAdaptStampsModel {
        var stamps = [TimeInterval]()
        let range = chartModel.maxX - chartModel.minX
        var dateFormat = "HH:mm"
        if range <= 1800{
            dateFormat = "HH:mm"
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .minutes(5))
        }else if range <= 3600{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .minutes(10))
            dateFormat = "HH:mm"
        }else if range <= 3600*6{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .hours(1))
            dateFormat = "HH:mm"
        }else if range <= 3600*12{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .hours(2))
            dateFormat = "HH:mm"
        }else if range <= 3600*24{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .hours(4))
            dateFormat = "HH:mm"
        }else if range <= 3600*24*7{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .days(1))
            dateFormat = "EEE"
        }else if range <= 3600*24*14{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .days(2))
            dateFormat = "MM/dd"
        }else if range <= 3600*24*30{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .days(5))
            dateFormat = "MM/dd"
        }else if range <= 3600*24*30*6{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .months(1))
            dateFormat = "MMM"
        }else if range <= 3600*24*30*12{
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .months(2))
            dateFormat = "MMM"
        }else{
            let count = range/6/(3600*24*30)
            stamps = alignedTimestamps(start: chartModel.minX, end: chartModel.maxX, step: .months(Int(count)))
            dateFormat = "MMM"
        }
        return DateAdaptStampsModel(stamps: stamps, format: dateFormat)
    }
    
    /// 绘制底部当前最小和最大 X 值，以及右侧 Y 轴的上下边界标签。数值取坐标轴范围，独立于数据极值。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    func drawAxisMaxMinLable(ctx: CGContext) {
        
        switch chartModel.bottomAxisMaxMinStyel {
            
        case .bottom(let color, let font, let offset, let padding, let backgroundColor, let radius):
            let minx = chartModel.horizontalAxisFullFrame ? 0:chartModel.chartContentInsert.left
            let miny = layer.bounds.height-offset
            let minstr = chartView.delegate?.lineChartViewBottomAxisMaxMinFormatStr?(
                chartView: chartView,
                x: chartModel.minX,
                color: color,
                font: font
            ) ?? NSAttributedString(string: LineChartDateFormatter.string(from: chartModel.minX, format: "yyyy-MM-dd HH:mm:ss"), attributes: [.foregroundColor:color,.font:font])
            UIGraphicsPushContext(ctx)
            drawText(minstr, point: CGPoint.init(x: minx, y: miny), anchor: .minxmaxy, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding, clampToChartContent: false)
            UIGraphicsPopContext()
            ctx.strokePath()
            let maxx = chartModel.horizontalAxisFullFrame ? layer.bounds.width:layer.bounds.width-chartModel.chartContentInsert.right
            let maxy = layer.bounds.height-offset
            let maxstr = chartView.delegate?.lineChartViewBottomAxisMaxMinFormatStr?(
                chartView: chartView,
                x: chartModel.maxX,
                color: color,
                font: font
            ) ?? NSAttributedString(string: LineChartDateFormatter.string(from: chartModel.maxX, format: "yyyy-MM-dd HH:mm:ss"), attributes: [.foregroundColor:color,.font:font])
            UIGraphicsPushContext(ctx)
            drawText(maxstr, point: CGPoint.init(x: maxx, y: maxy), anchor: .maxxmaxy, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding, clampToChartContent: false)
            UIGraphicsPopContext()
            ctx.strokePath()
        default:
            break
        }
        
        switch chartModel.rightAxisMaxMinStyel {
            
        case .left(let color, let font, let offset, let padding, let backgroundColor, let radius):
            let minx = layer.bounds.width - chartModel.chartContentInsert.right+offset
            let miny = layer.bounds.height - chartModel.chartContentInsert.bottom
            let minstr = NSAttributedString(string: "\(chartModel.minY)", attributes: [.foregroundColor:color,.font:font])
            UIGraphicsPushContext(ctx)
            drawText(minstr, point: CGPoint.init(x: minx, y: miny), anchor: .maxxmaxy,backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
            UIGraphicsPopContext()
            ctx.strokePath()
            let maxx = layer.bounds.width - chartModel.chartContentInsert.right+offset
            let maxy = chartModel.chartContentInsert.top
            let maxstr = NSAttributedString(string: "\(chartModel.maxY)", attributes: [.foregroundColor:color,.font:font])
            UIGraphicsPushContext(ctx)
            drawText(maxstr, point: CGPoint.init(x: maxx, y: maxy), anchor: .maxxminy,backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
            UIGraphicsPopContext()
            ctx.strokePath()
            break
        case .right(let color, let font, let offset, let padding, let backgroundColor, let radius):
            let minx = layer.bounds.width - chartModel.chartContentInsert.right+offset
            let miny = layer.bounds.height - chartModel.chartContentInsert.bottom
            let minstr = NSAttributedString(string: "\(chartModel.minY)", attributes: [.foregroundColor:color,.font:font])
            UIGraphicsPushContext(ctx)
            drawText(minstr, point: CGPoint.init(x: minx, y: miny), anchor: .maxxmaxy,backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
            UIGraphicsPopContext()
            ctx.strokePath()
            let maxx = layer.bounds.width - chartModel.chartContentInsert.right+offset
            let maxy = chartModel.chartContentInsert.top
            let maxstr = NSAttributedString(string: "\(chartModel.maxY)", attributes: [.foregroundColor:color,.font:font])
            UIGraphicsPushContext(ctx)
            drawText(maxstr, point: CGPoint.init(x: maxx, y: maxy), anchor: .maxxminy,backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
            UIGraphicsPopContext()
            ctx.strokePath()
            break
        default:break
        }
    }
    
    /// 读取模型保存的绘制点最值，按实际富文本尺寸摆放 Max 和 Min。辅助虚线保持在对应的数据 Y 上。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    func drawAxisDataMaxMinLable(ctx: CGContext) {
        guard let dataMinY = chartModel.lineModel.drawnMinY,
              let dataMaxY = chartModel.lineModel.drawnMaxY else { return }
        switch chartModel.rightAxisDataMaxMinStyel {
                
            case .left(let color, let font, let offset, let padding, let backgroundColor, let radius):
                let formatMaxMin = chartView.delegate?.lineChartViewRightAxisDataMaxMinFormatStr?(
                    chartView: chartView,
                    min: dataMinY,
                    max: dataMaxY,
                    color: color,
                    font: font
                )
                let minx = layer.bounds.width - chartModel.chartContentInsert.right+offset
                let minstr = formatMaxMin?.min ?? NSAttributedString(string: String(format: "%.1f", dataMinY), attributes: [.foregroundColor:color,.font:font])
                let maxx = layer.bounds.width - chartModel.chartContentInsert.right+offset
                let maxstr = formatMaxMin?.max ?? NSAttributedString(string: String(format: "%.1f", dataMaxY), attributes: [.foregroundColor:color,.font:font])
                let positions = rightAxisDataMaxMinDrawY(
                    dataMinY: dataMinY, dataMaxY: dataMaxY,
                    labels: (min: minstr, max: maxstr), insert: padding, distance: 0
                )
                var minStrSize = CGSize.zero
                if let y = positions.min {
                    UIGraphicsPushContext(ctx)
                    minStrSize = drawText(minstr, point: CGPoint(x: minx, y: y), anchor: .maxxcentery, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
                    UIGraphicsPopContext()
                    ctx.strokePath()
                }
                var maxStrSize = CGSize.zero
                if let y = positions.max {
                    UIGraphicsPushContext(ctx)
                    maxStrSize = drawText(maxstr, point: CGPoint(x: maxx, y: y), anchor: .maxxcentery, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
                    UIGraphicsPopContext()
                    ctx.strokePath()
                }
                
                ctx.saveGState()
                let pointMin = ptPointFromPoint(point: .init(x: 0, y: dataMinY))
                ctx.setLineWidth(1)
                ctx.setStrokeColor(UIColor(red: 196/255.0, green: 196/255.0, blue: 196/255.0, alpha: 1.0).withAlphaComponent(0.5).cgColor)
                ctx.setLineDash(phase: 0, lengths: [6,3])
                var startPoint = CGPoint.init(x: chartModel.chartContentInsert.left, y: pointMin.y)
                var endPoint = CGPoint.init(x: layer.bounds.width-chartModel.chartContentInsert.right-minStrSize.width+offset, y: pointMin.y)
                ctx.move(to: startPoint)
                ctx.addLine(to: endPoint)
                ctx.strokePath()
                
                let pointMax = ptPointFromPoint(point: .init(x: 0, y: dataMaxY))
                startPoint = CGPoint.init(x: chartModel.chartContentInsert.left, y: pointMax.y)
                endPoint = CGPoint.init(x: layer.bounds.width-chartModel.chartContentInsert.right-maxStrSize.width+offset, y: pointMax.y)
                ctx.move(to: startPoint)
                ctx.addLine(to: endPoint)
                ctx.strokePath()
                
                ctx.restoreGState()
                break
            case .right(let color, let font, let offset, let padding, let backgroundColor, let radius):
                let formatMaxMin = chartView.delegate?.lineChartViewRightAxisDataMaxMinFormatStr?(
                    chartView: chartView,
                    min: dataMinY,
                    max: dataMaxY,
                    color: color,
                    font: font
                )
                let minx = layer.bounds.width - chartModel.chartContentInsert.right+offset
                let minstr = formatMaxMin?.min ?? NSAttributedString(string: "\(dataMinY)", attributes: [.foregroundColor:color,.font:font])
                let maxx = layer.bounds.width - chartModel.chartContentInsert.right+offset
                let maxstr = formatMaxMin?.max ?? NSAttributedString(string: "\(dataMaxY)", attributes: [.foregroundColor:color,.font:font])
                let positions = rightAxisDataMaxMinDrawY(
                    dataMinY: dataMinY, dataMaxY: dataMaxY,
                    labels: (min: minstr, max: maxstr), insert: padding, distance: 0
                )
                if let y = positions.min {
                    UIGraphicsPushContext(ctx)
                    _ = drawText(minstr, point: CGPoint(x: minx, y: y), anchor: .minxcentery, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
                    UIGraphicsPopContext()
                    ctx.strokePath()
                }
                if let y = positions.max {
                    UIGraphicsPushContext(ctx)
                    _ = drawText(maxstr, point: CGPoint(x: maxx, y: y), anchor: .minxcentery, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
                    UIGraphicsPopContext()
                    ctx.strokePath()
                }
                
                ctx.saveGState()
                let pointMin = ptPointFromPoint(point: .init(x: 0, y: dataMinY))
                ctx.setLineWidth(1)
                ctx.setStrokeColor(UIColor(red: 196/255.0, green: 196/255.0, blue: 196/255.0, alpha: 1.0).withAlphaComponent(0.5).cgColor)
                ctx.setLineDash(phase: 0, lengths: [6,3])
                var startPoint = CGPoint.init(x: chartModel.chartContentInsert.left, y: pointMin.y)
                var endPoint = CGPoint.init(x: layer.bounds.width-chartModel.chartContentInsert.right+offset, y: pointMin.y)
                ctx.move(to: startPoint)
                ctx.addLine(to: endPoint)
                ctx.strokePath()
                
                let pointMax = ptPointFromPoint(point: .init(x: 0, y: dataMaxY))
                startPoint = CGPoint.init(x: chartModel.chartContentInsert.left, y: pointMax.y)
                endPoint = CGPoint.init(x: layer.bounds.width-chartModel.chartContentInsert.right+offset, y: pointMax.y)
                ctx.move(to: startPoint)
                ctx.addLine(to: endPoint)
                ctx.strokePath()
                
                ctx.restoreGState()
                break
        default:break
        }
    }
    

    
    /// 读取模型保存的窗口原始数据平均值，按配置绘制右侧标签与虚线，两者使用平均值对应的真实屏幕 Y。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    private func drawAxisDataAverageLabel(ctx: CGContext) {
        guard let average = chartModel.lineModel.visibleAverageY else { return }
        let lineY = ptPointFromPoint(point: .init(x: 0, y: average)).y

        switch chartModel.rightAxisDataAvarageStyle {
        case .left(let color, let font, let offset, let padding, let backgroundColor, let radius):
            let x = layer.bounds.width-chartModel.chartContentInsert.right+offset
            let text = chartView.delegate?.lineChartViewRightAxisDataAverageFormatStr?(
                chartView: chartView,
                value: average,
                color: color,
                font: font
            ) ?? NSAttributedString(
                string: String(format: "%.1f", average),
                attributes: [.foregroundColor: color, .font: font]
            )
            UIGraphicsPushContext(ctx)
            let size = drawText(text, point: CGPoint(x: x, y: lineY), anchor: .maxxcentery, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
            UIGraphicsPopContext()
            ctx.saveGState()
            ctx.setLineWidth(1)
            ctx.setStrokeColor(UIColor(white: 0.77, alpha: 0.5).cgColor)
            ctx.setLineDash(phase: 0, lengths: [6, 3])
            ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: lineY))
            ctx.addLine(to: CGPoint(x: x-size.width, y: lineY))
            ctx.strokePath()
            ctx.restoreGState()
        case .right(let color, let font, let offset, let padding, let backgroundColor, let radius):
            let x = layer.bounds.width-chartModel.chartContentInsert.right+offset
            let text = chartView.delegate?.lineChartViewRightAxisDataAverageFormatStr?(
                chartView: chartView,
                value: average,
                color: color,
                font: font
            ) ?? NSAttributedString(
                string: String(format: "%.1f", average),
                attributes: [.foregroundColor: color, .font: font]
            )
            UIGraphicsPushContext(ctx)
            drawText(text, point: CGPoint(x: x, y: lineY), anchor: .minxcentery, backgroundColor: backgroundColor, cornerRadius: radius, padding: padding)
            UIGraphicsPopContext()
            ctx.saveGState()
            ctx.setLineWidth(1)
            ctx.setStrokeColor(UIColor(white: 0.77, alpha: 0.5).cgColor)
            ctx.setLineDash(phase: 0, lengths: [6, 3])
            ctx.move(to: CGPoint(x: chartModel.chartContentInsert.left, y: lineY))
            ctx.addLine(to: CGPoint(x: layer.bounds.width-chartModel.chartContentInsert.right, y: lineY))
            ctx.strokePath()
            ctx.restoreGState()
        default:
            break
        }
    }

    /// 按实际富文本的高度和上下内边距摆放 Max、Min 标签。空间不足时先缩小间距，再按可用高度隐藏无法容纳的标签。
    /// - Parameters:
    ///   - dataMinY: 原始最小 Y 值。
    ///   - dataMaxY: 原始最大 Y 值。
    ///   - labels: 实际将绘制的两段富文本。
    ///   - insert: 文本背景的内边距。
    ///   - distance: 期望保留的最小间距，单位为点。
    /// - Returns: 最小值和最大值标签各自的中心 Y。不绘制的标签为 nil；两者单独能放入但无法共存时保留 Max。
    func rightAxisDataMaxMinDrawY(
        dataMinY: Double,
        dataMaxY: Double,
        labels: (min: NSAttributedString, max: NSAttributedString),
        insert: UIEdgeInsets,
        distance: CGFloat
    ) -> (min: CGFloat?, max: CGFloat?) {
        let minY = ptPointFromPoint(point: CGPoint(x: 0, y: dataMinY)).y
        let maxY = ptPointFromPoint(point: CGPoint(x: 0, y: dataMaxY)).y
        let verticalPadding = insert.top + insert.bottom
        let minHeight = labels.min.size().height + verticalPadding
        let maxHeight = labels.max.size().height + verticalPadding
        let top = chartModel.chartContentInsert.top
        let bottom = layer.bounds.height - chartModel.chartContentInsert.bottom
        let availableHeight = bottom - top

        /// 将屏幕 Y 限制到给定高度可完整显示的位置。高度不合法或超过绘图区时返回 nil。
        func boundedCenter(_ y: CGFloat, height: CGFloat) -> CGFloat? {
            guard height > 0, height <= availableHeight else { return nil }
            let centerY = y.isFinite ? y : (top + bottom) * 0.5
            return min(max(centerY, top + height * 0.5), bottom - height * 0.5)
        }

        let minCenter = boundedCenter(minY, height: minHeight)
        let maxCenter = boundedCenter(maxY, height: maxHeight)
        guard let minCenter, let maxCenter else { return (minCenter, maxCenter) }

        let spareHeight = availableHeight - minHeight - maxHeight
        guard spareHeight >= 0 else { return (nil, maxCenter) }
        let spacing = (minHeight + maxHeight) * 0.5 + min(distance, spareHeight)
        guard minCenter - maxCenter < spacing else { return (minCenter, maxCenter) }

        let preferredMax = (minCenter + maxCenter - spacing) * 0.5
        let adjustedMax = min(max(preferredMax, top + maxHeight * 0.5), bottom - minHeight * 0.5 - spacing)
        return (adjustedMax + spacing, adjustedMax)
    }

    /// 调用水平参考线的富文本代理。代理未提供实现时，使用传入字体和颜色将 Y 值格式化为一位小数。
    /// - Parameters:
    ///   - line: 水平参考线配置，包含数据 Y 值及线条和标签样式。
    ///   - color: 此处采用的前景色，或提供给格式化代理的默认颜色。
    ///   - font: 直接绘制文字或交给代理作为默认值的字体。
    func horizontalLineAttributedText(_ line: HorizontalLine, color: UIColor, font: UIFont) -> NSAttributedString {
        if let text = chartView.delegate?.lineChartViewHLineFormatAttributeStr?(
            chartView: chartView,
            y: line.y,
            color: color,
            font: font
        ) {
            return text
        }
        return NSAttributedString(
            string: String(format: "%.1f", line.y),
            attributes: [.foregroundColor: color, .font: font]
        )
    }

    /// 从参考线的标签样式读取颜色和字体，再通过格式化入口生成富文本。无样式时返回无附加属性的默认文字。
    /// - Parameters:
    ///   - line: 水平参考线配置，包含数据 Y 值及线条和标签样式。
    func horizontalLineAttributedText(_ line: HorizontalLine) -> NSAttributedString {
        switch line.lableStyle {
        case .top(let color, let font, _, _, _, _),
             .bottom(let color, let font, _, _, _, _),
             .left(let color, let font, _, _, _, _),
             .right(let color, let font, _, _, _, _):
            return horizontalLineAttributedText(line, color: color, font: font)
        case .none:
            return NSAttributedString(string: String(format: "%.1f", line.y))
        }
    }

    /// 用数组首尾参考线的富文本高度和标签间距调整中心 Y，返回较小和较大 Y 值各自的屏幕位置。数组为空时返回 (0, 0)。
    /// - Parameters:
    ///   - distance: 参考线标签之间期望保留的最小间距，单位为点。
    /// - Returns: 最小和最大参考线标签的屏幕中心 Y 坐标。
    func horizontalLinesMaxMinDrawY(distance:Double)->(Double,Double){
        guard let firstLine = chartModel.horizontalLines.first,let lastLine = chartModel.horizontalLines.last else{return (0,0)}
        let minLine = firstLine.y < lastLine.y ? firstLine : lastLine
        let maxLine = firstLine.y < lastLine.y ? lastLine : firstLine
        let minText = horizontalLineAttributedText(minLine)
        let maxText = horizontalLineAttributedText(maxLine)
        let minHeight = minText.size().height + minLine.lableStyle.labelPadding.top + minLine.lableStyle.labelPadding.bottom
        let maxHeight = maxText.size().height + maxLine.lableStyle.labelPadding.top + maxLine.lableStyle.labelPadding.bottom

        let dataMinY = minLine.y
        let dataMaxY = maxLine.y
        var miny = ptPointFromPoint(point: .init(x: 0, y: dataMinY)).y
        var maxy = ptPointFromPoint(point: .init(x: 0, y: dataMaxY)).y
        let minAllowedY = chartModel.chartContentInsert.top + maxHeight * 0.5
        let maxAllowedY = layer.bounds.height - chartModel.chartContentInsert.bottom - minHeight * 0.5
        let requiredDistance = maxHeight * 0.5 + minHeight * 0.5 + distance

        maxy = max(maxy, minAllowedY)
        miny = min(miny, maxAllowedY)
        if miny - maxy < requiredDistance {
            let center = (miny + maxy) * 0.5
            maxy = center - requiredDistance * 0.5
            miny = center + requiredDistance * 0.5
            if maxy < minAllowedY {
                let shift = minAllowedY - maxy
                maxy += shift
                miny += shift
            }
            if miny > maxAllowedY {
                let shift = miny - maxAllowedY
                maxy -= shift
                miny -= shift
            }
        }
        return (miny,maxy)
    }
}

// MARK: - Tooltip Rendering

extension LineChartDrawer {

    /// 绘制以 center 为中心的圆角详情背景。size 和 cornerRadius 使用屏幕点，文字由调用方另行绘制。
    /// - Parameters:
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    ///   - center: 背景或内容中心在绘图坐标中的位置。
    ///   - size: 详情框外接矩形的宽高，单位为点。
    ///   - backgroundColor: 圆角详情框的填充色。
    ///   - cornerRadius: 圆角半径，单位为点。
    func drawTooltip(
        ctx: CGContext,
        center: CGPoint,
        size: CGSize,
        backgroundColor: UIColor = UIColor.black.withAlphaComponent(0.6),
        cornerRadius: CGFloat = 6
    ) {
        
        // 1️⃣ 根据 center + size 计算 rect
        let rect = CGRect(
            x: center.x - size.width / 2,
            y: center.y - size.height / 2,
            width: size.width,
            height: size.height
        )
        
        // 2️⃣ 半透明背景
        let path = UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius)
        ctx.setFillColor(backgroundColor.cgColor)
        ctx.addPath(path.cgPath)
        ctx.fillPath()
        
    }
}

// MARK: - Drawing Utilities

extension LineChartDrawer {

    /// 在当前 UIKit 上下文中按锚点绘制富文本，可选择带内边距的圆角背景。
    /// - Parameters:
    ///   - text: 已包含字体和颜色等属性的文字。
    ///   - point: 屏幕坐标中的锚点。
    ///   - anchor: 背景框的哪一部分对齐到 point。
    ///   - backgroundColor: 背景色，nil 时不填充。
    ///   - cornerRadius: 圆角半径，缺省时使用背景高度的一半。
    ///   - padding: 文字与背景四边之间的距离，单位为点。
    ///   - clampToChartContent: 是否沿 Y 方向调整位置以靠近绘图区边界。
    /// - Returns: 含内边距的背景框尺寸，单位为点。
    func drawText(
        _ text: NSAttributedString,
        point: CGPoint,
        anchor: TextDrawAnchor,
        backgroundColor: UIColor? = nil,
        cornerRadius:CGFloat? = nil,
        padding: UIEdgeInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0),
        clampToChartContent: Bool = true
    )->CGSize {
        // 1. 计算文本大小
        let textSize = text.size()
        
        // 2. 计算带内边距的背景大小
        let backgroundSize = CGSize(
            width: textSize.width + padding.left + padding.right,
            height: textSize.height + padding.top + padding.bottom
        )
        
        // 3. 根据锚点计算背景的绘制原点
        var backgroundOrigin: CGPoint
        switch anchor {
        case .minxminy:
            backgroundOrigin = point
        case .maxxminy:
            backgroundOrigin = CGPoint(
                x: point.x - backgroundSize.width,
                y: point.y
            )
        case .minxmaxy:
            backgroundOrigin = CGPoint(
                x: point.x,
                y: point.y - backgroundSize.height
            )
        case .maxxmaxy:
            backgroundOrigin = CGPoint(
                x: point.x - backgroundSize.width,
                y: point.y - backgroundSize.height
            )
        case .centerxminy:
            backgroundOrigin = CGPoint(
                x: point.x - backgroundSize.width * 0.5,
                y: point.y
            )
        case .minxcentery:
            backgroundOrigin = CGPoint(
                x: point.x,
                y: point.y - backgroundSize.height * 0.5
            )
        case .maxxcentery:
            backgroundOrigin = CGPoint(
                x: point.x - backgroundSize.width,
                y: point.y - backgroundSize.height * 0.5
            )
        case .centerxmaxy:
            backgroundOrigin = CGPoint(
                x: point.x - backgroundSize.width * 0.5,
                y: point.y - backgroundSize.height
            )
        case .center:
            backgroundOrigin = CGPoint(
                x: point.x - backgroundSize.width * 0.5,
                y: point.y - backgroundSize.height * 0.5
            )
        }
        if clampToChartContent {
            if backgroundOrigin.y<chartModel.chartContentInsert.top{
                backgroundOrigin.y = chartModel.chartContentInsert.top
            }
            if backgroundOrigin.y+backgroundSize.height>layer.bounds.height-chartModel.chartContentInsert.bottom{
                backgroundOrigin.y = layer.bounds.height-chartModel.chartContentInsert.bottom-backgroundSize.height
            }
        }
        
        // 4. 创建背景绘制区域
        let backgroundRect = CGRect(origin: backgroundOrigin, size: backgroundSize)
        
        
        // 5. 如果有背景色，绘制圆角背景 - 自动计算圆角半径
        if let bgColor = backgroundColor {
            // 自动计算圆角半径：使用背景高度的一半（胶囊形状）
            var corner = backgroundSize.height / 2
            if let cornerRadius = cornerRadius{
                corner = cornerRadius
            }
            let path = UIBezierPath(roundedRect: backgroundRect, cornerRadius: corner)
            bgColor.setFill()
            path.fill()
        }
        
        // 6. 计算文本绘制位置（在背景内部居中）
        let textOrigin = CGPoint(
            x: backgroundOrigin.x + padding.left,
            y: backgroundOrigin.y + padding.top
        )
        
        // 7. 绘制文本
        text.draw(in: CGRect(origin: textOrigin, size: textSize))
        return backgroundSize
    }
    
    /// 用 X、Y 轴范围和内容内边距将数据坐标线性转换为图层坐标。Y 向下递增，超出数据窗口的点可映射到内容区外。
    /// - Parameters:
    ///   - point: 数据坐标中的 X、Y 值，将依据当前窗口转换成图层坐标。
    /// - Returns: 换算后的图层坐标，屏幕 Y 轴向下增长。
    func ptPointFromPoint(point:CGPoint)->CGPoint{
        let x = chartModel.chartContentInsert.left+(point.x - chartModel.minX)/(chartModel.maxX-chartModel.minX)*(layer.bounds.width - chartModel.chartContentInsert.left - chartModel.chartContentInsert.right)
        let y = layer.bounds.height - (chartModel.chartContentInsert.bottom+(point.y - chartModel.minY)/(chartModel.maxY-chartModel.minY)*(layer.bounds.height - chartModel.chartContentInsert.bottom - chartModel.chartContentInsert.top))
        return .init(x: x, y: y)
    }
    
    /// 指定使用文字或背景框的哪个位置对齐传入的屏幕点。
    enum TextDrawAnchor{
        /// 左上角。
        case minxminy
        /// 右上角。
        case maxxminy
        /// 左下角。
        case minxmaxy
        /// 右下角。
        case maxxmaxy
        /// 顶边中点。
        case centerxminy
        /// 左边中点。
        case minxcentery
        /// 右边中点。
        case maxxcentery
        /// 底边中点。
        case centerxmaxy
        /// 中心。
        case center
    }
    
}

// MARK: - Axis Step Data Processing

extension LineChartDrawer{
    
    /// 依据日历将 Unix 秒值对齐到指定时间单位，再按日历推进。全宽模式会根据两侧内边距扩大范围。
    /// 非有限端点、倒序或零跨度、非正步长返回空数组；生成的时间戳从早到晚排列。
    /// - Parameters:
    ///   - start: 起始 Unix 时间戳，单位为秒。
    ///   - end: 结束 Unix 时间戳，单位为秒。
    ///   - step: 日历步进的单位和每次前进的数量。
    ///   - calendar: 负责日历边界、时区及步进规则的日历。
    /// - Returns: 按时间升序排列的 Unix 秒值，参数无效时为空。
    func alignedTimestamps(
        start: TimeInterval,
        end: TimeInterval,
        step: TimeIntervalStep,
        calendar: Calendar = .current
    ) -> [TimeInterval] {
        guard start.isFinite, end.isFinite, start < end, step.value > 0 else { return [] }
        let model = chartView.chartModel
        let insets = model.chartContentInsert
        let contentWidth = chartView.bounds.width - insets.left - insets.right
        let secondsPerPoint = model.horizontalAxisFullFrame && contentWidth > 0 ? (end - start) / contentWidth : 0
        let startDate = Date(timeIntervalSince1970: start - secondsPerPoint * insets.left)
        let endDate = Date(timeIntervalSince1970: end + secondsPerPoint * insets.right)

        var current: Date?

        switch step {

        case .minutes(let m):
            var comps = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: startDate)
            if let minute = comps.minute {
                let r = minute % m
                comps.minute = r == 0 ? minute : minute + (m - r)
            }
            comps.second = 0
            current = calendar.date(from: comps)

        case .hours(let h):
            var comps = calendar.dateComponents([.year, .month, .day, .hour], from: startDate)
            if let hour = comps.hour {
                let r = hour % h
                comps.hour = r == 0 ? hour : hour + (h - r)
            }
            comps.minute = 0
            comps.second = 0
            current = calendar.date(from: comps)

        case .days(let d):
            var comps = calendar.dateComponents([.year, .month, .day], from: startDate)
            if let day = comps.day {
                let r = (day - 1) % d
                comps.day = r == 0 ? day : day + (d - r)
            }
            comps.hour = 0
            comps.minute = 0
            comps.second = 0
            current = calendar.date(from: comps)

        case .months(let m):
            var comps = calendar.dateComponents([.year, .month], from: startDate)
            if let month = comps.month {
                let r = (month - 1) % m
                comps.month = r == 0 ? month : month + (m - r)
            }
            comps.day = 1
            comps.hour = 0
            comps.minute = 0
            comps.second = 0
            current = calendar.date(from: comps)
        }

        guard var date = current else { return [] }

        // 如果对齐时间仍然早于 start，推进一个 step
        while date < startDate {
            date = calendar.date(byAdding: step.calendarComponent, value: step.value, to: date)!
        }

        var result: [TimeInterval] = []
        // 左右各保留一个相邻刻度，越出控件的部分由系统裁剪。
        if let previous = calendar.date(byAdding: step.calendarComponent, value: -step.value, to: date) {
            result.append(previous.timeIntervalSince1970)
        }
        while date <= endDate {
            result.append(date.timeIntervalSince1970)
            date = calendar.date(byAdding: step.calendarComponent, value: step.value, to: date)!
        }
        result.append(date.timeIntervalSince1970)

        return result
    }
}

/// 日历刻度的步长。关联值表示每次推进的日历单位数量，生成刻度时要求为正数。
public enum TimeIntervalStep {
    /// 以分钟为单位对齐和推进。
    case minutes(Int)   // 5、10、30
    /// 以小时为单位对齐和推进。
    case hours(Int)     // 1、2…
    /// 以月内日期为基准对齐，按日历天推进。
    case days(Int)      // 1
    /// 以年内月份为基准对齐，从月初按日历月推进。
    case months(Int)    // 1
}

extension TimeIntervalStep {
    /// 将步长映射为 Calendar 的分钟、小时、日或月组件，供时间轴推进使用。
    var calendarComponent: Calendar.Component {
        switch self {
        case .minutes: return .minute
        case .hours:   return .hour
        case .days:    return .day
        case .months:  return .month
        }
    }

    /// 读取步长包含的整数数值。刻度生成入口会检查其是否为正数。
    var value: Int {
        switch self {
        case .minutes(let v),
             .hours(let v),
             .days(let v),
             .months(let v):
            return v
        }
    }
}

private extension CGPath {
    /// 在描边路径中查找指定 X 上第一个落入绘图区的交点。各子路径独立，避免把 Gap 两侧连接起来。
    /// - Parameters:
    ///   - x: 绘图坐标中的 X 值，单位为点。
    ///   - visibleY: 接受交点的屏幕 Y 值闭区间。
    /// - Returns: 垂直线和曲线路径在指定 Y 范围内的交点纵坐标，找不到时为 nil。
    func intersectionY(atX x: CGFloat, within visibleY: ClosedRange<CGFloat>) -> CGFloat? {
        var previous: CGPoint?
        var intersection: CGFloat?
        let tolerance: CGFloat = 0.0001

        applyWithBlock { pointer in
            guard intersection == nil else { return }
            let element = pointer.pointee
            if element.type == .moveToPoint {
                previous = element.points[0]
                return
            }
            guard element.type == .addLineToPoint || element.type == .addCurveToPoint else { return }

            let isCubic = element.type == .addCurveToPoint
            let end = element.points[isCubic ? 2 : 0]
            defer { previous = end }
            guard let start = previous,
                  x >= min(start.x, end.x) - tolerance,
                  x <= max(start.x, end.x) + tolerance else { return }

            let y: CGFloat
            if start.x == end.x {
                if visibleY.contains(start.y) {
                    intersection = start.y
                    return
                }
                y = min(max(start.y, visibleY.lowerBound), visibleY.upperBound)
                // 同 X 的线段可能沿中线经过整个绘图区，端点也可能都在可视区外。
                if isCubic {
                    let segment = CGMutablePath()
                    segment.move(to: start)
                    segment.addCurve(to: end, control1: element.points[0], control2: element.points[1])
                    let bounds = segment.boundingBoxOfPath
                    guard bounds.minY <= y, y <= bounds.maxY else { return }
                } else {
                    guard min(start.y, end.y) <= y, y <= max(start.y, end.y) else { return }
                }
            } else if abs(x - start.x) <= tolerance {
                y = start.y
            } else if abs(x - end.x) <= tolerance {
                y = end.y
            } else if isCubic {
                y = cubicIntersectionY(atX: x, from: start, to: end, control1: element.points[0], control2: element.points[1])
            } else {
                let fraction = (x - start.x) / (end.x - start.x)
                y = start.y + fraction * (end.y - start.y)
            }
            // 边界上的贝塞尔交点可能因浮点误差轻微越界，容差内接纳并限幅，避免圆点闪烁。
            if y >= visibleY.lowerBound - tolerance,
               y <= visibleY.upperBound + tolerance {
                intersection = min(max(y, visibleY.lowerBound), visibleY.upperBound)
            }
        }
        return intersection
    }

    /// 绘制器将三次曲线控制点的 X 限制在段端点之间，可用二分求横坐标对应的曲线参数。
    /// - Parameters:
    ///   - x: 绘图坐标中的 X 值，单位为点。
    ///   - start: 线段起点的屏幕坐标。
    ///   - end: 线段终点的屏幕坐标。
    ///   - control1: 三次贝塞尔曲线靠近起点的控制点。
    ///   - control2: 三次贝塞尔曲线靠近终点的控制点。
    /// - Returns: 该横坐标对应的贝塞尔曲线屏幕 Y 值。
    private func cubicIntersectionY(
        atX x: CGFloat, from start: CGPoint, to end: CGPoint, control1: CGPoint, control2: CGPoint
    ) -> CGFloat {
        func coordinate(_ start: CGFloat, _ first: CGFloat, _ second: CGFloat, _ end: CGFloat, at t: CGFloat) -> CGFloat {
            // de Casteljau 求值：常量坐标保持精确，避免多项式权重求和导致水平线抖动。
            let a = start + (first - start) * t
            let b = first + (second - first) * t
            let c = second + (end - second) * t
            let d = a + (b - a) * t
            let e = b + (c - b) * t
            return d + (e - d) * t
        }

        var lower: CGFloat = 0
        var upper: CGFloat = 1
        let increasesX = start.x < end.x
        for _ in 0..<32 {
            let mid = (lower + upper) * 0.5
            let currentX = coordinate(start.x, control1.x, control2.x, end.x, at: mid)
            if currentX == x {
                return coordinate(start.y, control1.y, control2.y, end.y, at: mid)
            }
            if (currentX < x) == increasesX {
                lower = mid
            } else {
                upper = mid
            }
        }
        return coordinate(start.y, control1.y, control2.y, end.y, at: (lower + upper) * 0.5)
    }
}

/// 绘制器内部的日期格式化工具，供详情框和底部首尾标签共用。
private enum LineChartDateFormatter {
    /// 按传入的 DateFormatter 模板将 Unix 秒时间戳格式化，使用格式化器的默认日历、时区和区域设置。
    /// - Parameters:
    ///   - timestamp: 待格式化的 Unix 时间戳，单位为秒。
    ///   - format: 日期格式模板。
    /// - Returns: 按给定日期模板格式化的文本。
    static func string(from timestamp: TimeInterval, format: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = format
        return formatter.string(from: Date(timeIntervalSince1970: timestamp))
    }
}
