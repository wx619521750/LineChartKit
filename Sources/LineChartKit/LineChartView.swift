//
//  LineChartView.swift
//  ChartTest
//
//  Created by Carlo on 1/13/26.
//

import UIKit

@objc public protocol LineChartViewDelegate:NSObjectProtocol{
    /// 首次绘制及日期模式变化时，报告当前 mode。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - mode: 要处理的日期档位。
    @objc optional func lineChartViewDateModeChanged(chartView:LineChartView,mode:DateMode)
    /// 首次绘制及范围变化时，报告实际的窗口 X 范围。时间图使用 Unix 秒，范围可包含中线留白。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - min: 窗口左端的数据 X 值，时间图使用 Unix 秒。
    ///   - max: 窗口右端的数据 X 值，时间图使用 Unix 秒。
    @objc optional func lineChartViewXRangeChanged(chartView:LineChartView,min:Double,max:Double)
    /// 用户交互改变窗口范围时即时触发，供调用方同步其他图表。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - min: 窗口左端的数据 X 值，时间图使用 Unix 秒。
    ///   - max: 窗口右端的数据 X 值，时间图使用 Unix 秒。
    @objc optional func lineChartViewXRangeChangedByUserInteraction(chartView:LineChartView,min:Double,max:Double)
    /// 用户操作首次到达 X 轴跨度限制时调用。离开限制后再次到达时可重新触发。
    /// - Parameters:
    ///   - chartView: 产生回调的图表视图。
    ///   - limit: 到达的是最小跨度还是最大跨度。
    ///   - width: 触达时的实际 X 轴窗口跨度，时间图使用秒。
    @objc optional func lineChartViewXRangeLimitReached(chartView: LineChartView, limit: XRangeLimit, width: Double)
    /// 首次绘制及范围变化时，报告应用固定或自适应策略后的 Y 轴边界。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - min: 最小数据 Y 值，单位与数据源一致。
    ///   - max: 最大数据 Y 值，单位与数据源一致。
    @objc optional func lineChartViewYRangeChanged(chartView:LineChartView,min:Double,max:Double)
    /// 为数据 Y 值指定的水平参考线返回富文本，color 和 font 是配置提供的默认样式。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - y: 参考线所在的数据 Y 值。
    ///   - color: 由当前标签样式提供的默认文字颜色。
    ///   - font: 由当前标签样式提供的默认字体。
    /// - Returns: 绘制在水平参考线旁的标签富文本。
    @objc optional func lineChartViewHLineFormatAttributeStr(chartView:LineChartView,y:Double,color:UIColor,font:UIFont)->NSAttributedString
    /// 格式化当前绘制点的最小和最大 Y 值。返回富文本的实际尺寸用于标签避让。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - min: 最小数据 Y 值，单位与数据源一致。
    ///   - max: 最大数据 Y 值，单位与数据源一致。
    ///   - color: 由当前标签样式提供的默认文字颜色。
    ///   - font: 由当前标签样式提供的默认字体。
    /// - Returns: 最大值和最小值各自的标签富文本。
    @objc optional func lineChartViewRightAxisDataMaxMinFormatStr(chartView:LineChartView,min:Double,max:Double,color:UIColor,font:UIFont)->MaxMinAttrModel
    /// 格式化当前窗口原始普通点的平均 Y 值，value 使用数据源的 Y 轴单位。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - value: 可视窗口内普通原始点的平均 Y 值。
    ///   - color: 由当前标签样式提供的默认文字颜色。
    ///   - font: 由当前标签样式提供的默认字体。
    /// - Returns: 绘制于右轴旁的平均值标签富文本。
    @objc optional func lineChartViewRightAxisDataAverageFormatStr(chartView:LineChartView,value:Double,color:UIColor,font:UIFont)->NSAttributedString
    /// 格式化给定轴方向和数据刻度值的富文本，返回 nil 时使用默认内容。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - direction: 生成标签的坐标轴方向。
    ///   - value: 用于当前计算或标签格式化的轴数据值。
    ///   - color: 由当前标签样式提供的默认文字颜色。
    ///   - font: 由当前标签样式提供的默认字体。
    /// - Returns: 自定义轴标签富文本，返回 nil 时使用默认标签。
    @objc optional func lineChartViewAxisGraduationFormatStr(chartView:LineChartView,direction:AxisDirection,value:Double,color:UIColor,font:UIFont)->NSAttributedString?
    /// 格式化底部窗口端点的标签。时间图的 x 为 Unix 秒，颜色和字体取自标签样式。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - x: 需要格式化的数据 X 值，时间图使用 Unix 秒。
    ///   - color: 由当前标签样式提供的默认文字颜色。
    ///   - font: 由当前标签样式提供的默认字体。
    /// - Returns: 窗口端点标签的富文本。
    @objc optional func lineChartViewBottomAxisMaxMinFormatStr(chartView:LineChartView,x:Double,color:UIColor,font:UIFont)->NSAttributedString
    /// 格式化底部浮动日期或年份。x 为该日或该年的起始 Unix 秒，返回 nil 时使用默认富文本。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - x: 标签所在的日期或年份起点，使用 Unix 秒。
    ///   - mode: 要处理的日期档位。
    ///   - color: 由当前标签样式提供的默认文字颜色。
    ///   - font: 由当前标签样式提供的默认字体。
    /// - Returns: 自定义浮动日期或年份富文本，返回 nil 时使用默认标签。
    @objc optional func lineChartViewBottomAxisFlowDateFormatStr(
        chartView: LineChartView, x: Double, mode: DateMode, color: UIColor, font: UIFont
    ) -> NSAttributedString?

