import CoreHaptics
import QuartzCore

/// 每张图表复用一个触觉引擎和两种播放模式。主线程筛选事件，串行队列负责引擎和播放器。
final class ChartHapticFeedback {
    /// 普通跨点的最短间隔，以及端点最后一振后的保护时间，单位为秒。
    private static let cooldown: TimeInterval = 0.05
    /// 两个端点脉冲之间的间隔，单位为秒。
    private static let doubleInterval: TimeInterval = 0.1
    private static let supported = CHHapticEngine.capabilitiesForHardware().supportsHaptics

    /// 端点可以打断普通点的冷却，普通点需要等待端点反馈结束。
    private var nextPointTime: CFTimeInterval = 0
    private var nextLimitTime: CFTimeInterval = 0

    /// 同步启动引擎可能耗时，放在独立队列，避免阻塞图表绘制。
    private let queue = DispatchQueue(label: "LineChartKit.haptics", qos: .userInteractive)
    private var engine: CHHapticEngine?
    private var running = false
    private var singlePlayer: CHHapticPatternPlayer?
    private var doublePlayer: CHHapticPatternPlayer?

    deinit {
        engine?.stop(completionHandler: nil)
    }

    /// 仅在主线程读写，避免每帧重复向后台提交相同的预热请求。
    private var options: VibrationType = .none

    /// 在后台检测硬件并准备当前配置所需的播放器，预热本身不触发振动。
    /// - Parameter options: 单个选项只需单振，两个选项叠加时同时准备双振。
    func prepare(options: VibrationType) {
        guard self.options != options else { return }
        self.options = options
        queue.async { [weak self] in
            guard let self else { return }
            guard self.preparedPlayer(double: false) != nil else { return }
            if options.contains([.dataPoint, .dataLimit]) {
                _ = self.preparedPlayer(double: true)
            }
        }
    }

    /// 保留端点优先和限频规则。播放和预热在同一队列执行，首个事件排在预热之后。
    /// - Parameter event: 模型判定的普通跨点或原始数据端点。
    func play(_ event: CenterVibration) {
        let now = CACurrentMediaTime()
        let double: Bool
        switch event {
        case .point:
            guard options.contains(.dataPoint), now >= nextPointTime else { return }
            double = false
        case .dataLimit:
            guard !options.intersection([.dataPoint, .dataLimit]).isEmpty,
                  now >= nextLimitTime else { return }
            double = options.contains([.dataPoint, .dataLimit])
            nextLimitTime = now + (double ? Self.doubleInterval : 0) + Self.cooldown
        }
        nextPointTime = max(now + Self.cooldown, nextLimitTime)
        queue.async { [weak self] in
            guard let self, let player = self.preparedPlayer(double: double) else { return }
            do {
                try player.start(atTime: CHHapticTimeImmediate)
            } catch {
                self.discardEngine()
            }
        }
    }

    /// 仅在触觉队列内访问硬件能力和引擎。自动停机后重启，系统重置后重建播放器。
    /// - Parameter double: 是否使用间隔 100 毫秒的双振序列。
    private func preparedPlayer(double: Bool) -> CHHapticPatternPlayer? {
        guard Self.supported else { return nil }
        do {
            let engine = try self.engine ?? makeEngine()
            if !running {
                try engine.start()
                running = true
            }
            if double {
                if doublePlayer == nil {
                    doublePlayer = try makePlayer(engine: engine, times: [0, Self.doubleInterval])
                }
                return doublePlayer
            }
            if singlePlayer == nil {
                singlePlayer = try makePlayer(engine: engine, times: [0])
            }
            return singlePlayer
        } catch {
            discardEngine()
            return nil
        }
    }

    /// 创建或播放失败时释放失效资源，下次反馈重新初始化。
    private func discardEngine() {
        engine?.stop(completionHandler: nil)
        engine = nil
        resetPlayers()
    }

    /// 仅启用触觉通道。系统停止或重置回调与播放串行处理，忽略旧引擎的延迟通知。
    private func makeEngine() throws -> CHHapticEngine {
        let engine = try CHHapticEngine()
        engine.playsHapticsOnly = true
        engine.isAutoShutdownEnabled = true
        engine.stoppedHandler = { [weak self, weak engine] _ in
            self?.queue.async { [weak self, weak engine] in
                guard let engine, self?.engine === engine else { return }
                self?.running = false
            }
        }
        engine.resetHandler = { [weak self, weak engine] in
            self?.queue.async { [weak self, weak engine] in
                guard let engine, self?.engine === engine else { return }
                self?.resetPlayers()
            }
        }
        self.engine = engine
        return engine
    }

    /// 系统重置会使已有播放器失效，下一次播放前重新生成。
    private func resetPlayers() {
        running = false
        singlePlayer = nil
        doublePlayer = nil
    }

    /// 按相对时间生成轻触序列，双振由同一播放器调度两个脉冲。
    /// - Parameters:
    ///   - engine: 当前图表的触觉引擎。
    ///   - times: 每个脉冲相对于播放起点的秒数。
    private func makePlayer(engine: CHHapticEngine, times: [TimeInterval]) throws -> CHHapticPatternPlayer {
        let events = times.map { time in
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.55),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: time)
        }
        let pattern = try CHHapticPattern(events: events, parameters: [])
        return try engine.makePlayer(with: pattern)
    }
}
