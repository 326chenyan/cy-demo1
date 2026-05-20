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

  public let url: URL

  public var folderDidChange: (() -> ())?

  public var debounceInterval: TimeInterval {
    didSet { updateDebouncer() }
  }

  public var presentedItemOperationQueue: OperationQueue {
    folderMonitorOperationQueue
  }

  public var presentedItemURL: URL? {
    url
  }

  public func suppressEvents(for interval: TimeInterval) {
    guard interval > 0 else { return }
    ignoreEventsLock.withLock {
      let deadline = Date().addingTimeInterval(interval)
      if deadline > ignoreEventsUntil { ignoreEventsUntil = deadline }
    }
  }

  // MARK: Monitoring

  public func startMonitoring() {
    guard !isMonitoring else { return }
    NSFileCoordinator.addFilePresenter(self)
    isMonitoring = true
  }

  public func stopMonitoring() {
    guard isMonitoring else { return }
    NSFileCoordinator.removeFilePresenter(self)
    eventDebouncer?.invalidate()
    isMonitoring = false
  }

  // MARK: NSFilePresenter Events

  public func presentedSubitemDidChange(at url: URL) {
    handleFolderDidChange()
  }

  public func presentedItemDidChange() {
    handleFolderDidChange()
  }

  // MARK: Private

  private var isMonitoring = false

  private let folderMonitorOperationQueue: OperationQueue = {
    let queue = OperationQueue()
    queue.name = "org.vchewing.FolderMonitorQueue"
    queue.maxConcurrentOperationCount = 1
    return queue
  }()

  private var eventDebouncer: Debouncer?
  private let ignoreEventsLock = NSLock()
  private var ignoreEventsUntil = Date.distantPast

  private let resourceKeys: Set<URLResourceKey> = [
    .isDirectoryKey,
    .isUbiquitousItemKey,
    .ubiquitousItemDownloadingStatusKey,
    .ubiquitousItemIsDownloadingKey,
  ]

  private func updateDebouncer() {
    eventDebouncer?.invalidate()
    eventDebouncer = debounceInterval > 0
      ? Debouncer(delay: debounceInterval, queue: .main)
      : nil
  }

  private func handleFolderDidChange() {
    if let eventDebouncer {
      eventDebouncer.schedule { [weak self] in
        guard let this = self else { return }
        this.notifyIfReady()
      }
      return
    }
    notifyIfReady()
  }

  private func notifyIfReady() {
    guard isMonitoring else { return }
    guard !shouldIgnoreDueToSelfWrites() else { return }
    guard !shouldDeferDueToCloudDownload() else { return }

    DispatchQueue.main.async { [weak self] in
      self?.folderDidChange?()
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

  private func shouldIgnoreDueToSelfWrites() -> Bool {
    ignoreEventsLock.withLock {
      Date() < ignoreEventsUntil
    }
  }
}