    /// 按给定窗口的起止 X 值生成日期刻度及日期模板。未实现或返回 nil 时使用默认刻度。
    /// - Parameters:
    ///   - chartView: 发起调用的图表视图。
    ///   - minX: 窗口左端的 Unix 秒值。
    ///   - maxX: 窗口右端的 Unix 秒值。
    /// - Returns: 自定义日期刻度及日期格式，返回 nil 时使用默认刻度。
    @objc optional func lineChartViewDateAdaptStamps(chartView:LineChartView,minX:Double,maxX:Double)->DateAdaptStampsModel?

    /// 为普通详情框和中线气泡提供 X、Y 富文本及可选图标。
    /// - Parameters:
    ///   - chartView: 请求格式化的图表。
    ///   - x: 普通模式的选中点或中线模式的曲线交点的 X 值，时间图中为 Unix 秒。
    ///   - y: 普通模式的选中点或中线模式的曲线交点的 Y 值。
    ///   - color: 详情的默认文字颜色。
    ///   - font: 详情的默认字体。
    /// - Returns: 选中详情。代理未实现时使用默认文字。
    @objc optional func lineChartViewSelectionDetailText(
        chartView: LineChartView, x: Double, y: Double, color: UIColor, font: UIFont
    ) -> ChartSelectionDetail

}


@objcMembers public class LineChartView: UIView,UIGestureRecognizerDelegate {
    /// 格式化和范围通知的接收方。视图使用弱引用，使用方负责代理的生命周期。
    public weak var delegate:LineChartViewDelegate? {
        didSet {
            if oldValue !== delegate {
                lastReportedState = nil
                setNeedsDisplay()
            }
        }
    }
    /// 上一次绘制后通知代理的范围和日期模式。为空时发送一组初始值。
    private var lastReportedState: (minX: CGFloat, maxX: CGFloat, minY: CGFloat, maxY: CGFloat, mode: DateMode)?
    /// 首次使用时绑定当前视图的绘制器。绘制与详情框位置计算共用该实例。
    private lazy var drawer = LineChartDrawer(chartView: self)
    /// 图表配置和数据。替换模型时重新处理数据，原地修改数据后可调用 reloadData。
    public var chartModel = ChartModel(){
        didSet{
            if oldValue !== chartModel { lastReportedState = nil }
            dealData()
        }
    }
    /// 共用触觉发生器，每个绘制帧最多播放一种中线反馈。
    private lazy var centerFeedback = UIImpactFeedbackGenerator(style: .light)
    private var pendingCenterVibration: CenterVibration?
    private var nextCenterVibrationTime: CFTimeInterval = 0
    private var dataLimitVibrationEndTime: CFTimeInterval = 0

    /// 捏合开始时的触点与 X 轴范围，作为整段缩放的固定基准。
    private var pinchStart = (location: CGPoint.zero, minX: CGFloat.zero, maxX: CGFloat.zero)
    /// 当前拖动是否从详情框中开始。为 true 时更新选点，否则平移窗口。
    private var isLabelPaning = false
    /// 中线吸附、双击和日期模式切换共用的过渡回调。
    private var rangeTransitionDisplayLink: CADisplayLink?
    /// 惯性滑动独立的逐帧回调。
    private var decelerationDisplayLink: CADisplayLink?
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
    /// 当前 X 轴过渡的起止窗口及计时参数。
    private var rangeTransition: XRangeTransition?

    private enum XRangeTransitionKind {
        case dateMode
        case doubleTap
        case centerSnap
    }

