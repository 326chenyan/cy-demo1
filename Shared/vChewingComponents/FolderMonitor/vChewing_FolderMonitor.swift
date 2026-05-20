// (c) 2021 and onwards The vChewing Project (MIT-NTL License).
// ====================
// This code is released under the MIT license (SPDX-License-Identifier: MIT)
// ... with NTL restriction stating that:
// No trademark license is granted to use the trade names, trademarks, service
// marks, or product names of Contributor, except as required to fulfill notice
// requirements defined in MIT License.

import Foundation

// MARK: - FolderMonitor

public final class FolderMonitor: NSObject, NSFilePresenter {
  // MARK: Lifecycle

  public init(url: URL, debounceInterval: TimeInterval = 1) {
    self.url = url
    self.debounceInterval = debounceInterval
    super.init()
    updateDebouncer()
  }

  deinit {
    stopMonitoring()
  }

  // MARK: Public

  /// 正在監控的目錄 URL。
  public let url: URL

  public var folderDidChange: (() -> ())?

  /// 控制事件觸發的去抖動間隔。
  public var debounceInterval: TimeInterval {
    didSet { updateDebouncer() }
  }

  /// NSFilePresenter 協議要求的 OperationQueue。
  public var presentedItemOperationQueue: OperationQueue {
    folderMonitorOperationQueue
  }

  /// NSFilePresenter 協議要求的監控對象。
  public var presentedItemURL: URL? {
    url
  }

  /// 在指定時間內忽略檔案事件的通知回撥。
  public func suppressEvents(for interval: TimeInterval) {
    guard interval > 0 else { return }
    let deadline = Date().addingTimeInterval(interval)
    stateLock.withLock {
      let currentDeadline = state.ignoreEventsUntil ?? .distantPast
      if deadline > currentDeadline {
        state.ignoreEventsUntil = deadline
      }
    }
  }

  // MARK: Monitoring

  /// 開始監控。在 Sandbox 中，這會將物件註冊為 File Presenter。
  public func startMonitoring() {
    let shouldStart = stateLock.withLock {
      guard !state.isMonitoring else { return false }
      state.isMonitoring = true
      state.monitoringGeneration &+= 1
      return true
    }
    guard shouldStart else { return }
    NSFileCoordinator.addFilePresenter(self)
  }

  /// 停止監控。
  public func stopMonitoring() {
    let result = stateLock.withLock {
      let wasMonitoring = state.isMonitoring
      if wasMonitoring {
        state.isMonitoring = false
        state.monitoringGeneration &+= 1
        state.ignoreEventsUntil = nil
      }
      return (wasMonitoring, state.eventDebouncer)
    }
    guard result.0 else { return }
    NSFileCoordinator.removeFilePresenter(self)
    result.1?.invalidate()
  }

  // MARK: NSFilePresenter Events

  /// 當目錄下的子項目發生變動（寫入、移動、刪除）時由系統調用。
  public func presentedSubitemDidChange(at url: URL) {
    handleFolderDidChange()
  }

  /// 當目錄本身發生屬性變動時調用。
  public func presentedItemDidChange() {
    handleFolderDidChange()
  }

  // MARK: Private

  private struct State {
    var isMonitoring = false
    var monitoringGeneration: UInt64 = 0
    var eventDebouncer: Debouncer?
    var ignoreEventsUntil: Date?
  }

  private struct MonitoringContext {
    let generation: UInt64
    let eventDebouncer: Debouncer?
  }

  /// 使用 OperationQueue 配合 NSFilePresenter。
  private let folderMonitorOperationQueue: OperationQueue = {
    let queue = OperationQueue()
    queue.name = "org.vchewing.FolderMonitorQueue"
    queue.maxConcurrentOperationCount = 1
    return queue
  }()

  private let stateLock = NSLock()
  private var state = State()

  private let resourceKeys: Set<URLResourceKey> = [
    .isDirectoryKey,
    .isUbiquitousItemKey,
    .ubiquitousItemDownloadingStatusKey,
    .ubiquitousItemIsDownloadingKey,
  ]

  private func updateDebouncer() {
    let newDebouncer = debounceInterval > 0
      ? Debouncer(delay: debounceInterval, queue: .main)
      : nil
    let previousDebouncer = stateLock.withLock {
      let previousDebouncer = state.eventDebouncer
      state.eventDebouncer = newDebouncer
      return previousDebouncer
    }
    previousDebouncer?.invalidate()
  }

  private func handleFolderDidChange() {
    let context = monitoringContext()
    guard let context else { return }

    if let eventDebouncer = context.eventDebouncer {
      eventDebouncer.schedule { [weak self] in
        self?.notifyIfReady(for: context.generation)
      }
      return
    }

    notifyIfReady(for: context.generation)
  }

  private func monitoringContext() -> MonitoringContext? {
    stateLock.withLock {
      guard state.isMonitoring else { return nil }
      return MonitoringContext(
        generation: state.monitoringGeneration,
        eventDebouncer: state.eventDebouncer
      )
    }
  }

  private func notifyIfReady(for generation: UInt64) {
    guard !shouldIgnoreDueToSelfWrites(for: generation) else { return }
    guard isCurrentMonitoringGeneration(generation) else { return }
    guard !shouldDeferDueToCloudDownload() else { return }

    DispatchQueue.main.async { [weak self] in
      guard let this = self else { return }
      guard this.isCurrentMonitoringGeneration(generation) else { return }
      this.folderDidChange?()
    }
  }

  private func isCurrentMonitoringGeneration(_ generation: UInt64) -> Bool {
    stateLock.withLock {
      state.isMonitoring && state.monitoringGeneration == generation
    }
  }

  private func shouldDeferDueToCloudDownload() -> Bool {
    let fileManager = FileManager.default
    let options: FileManager.DirectoryEnumerationOptions = [.skipsSubdirectoryDescendants]

    let shouldAccess = url.startAccessingSecurityScopedResource()
    defer { if shouldAccess { url.stopAccessingSecurityScopedResource() } }

    guard let contents = try? fileManager.contentsOfDirectory(
      at: url,
      includingPropertiesForKeys: Array(resourceKeys),
      options: options
    ) else { return false }

    for fileURL in contents {
      guard let values = try? fileURL.resourceValues(forKeys: resourceKeys) else { continue }
      if values.isDirectory == true { continue }
      guard values.isUbiquitousItem == true else { continue }
      if values.ubiquitousItemDownloadingStatus != .current || values.ubiquitousItemIsDownloading == true {
        return true
      }
    }
    return false
  }

  private func shouldIgnoreDueToSelfWrites(for generation: UInt64) -> Bool {
    stateLock.withLock {
      guard state.isMonitoring, state.monitoringGeneration == generation else { return true }
      guard let ignoreEventsUntil = state.ignoreEventsUntil else { return false }
      if Date() < ignoreEventsUntil {
        return true
      }
      state.ignoreEventsUntil = nil
      return false
    }
  }
}