    private struct XRangeTransition {
        /// 动画开始时的可视窗口边界，时间图使用 Unix 秒。
        let start: (min: CGFloat, max: CGFloat)
        /// 动画结束时精确写入的窗口边界，时间图使用 Unix 秒。
        let target: (min: CGFloat, max: CGFloat)
        /// 动画开始的单调时钟时间，与显示链路时间戳处于同一时基。
        let startTime: CFTimeInterval
        /// 动画持续时间，单位为秒。
        let duration: CFTimeInterval
        /// 是否将动画引起的范围变化发送给交互代理。
        let isUserInteraction: Bool
        /// 区分日期切换、双击和吸附，决定末帧的后续处理。
        let kind: XRangeTransitionKind
    }

    /// 正在进行惯性或 X 轴过渡时为 true，用于处理触摸中断。
    private var hasHorizontalMotion: Bool {
        rangeTransitionDisplayLink != nil || decelerationDisplayLink != nil
    }
    /// 是否处于捏合中，作为采样缓存的输入。
    private var isPinchingChart = false

    // MARK: - Lifecycle and Rendering

    /// 图层绘制入口。先更新当前窗口的派生数据，再把图层、当前 CGContext 和模型交给绘制器。
    /// - Parameters:
    ///   - layer: 承载图表绘制结果的图层，其 bounds 用于坐标换算。
    ///   - ctx: 本帧的 Core Graphics 绘图上下文，使用图层本地坐标。
    public override func draw(_ layer: CALayer, in ctx: CGContext) {
        super.draw(layer, in: ctx)
        dealModels()
        drawer.draw(layer: layer, ctx: ctx, chartModel: chartModel)
    }

    /// 保留 UIView 的矩形绘制入口，图表内容由图层绘制回调准备并渲染。
    /// - Parameters:
    ///   - rect: UIKit 请求重绘的视图矩形。
    public override func draw(_ rect: CGRect) {
        super.draw(rect)
    }

    /// 触摸开始时停止惯性或吸附，并记录中线模式是否需在轻点确认后重新吸附。
    /// - Parameters:
    ///   - touches: 本次开始接触图表的触摸点集合。
    ///   - event: UIKit 传入的触摸事件，可能为空。
    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        shouldSnapAfterTap = chartModel.hasCenterCrossLine && hasHorizontalMotion
        stopHorizontalMotion()
        super.touchesBegan(touches, with: event)
    }

    /// 使用给定 frame 初始化视图，并安装点击、拖动和捏合手势。
    /// - Parameters:
    ///   - frame: 图表视图在父视图中的初始矩形，单位为点。
    public override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = false
        addTapGesture()
        setupPanGesture()
        setupPinchGesture()
    }

    /// 归档或 Storyboard 初始化入口。当前实现会触发 fatalError，应使用 init(frame:)。
    /// - Parameters:
    ///   - coder: Storyboard 或归档传入的解码器。当前视图只支持通过 init(frame:) 构建。
    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 视图释放时使 CADisplayLink 失效并清理动画状态。
    deinit {
        stopHorizontalMotion()
    }

    /// 本视图只识别横向为主的拖动。双击还要求启用双击行为且绘图区有效，其余手势允许开始。
    /// - Parameters:
    ///   - gestureRecognizer: 发起代理询问的手势识别器。
    /// - Returns: 允许当前手势开始时为 true。
    public override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if let tap = gestureRecognizer as? UITapGestureRecognizer, tap.view === self, tap.numberOfTapsRequired == 2 {
            return chartModel.doubleTapBehavior != .none && hasValidPlotSize
        }
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer,pan.view == self else {
            return true
        }
        let velocity = pan.velocity(in: self)
        // 横向滑动才触发
        return abs(velocity.x) > abs(velocity.y)
    }

    /// 仅启用双击时让单击等候双击识别，普通单击可继续立即响应。
    /// - Parameters:
    ///   - gestureRecognizer: 可能需要等待的手势识别器。
    ///   - otherGestureRecognizer: 可能需要先判定失败的手势识别器。
    /// - Returns: 启用双击且前者是单击、后者是双击时为 true。
    public func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRequireFailureOf otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        guard chartModel.doubleTapBehavior != .none,
              let tap = gestureRecognizer as? UITapGestureRecognizer, tap.view === self,
              let otherTap = otherGestureRecognizer as? UITapGestureRecognizer, otherTap.view === self else { return false }
        return tap.numberOfTapsRequired == 1 && otherTap.numberOfTapsRequired == 2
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

    /// 原地修改数据后重新排序、清除采样缓存并请求重绘，保留已设置的窗口。
    public func reloadData() {
        dealData()
    }
}

// MARK: - Data Processing

extension LineChartView {

    /// 排序原始点、清除缓存并请求重绘。窗口由模型在准备可视区时按需初始化。
    private func dealData() {
        pendingCenterVibration = nil
        if rangeTransition != nil { stopHorizontalMotion() }
        chartModel.prepareLoadedData()
        setNeedsDisplay()
    }

    /// 先由模型更新可视区统计和绘制点，再通知本帧的 X、Y 范围和日期模式。
    private func dealModels() {
        chartModel.prepareDrawingData(
            isPinching: isPinchingChart,
            allowsCenterSelection: hasValidPlotSize
        )
        playPendingCenterVibration()
        notifyDrawingState()
    }

    /// 首次发送全部值，后续只发送相较上次绘制发生变化的项。
    private func notifyDrawingState() {
        guard let delegate else { return }
        let previous = lastReportedState
        let state = (
            minX: chartModel.minX, maxX: chartModel.maxX,
            minY: chartModel.minY, maxY: chartModel.maxY, mode: chartModel.dateMode
        )
        lastReportedState = state
        if previous?.minX != state.minX || previous?.maxX != state.maxX {
            delegate.lineChartViewXRangeChanged?(chartView: self, min: state.minX, max: state.maxX)
        }
        if previous?.minY != state.minY || previous?.maxY != state.maxY {
            delegate.lineChartViewYRangeChanged?(chartView: self, min: state.minY, max: state.maxY)
        }
        if previous?.mode != state.mode {
            delegate.lineChartViewDateModeChanged?(chartView: self, mode: state.mode)
        }
    }

}

// MARK: - Visible Range

extension LineChartView {

    /// 从外部设置窗口，停止进行中的 X 轴过渡。
    /// - Parameters:
    ///   - min: 请求的左侧 X 值，时间图中为 Unix 秒。
    ///   - max: 请求的右侧 X 值，时间图中为 Unix 秒。
    /// 应用边界策略后，如范围变化则请求重绘并在绘制时通知代理。
    public func changeXRange(min:Double,max:Double){
        if rangeTransition != nil { stopHorizontalMotion() }
        updateXRange(min: min, max: max, isUserInteraction: false)
    }

    /// 应用手势或运动产生的 X 范围，变化时额外通知交互代理。
    /// - Parameters:
    ///   - min: 窗口左端的数据 X 值，时间图使用 Unix 秒。
    ///   - max: 窗口右端的数据 X 值，时间图使用 Unix 秒。
    private func changeXRangeByUserInteraction(min: Double, max: Double) {
        updateXRange(min: min, max: max, isUserInteraction: true)
    }

    /// 裁剪请求范围后写回模型，实际变化时请求重绘并回调，最后按窗口跨度检查日期模式。
    /// - Parameters:
    ///   - min: 窗口左端的数据 X 值，时间图使用 Unix 秒。
    ///   - max: 窗口右端的数据 X 值，时间图使用 Unix 秒。
    ///   - isUserInteraction: 是否将范围变化额外发送给用户交互代理。
    private func updateXRange(min: Double, max: Double, isUserInteraction: Bool) {
        let previousWidth = chartModel.maxX - chartModel.minX
        let previousX = chartModel.dataX(atHorizontalFraction: 0.5)
        let changed = chartModel.updateVisibleXRange(min: min, max: max)
        if isUserInteraction, changed {
            recordCenterVibration(from: previousX)
        } else if changed {
            pendingCenterVibration = nil
        }
        handleXRangeUpdate(changed: changed, previousWidth: previousWidth, isUserInteraction: isUserInteraction)
    }

    /// 对已写入模型的窗口统一处理刷新、通知和日期模式检查。
    /// - Parameters:
    ///   - changed: 模型中的可视窗口是否实际改变。
    ///   - previousWidth: 本次范围更新前的 X 轴跨度。
    ///   - isUserInteraction: 是否将范围变化额外发送给用户交互代理。
    private func handleXRangeUpdate(changed: Bool, previousWidth: CGFloat, isUserInteraction: Bool) {
        if changed {
            refreshAfterXRangeChange(previousWidth: previousWidth, isUserInteraction: isUserInteraction)
        }
        if chartModel.updateDateModeForVisibleRange(), !changed { setNeedsDisplay() }
    }

    /// 请求重绘，并即时通知交互范围及新触达的跨度限制。
    /// - Parameters:
    ///   - previousWidth: 本次范围更新前的 X 轴跨度。
    ///   - isUserInteraction: 是否发送用户交互相关代理回调。
    private func refreshAfterXRangeChange(previousWidth: CGFloat, isUserInteraction: Bool) {
        setNeedsDisplay()
        guard isUserInteraction, let delegate else { return }
        let model = chartModel
        let min = model.minX
        let max = model.maxX
        let limit = model.reachedXRangeLimit(from: previousWidth)
        delegate.lineChartViewXRangeChangedByUserInteraction?(chartView: self, min: min, max: max)
        if let limit, chartModel === model, model.minX == min, model.maxX == max, self.delegate === delegate {
            delegate.lineChartViewXRangeLimitReached?(chartView: self, limit: limit, width: Double(max - min))
        }
    }
    /// 切换日期模式。中线模式保持当前中线的 X 值，普通模式保持右端 X 值。
    /// - Parameters:
    ///   - mode: 要处理的日期档位。
    public func changeDateMode(mode: DateMode) {
        changeDateMode(mode: mode, isUserInteraction: false)
    }

    /// 从日期选择控件调用时，可将过渡中的 X 范围同时发送给交互代理。
    /// - Parameters:
    ///   - mode: 要处理的日期档位。
    ///   - isUserInteraction: 是否将范围变化额外发送给用户交互代理。
    public func changeDateMode(mode: DateMode, isUserInteraction: Bool) {
        let target = chartModel.dateModeXRange(mode)
        chartModel.dateMode = mode
        startRangeTransition(to: target, isUserInteraction: isUserInteraction)
    }

}

// MARK: - Tooltip Selection

extension LineChartView {

    /// 安装单击和双击识别器，分别处理选点和窗口缩放。
    private func addTapGesture(){
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        tap.delegate = self
        addGestureRecognizer(tap)
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap(_:)))
        doubleTap.numberOfTapsRequired = 2
        doubleTap.delegate = self
        addGestureRecognizer(doubleTap)
    }

    /// 把双击位置交给模型，按结果刷新并通知 X 范围和日期模式代理。
    /// - Parameters:
    ///   - gesture: 已识别的轻点手势，用于读取手指在图表中的位置。
    @objc private func handleDoubleTap(_ gesture: UITapGestureRecognizer) {
        guard chartModel.doubleTapBehavior != .none, hasValidPlotSize else { return }
        shouldSnapAfterTap = false
        stopHorizontalMotion()

        let position = horizontalPositionInPlot(at: gesture.location(in: self).x)
        guard let target = chartModel.doubleTapTarget(atHorizontalFraction: position.offset / position.width) else { return }
        chartModel.dateMode = target.mode
        startRangeTransition(to: target.range, isUserInteraction: true, kind: .doubleTap)
    }
    /// 单击切换中线气泡。普通模式优先关闭被命中的详情，否则选择最近绘制点。
    /// - Parameters:
    ///   - gesture: 已识别的轻点手势，用于读取手指在图表中的位置。
    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        let interruptedMotion = shouldSnapAfterTap || hasHorizontalMotion
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        if chartModel.hasCenterCrossLine {
            chartModel.toggleCenterTooltip()
            if interruptedMotion { startCenterSnap() }
            setNeedsDisplay()
            return
        }
        let location = gesture.location(in: self)
        guard !dismissTooltipIfNeeded(at: location) else { return }
        selectNearestItem(at: location)
    }

    /// 点击命中可见详情时清除原始点样式并重绘。返回 true 表示点击已处理。
    /// - Parameters:
    ///   - location: 手势在图表视图坐标系中的位置。
    /// - Returns: 本次轻点已用于关闭详情时为 true。
    private func dismissTooltipIfNeeded(at location: CGPoint) -> Bool {
        guard let item = chartModel.markedPointToDraw, case .circleWithBox = item.style,
              tooltipFrame(item).contains(location) else { return false }
        chartModel.clearSelection(for: item)
        setNeedsDisplay()
        return true
    }

    /// 将触点换算成数据 X，交给模型处理选中状态并刷新显示。
    /// - Parameters:
    ///   - location: 手势在图表视图坐标系中的位置。
    private func selectNearestItem(at location: CGPoint) {
        let position = horizontalPositionInPlot(at: location.x)
        let fraction = position.offset / position.width
        chartModel.selectNearestPoint(to: chartModel.dataX(atHorizontalFraction: fraction))
        setNeedsDisplay()
    }

    /// 以详情框中心与已保存尺寸构建命中区域，返回视图坐标中的矩形。
    /// - Parameters:
    ///   - item: 当前选中的绘制点或 Gap 标记，包含详情样式及位置。
    /// - Returns: 普通详情框在图表视图坐标系中的矩形。
    private func tooltipFrame(_ item: ChartPointModel) -> CGRect {
        let center = drawer.deteminItemDetailCenter(item: item)
        return CGRect(
            x: center.x - item.detailSize.width * 0.5,
            y: center.y - item.detailSize.height * 0.5,
            width: item.detailSize.width,
            height: item.detailSize.height
        )
    }

}

// MARK: - Center Cross Line

extension LineChartView {

    /// 绘图区扣除内边距后是否有正的宽度和高度，供中线高亮和吸附共用。
    private var hasValidPlotSize: Bool {
        let insets = chartModel.chartContentInsert
        return bounds.width > insets.left + insets.right
            && bounds.height > insets.top + insets.bottom
    }

    /// 向模型查询吸附位移并启动动画。无目标时请求重绘以清掉圆点，已对齐时跳过动画。
    private func startCenterSnap() {
        guard chartModel.hasCenterCrossLine else { return }
        guard hasValidPlotSize, let offset = chartModel.centerSnapOffset() else {
            setNeedsDisplay()
            return
        }
        guard offset != 0 else { return }
        startRangeTransition(
            to: (min: chartModel.minX + offset, max: chartModel.maxX + offset),
            isUserInteraction: true,
            kind: .centerSnap
        )
    }

    /// 以模型配置的时长推进固定窗口过渡。视图未显示或时长为 0 时立即应用。
    /// - Parameters:
    ///   - target: 过渡结束时应精确写入的左右数据 X 值。
    ///   - isUserInteraction: 是否将范围变化额外发送给用户交互代理。
    ///   - kind: 过渡类型，区分日期切换、双击缩放和中线吸附。
    private func startRangeTransition(
        to target: (min: CGFloat, max: CGFloat), isUserInteraction: Bool, kind: XRangeTransitionKind = .dateMode
    ) {
        let start = (min: chartModel.minX, max: chartModel.maxX)
        let duration = chartModel.xRangeAnimationDuration
        if start == target {
            stopHorizontalMotion()
            setNeedsDisplay()
            if kind == .doubleTap { startCenterSnap() }
            return
        }
        guard window != nil, duration.isFinite, duration > 0 else {
            stopHorizontalMotion()
            let model = chartModel
            applyTransitionRange(target, isUserInteraction: isUserInteraction, kind: kind)
            if kind == .doubleTap, chartModel === model, !hasHorizontalMotion,
               chartModel.minX == target.min, chartModel.maxX == target.max {
                startCenterSnap()
            }
            return
        }
        if decelerationDisplayLink != nil { stopHorizontalMotion() }
        rangeTransition = XRangeTransition(
            start: start, target: target, startTime: CACurrentMediaTime(), duration: duration,
            isUserInteraction: isUserInteraction, kind: kind
        )
        guard rangeTransitionDisplayLink == nil else { return }
        let displayLink = CADisplayLink(target: self, selector: #selector(handleRangeTransitionTick(_:)))
        rangeTransitionDisplayLink = displayLink
        displayLink.add(to: .main, forMode: .common)
    }

    /// 固定过渡使用三次缓出，最后一帧精确写入目标窗口。
    /// - Parameters:
    ///   - displayLink: 触发本帧的显示链路，提供时间戳并用于核对当前动画。
    @objc private func handleRangeTransitionTick(_ displayLink: CADisplayLink) {
        guard displayLink === rangeTransitionDisplayLink, let transition = rangeTransition else { return }
        guard transition.kind != .centerSnap || chartModel.hasCenterCrossLine else {
            stopHorizontalMotion()
            return
        }
        let progress = min(max((displayLink.targetTimestamp - transition.startTime) / transition.duration, 0), 1)
        let eased = CGFloat(1 - pow(1 - progress, 3))
        let range = progress == 1 ? transition.target : (
            min: transition.start.min + (transition.target.min - transition.start.min) * eased,
            max: transition.start.max + (transition.target.max - transition.start.max) * eased
        )
        applyTransitionRange(range, isUserInteraction: transition.isUserInteraction, kind: transition.kind)
        // 回调可能已取消当前过渡，或复用同一个 display link 开始了新的过渡。
        guard progress == 1, displayLink === rangeTransitionDisplayLink,
              rangeTransition?.startTime == transition.startTime else { return }
        stopHorizontalMotion()
        if transition.kind == .doubleTap { startCenterSnap() }
    }

    /// 吸附沿用手势的边界处理和日期推断。其他过渡直接采用模型算出的目标轨迹。
    /// - Parameters:
    ///   - range: 待处理的窗口两端数据 X 值。
    ///   - isUserInteraction: 是否将范围变化额外发送给用户交互代理。
    ///   - kind: 过渡类型，区分日期切换、双击缩放和中线吸附。
    private func applyTransitionRange(
        _ range: (min: CGFloat, max: CGFloat), isUserInteraction: Bool, kind: XRangeTransitionKind
    ) {
        if kind == .centerSnap {
            changeXRangeByUserInteraction(min: range.min, max: range.max)
        } else {
            let previousWidth = chartModel.maxX - chartModel.minX
            let previousX = chartModel.dataX(atHorizontalFraction: 0.5)
            guard chartModel.applyVisibleXRange(range) else { return }
            if isUserInteraction {
                recordCenterVibration(from: previousX)
            } else {
                pendingCenterVibration = nil
            }
            refreshAfterXRangeChange(previousWidth: previousWidth, isUserInteraction: isUserInteraction)
        }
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
    /// - Parameters:
    ///   - gesture: 当前 UIKit 手势识别器，提供状态和本次手势的数据。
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
    /// - Parameters:
    ///   - gesture: 拖动手势，用于读取触点或本次位移。
    private func beginPan(_ gesture: UIPanGestureRecognizer) {
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        guard !chartModel.hasCenterCrossLine,
              let item = chartModel.markedPointToDraw, case .circleWithBox = item.style else {
            isLabelPaning = false
            return
        }
        isLabelPaning = tooltipFrame(item).contains(gesture.location(in: self))
    }

    /// 详情拖动时更新选点。窗口平移时将横向手势增量换为数据位移，并清零已使用的增量。
    /// - Parameters:
    ///   - gesture: 拖动手势，用于读取触点或本次位移。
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
    /// - Parameters:
    ///   - gesture: 结束的拖动手势，用于读取离手时的水平速度。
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
    /// - Parameters:
    ///   - gesture: 当前 UIKit 手势识别器，提供状态和本次手势的数据。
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
    /// - Parameters:
    ///   - gesture: 刚开始的捏合手势，用于记录初始触点及窗口。
    private func beginPinch(_ gesture: UIPinchGestureRecognizer) {
        shouldSnapAfterTap = false
        stopHorizontalMotion()
        isPinchingChart = true
        pinchStart = (gesture.location(in: self), chartModel.minX, chartModel.maxX)
    }

    /// 使用手势缩放比例的倒数计算窗口。中线模式以起始窗口中心为轴，普通模式以初始触点为锚。
    /// - Parameters:
    ///   - gesture: 正在变化的捏合手势，scale 是相对开始时的倍率。
    private func changePinch(_ gesture: UIPinchGestureRecognizer) {
        let initial = (min: pinchStart.minX, max: pinchStart.maxX)
        let position = horizontalPositionInPlot(at: pinchStart.location.x)
        let anchorX = position.width > 0
            ? chartModel.dataX(atHorizontalFraction: position.offset / position.width, in: initial)
            : initial.min
        let range = chartModel.zoomedXRange(
            from: initial,
            anchorX: anchorX,
            scale: 1 / gesture.scale
        )
        changeXRangeByUserInteraction(min: range.min, max: range.max)
    }

    /// 清理捏合状态与旧缓存，请求下一次绘制按窗口宽度重新采样。
    private func endPinch() {
        isPinchingChart = false
        chartModel.invalidateSamplingCache()
        setNeedsDisplay()
    }

    /// 返回触点距绘图区左边缘的水平距离与绘图区宽度，两者都以视图点为单位。
    /// - Parameters:
    ///   - x: 绘图坐标中的 X 值，单位为点。
    /// - Returns: 相对绘图区左端的水平偏移以及绘图区宽度，单位为点。
    private func horizontalPositionInPlot(at x: CGFloat) -> (offset: CGFloat, width: CGFloat) {
        let insets = chartModel.chartContentInsert
        return (x - insets.left, bounds.width - insets.left - insets.right)
    }

    /// 按图层总宽度求位移比例，再由模型换算为数据 X 偏移。图层宽度不大于零时返回 0。
    /// - Parameters:
    ///   - translationX: 视图坐标中的水平平移量，单位为点。
    private func dataOffsetFromViewTranslation(_ translationX: CGFloat) -> Double {
        let width = layer.bounds.width
        guard width > 0 else { return 0 }
        return chartModel.dataXOffset(forHorizontalFraction: translationX / width)
    }

    /// 由模型应用平移，通知范围变化并返回是否可继续惯性滑动。
    /// - Parameters:
    ///   - dataOffset: 本帧的水平数据位移，正值使窗口向较小的 X 移动。
    /// - Returns: 未触边时为 true，惯性可继续。
    @discardableResult
    private func shiftVisibleRange(by dataOffset: Double) -> Bool {
        let previousWidth = chartModel.maxX - chartModel.minX
        let previousX = chartModel.dataX(atHorizontalFraction: 0.5)
        guard let result = chartModel.translateVisibleXRange(by: dataOffset) else { return false }
        if result.changed { recordCenterVibration(from: previousX) }
        handleXRangeUpdate(changed: result.changed, previousWidth: previousWidth, isUserInteraction: true)
        return !result.hitBoundary
    }

    /// 惯性开启且离手速度绝对值超过启动阈值时开始逐帧减速，其余情况直接尝试中线吸附。
    /// - Parameters:
    ///   - velocityX: 横向初始速度，单位为屏幕点每秒。
    private func startDeceleration(with velocityX: CGFloat) {
        stopHorizontalMotion()
        guard chartModel.enableDeceleration, abs(velocityX) > decelerationStartVelocityThreshold else {
            startCenterSnap()
            return
        }
        decelerationVelocityX = velocityX
        let displayLink = CADisplayLink(target: self, selector: #selector(handleDecelerationTick(_:)))
        decelerationDisplayLink = displayLink
        displayLink.add(to: .main, forMode: .common)
    }

    /// 使逐帧回调失效，清除惯性速度、计时和中线吸附状态。
    private func stopHorizontalMotion() {
        rangeTransitionDisplayLink?.invalidate()
        rangeTransitionDisplayLink = nil
        decelerationDisplayLink?.invalidate()
        decelerationDisplayLink = nil
        decelerationVelocityX = 0
        lastDecelerationTimestamp = 0
        rangeTransition = nil
    }

    /// 按 UIScrollView 的减速率更新惯性。碰到边界或不足停止速度时转入吸附。
    /// - Parameters:
    ///   - displayLink: 触发本帧的显示链路，提供时间戳并用于核对当前动画。
    @objc private func handleDecelerationTick(_ displayLink: CADisplayLink) {
        if lastDecelerationTimestamp == 0 {
            lastDecelerationTimestamp = displayLink.timestamp
            return
        }

        let deltaTime = displayLink.timestamp - lastDecelerationTimestamp
        lastDecelerationTimestamp = displayLink.timestamp

        let didMove = shiftVisibleRange(by: dataOffsetFromViewTranslation(decelerationVelocityX * CGFloat(deltaTime)))
        // 范围变化的代理回调可能已打断本次惯性。
        guard displayLink === decelerationDisplayLink else { return }

        let rate = CGFloat(pow(Double(UIScrollView.DecelerationRate.normal.rawValue), deltaTime * 1000))
        decelerationVelocityX *= rate
        if !didMove || abs(decelerationVelocityX) < decelerationStopVelocityThreshold {
            stopHorizontalMotion()
            startCenterSnap()
        }
    }


}


// MARK: - Center Vibration

extension LineChartView {
    /// 合并同一帧的反馈请求，端点优先。
    /// - Parameter previousX: 更新窗口前的中线数据 X 值。
    private func recordCenterVibration(from previousX: CGFloat) {
        guard pendingCenterVibration != .dataLimit,
              let feedback = chartModel.centerVibration(from: previousX) else { return }
        pendingCenterVibration = feedback
    }

    /// 在绘制帧播放待反馈事件，快速跨过多个点只振动一次。
    private func playPendingCenterVibration() {
        guard let feedback = pendingCenterVibration else { return }
        pendingCenterVibration = nil
        let model = chartModel
        guard window != nil, hasValidPlotSize, model.hasCenterCrossLine,
              !model.vibrationType.isEmpty, !model.isCenterInDataGap else { return }

        let now = CACurrentMediaTime()
        switch feedback {
        case .point:
            guard model.vibrationType.contains(.dataPoint),
                  now >= max(nextCenterVibrationTime, dataLimitVibrationEndTime) else { return }
            nextCenterVibrationTime = now + 0.05
            centerFeedback.impactOccurred()
            centerFeedback.prepare()
        case .dataLimit:
            let options = model.vibrationType.intersection([.dataPoint, .dataLimit])
            guard !options.isEmpty, now >= dataLimitVibrationEndTime else { return }
            let playsSecondImpact = options.contains([.dataPoint, .dataLimit])
            let interval = 0.10
            dataLimitVibrationEndTime = now + (playsSecondImpact ? interval : 0) + 0.05
            centerFeedback.impactOccurred()
            centerFeedback.prepare()
            guard playsSecondImpact else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + interval) { [weak self, weak model] in
                guard let self, let model, self.window != nil, self.chartModel === model,
                      model.hasCenterCrossLine, model.vibrationType.contains([.dataPoint, .dataLimit]) else { return }
                self.centerFeedback.impactOccurred()
            }
        }
    }
}
