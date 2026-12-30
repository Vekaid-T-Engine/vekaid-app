import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct NativeBriefingRead: Sendable {
    let source: NativeBriefingSource
    let location: NativeBriefingLocation
    let edition: NativeBriefingEdition
    let raw: Data
    /// When this device fetched the network copy. Publication date stays `edition.generatedAt`.
    let retrievedAt: Date?

    init(source: NativeBriefingSource, location: NativeBriefingLocation,
         edition: NativeBriefingEdition, raw: Data, retrievedAt: Date? = nil) {
        self.source = source
        self.location = location
        self.edition = edition
        self.raw = raw
        self.retrievedAt = retrievedAt
    }

    var publishedAt: Date { edition.generatedAt }

    static func winner(_ candidates: [Self]) -> Self? {
        candidates.max { a, b in
            if a.edition.generatedAt != b.edition.generatedAt { return a.edition.generatedAt < b.edition.generatedAt }
            if a.source != b.source { return a.source == .pages }
            // No rollback: for the exact same date and source, prefer the existing valid cache
            // over a changed body under the same publication date. A confirmed network match
            // is marked separately by the repository.
            func priority(_ value: NativeBriefingLocation) -> Int {
                switch value { case .bundle: return 0; case .memory: return 1; case .network: return 2; case .cache: return 3 }
            }
            return priority(a.location) < priority(b.location)
        }
    }
}

struct NativeBriefingUpdate: Sendable {
    let reading: NativeBriefingRead?
    let failures: [NativeBriefingSource: NativeBriefingFailure]
    let checkedAt: Date
    let cacheWriteFailed: Bool
}

actor NativeBriefingRepository {
    typealias Fetch = @Sendable (NativeBriefingSource) async throws -> Data
    private let bundled: @Sendable () throws -> Data
    private let cacheURL: @Sendable () throws -> URL
    private let fetch: Fetch
    private var retained: NativeBriefingRead?

    init(bundled: @escaping @Sendable () throws -> Data = {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        #else
        let bundle = Bundle.main
        #endif
        guard let url = bundle.url(forResource: "briefing-pinned", withExtension: "json")
        else { throw NativeBriefingFailure.cache }
        return try Data(contentsOf: url)
    }, cacheURL: @escaping @Sendable () throws -> URL = {
        try FileManager.default.url(for: .cachesDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true)
            .appendingPathComponent("VEKAIDBriefing", isDirectory: true)
            .appendingPathComponent("last-good-v1.json")
    }, fetch: @escaping Fetch = { source in
        try await NativeBriefingTransport.get(source)
    }) {
        self.bundled = bundled
        self.cacheURL = cacheURL
        self.fetch = fetch
    }

    private struct Stored: Codable {
        let version: Int
        let source: NativeBriefingSource
        let bytes: Data
        /// Absent in older caches; nil still means the publication date is known.
        let retrievedAt: Date?
    }

    private func cached(_ url: URL, now: Date) -> NativeBriefingRead? {
        let maxOuterBytes = NativeBriefingEdition.maxBytes * 2
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= maxOuterBytes,
           let raw = try? Data(contentsOf: url), raw.count <= maxOuterBytes,
           let stored = try? JSONDecoder().decode(Stored.self, from: raw), stored.version == 1,
           let edition = try? NativeBriefingEdition.decode(stored.bytes, source: stored.source, now: now) {
            return .init(source: stored.source, location: .cache, edition: edition, raw: stored.bytes,
                         retrievedAt: stored.retrievedAt)
        }
        return nil
    }

    /// The public cache holds at most seven previous editions. Never promote history over live data.
    private func historyFile(_ index: Int, beside url: URL) -> URL {
        url.deletingLastPathComponent().appendingPathComponent("previous-v1-\(index).json")
    }

    func history(now: Date = Date()) -> [NativeBriefingRead] {
        guard let url = try? cacheURL() else { return [] }
        var dates = Set<Date>()
        return (0..<7).compactMap { cached(historyFile($0, beside: url), now: now) }
            .filter { dates.insert($0.edition.generatedAt).inserted }
            .sorted { $0.edition.generatedAt > $1.edition.generatedAt }
    }

    private func archive(_ previous: NativeBriefingRead, beside url: URL, now: Date) throws {
        let dates = (0..<7).map { cached(historyFile($0, beside: url), now: now)?.edition.generatedAt }
        guard !dates.contains(previous.edition.generatedAt),
              let index = dates.indices.min(by: { (dates[$0] ?? .distantPast) < (dates[$1] ?? .distantPast) })
        else { return }
        let stored = Stored(version: 1, source: previous.source, bytes: previous.raw,
                            retrievedAt: previous.retrievedAt)
        try JSONEncoder().encode(stored).write(to: historyFile(index, beside: url), options: .atomic)
    }

    func offline(now: Date = Date()) -> NativeBriefingRead? {
        var values: [NativeBriefingRead] = []
        if let retained { values.append(retained) }
        if let raw = try? bundled(), let edition = try? NativeBriefingEdition.decode(raw, source: .live, now: now) {
            values.append(.init(source: .live, location: .bundle, edition: edition, raw: raw))
        }
        if let url = try? cacheURL(), let disk = cached(url, now: now) { values.append(disk) }
        return NativeBriefingRead.winner(values)
    }

    func refresh(now: Date = Date()) async throws -> NativeBriefingUpdate {
        async let pages = Self.attempt(.pages, at: now, using: fetch)
        async let live = Self.attempt(.live, at: now, using: fetch)
        let outcomes = await [(.pages, pages), (.live, live)] as [(NativeBriefingSource, Result<NativeBriefingRead, NativeBriefingFailure>)]
        try Task.checkCancellation()
        let cached = offline(now: now)
        var successes: [NativeBriefingRead] = []
        var failures: [NativeBriefingSource: NativeBriefingFailure] = [:]
        for (source, outcome) in outcomes {
            switch outcome {
            case .success(let read): successes.append(read)
            case .failure(let failure): failures[source] = failure
            }
        }
        var best = NativeBriefingRead.winner(successes + [cached].compactMap { $0 })
        // The network actually confirmed this copy. Distinguish it from an old local fallback.
        if let read = best, let same = successes.first(where: { $0.source == read.source && $0.raw == read.raw }) {
            best = same
        }
        var failed = false
        if let read = best, read.location == .network,
           cached?.location == .bundle || cached?.location == .memory || cached?.source != read.source || cached?.raw != read.raw {
            do {
                let url = try cacheURL()
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                // An updated bundle may be newer than the last edition read on this device.
                // Keep that on-disk edition before replacing the cache with the confirmed bundle.
                if let previous = self.cached(url, now: now) ?? cached,
                   previous.edition.generatedAt < read.edition.generatedAt {
                    do { try archive(previous, beside: url, now: now) }
                    catch { failed = true }
                }
                let stored = Stored(version: 1, source: read.source, bytes: read.raw,
                                    retrievedAt: read.retrievedAt)
                try JSONEncoder().encode(stored).write(to: url, options: [.atomic])
            } catch {
                // Storage problems never hide the validated network edition.
                failed = true
            }
        }
        if let read = best {
            retained = .init(source: read.source, location: read.location == .network ? .memory : read.location,
                             edition: read.edition, raw: read.raw, retrievedAt: read.retrievedAt)
        }
        return .init(reading: best, failures: failures, checkedAt: now, cacheWriteFailed: failed)
    }

    private static func attempt(_ source: NativeBriefingSource, at now: Date, using fetch: Fetch) async
    -> Result<NativeBriefingRead, NativeBriefingFailure> {
        do {
            let raw = try await fetch(source)
            let edition = try NativeBriefingEdition.decode(raw, source: source, now: now)
            guard edition.isFreshForNetwork(source: source, now: now) else {
                return .failure(.malformed)
            }
            return .success(.init(source: source, location: .network, edition: edition, raw: raw,
                                  retrievedAt: now))
        } catch let failure as NativeBriefingFailure { return .failure(failure) }
        catch { return .failure(.connection) }
    }
}

/// Read-only transfer. Refuses redirects (even same-host), buffers at most one MiB,
/// and does not rely on Content-Length to enforce the post-decompression bound.
enum NativeBriefingTransport {
    static func get(_ source: NativeBriefingSource) async throws -> Data {
        try await get(source, publication: false)
    }

    static func get(_ source: NativeBriefingSource, publication: Bool) async throws -> Data {
        let transfer = Transfer(source, publication: publication)
        return try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { transfer.start($0) }
        }, onCancel: { transfer.cancel() })
    }

    static func check(_ response: URLResponse, source: NativeBriefingSource) -> NativeBriefingFailure? {
        check(response, source: source, publication: false)
    }

    static func check(_ response: URLResponse, source: NativeBriefingSource, publication: Bool) -> NativeBriefingFailure? {
        guard let http = response as? HTTPURLResponse, source.accepts(http.url, publication: publication) else { return .deniedOrigin }
        if http.statusCode == 429 || (http.statusCode == 403 && http.value(forHTTPHeaderField: "x-ratelimit-remaining") == "0") {
            return .rateLimited
        }
        guard http.statusCode == 200 else { return .unexpectedHTTP }
        guard http.expectedContentLength <= Int64(publication ? 16_384 : NativeBriefingEdition.maxBytes) else { return .oversized }
        return nil
    }

    private final class Client: NSObject, URLSessionDataDelegate, @unchecked Sendable {
        static let shared = Client()
        private let lock = NSLock()
        private var session: URLSession!
        private var transfers: [Int: Transfer] = [:]

        override init() {
            super.init()
            let config = URLSessionConfiguration.ephemeral
            config.httpShouldSetCookies = false
            config.httpCookieStorage = nil
            config.urlCredentialStorage = nil
            config.urlCache = nil
            config.requestCachePolicy = .reloadIgnoringLocalCacheData
            config.timeoutIntervalForRequest = 8
            config.timeoutIntervalForResource = 10
            let queue = OperationQueue()
            queue.maxConcurrentOperationCount = 1
            session = URLSession(configuration: config, delegate: self, delegateQueue: queue)
        }

        func register(_ transfer: Transfer, source: NativeBriefingSource) -> URLSessionDataTask {
            var request = URLRequest(url: transfer.publication ? NativeBriefingSource.publicationEndpoint : source.endpoint, timeoutInterval: 8)
            request.httpMethod = "GET"
            request.setValue(source == .live ? "application/vnd.github.raw+json" : "application/json",
                             forHTTPHeaderField: "Accept")
            let task = session.dataTask(with: request)
            lock.lock()
            transfers[task.taskIdentifier] = transfer
            lock.unlock()
            return task
        }

        func remove(_ id: Int) {
            lock.lock()
            transfers.removeValue(forKey: id)
            lock.unlock()
        }

        private func transfer(_ task: URLSessionTask) -> Transfer? {
            lock.lock()
            defer { lock.unlock() }
            return transfers[task.taskIdentifier]
        }

        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                        completionHandler: @escaping @Sendable (URLRequest?) -> Void) {
            completionHandler(nil)
            transfer(task)?.finish(.failure(NativeBriefingFailure.deniedOrigin))
        }

        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
                        completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void) {
            guard let transfer = transfer(dataTask) else { completionHandler(.cancel); return }
            if let error = NativeBriefingTransport.check(response, source: transfer.source, publication: transfer.publication) {
                completionHandler(.cancel)
                transfer.finish(.failure(error))
            } else {
                transfer.accepted = true
                completionHandler(.allow)
            }
        }

        func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive chunk: Data) {
            guard let transfer = transfer(dataTask) else { return }
            guard transfer.accepted, chunk.count <= (transfer.publication ? 16_384 : NativeBriefingEdition.maxBytes) - transfer.data.count else {
                transfer.finish(.failure(NativeBriefingFailure.oversized))
                return
            }
            transfer.data.append(chunk)
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            guard let transfer = transfer(task) else { return }
            guard error == nil, transfer.accepted else {
                transfer.finish(.failure(NativeBriefingFailure.connection))
                return
            }
            transfer.finish(.success(transfer.data))
        }
    }

    private final class Transfer: @unchecked Sendable {
        let source: NativeBriefingSource
        let publication: Bool
        private let lock = NSLock()
        // Task/continuation are protected by lock; the buffer is used only by the serial delegate queue.
        private var task: URLSessionDataTask?
        private var continuation: CheckedContinuation<Data, Error>?
        private var stopped = false
        var data = Data()
        var accepted = false

        init(_ value: NativeBriefingSource, publication: Bool = false) { source = value; self.publication = publication }

        func start(_ result: CheckedContinuation<Data, Error>) {
            lock.lock()
            guard !stopped else { lock.unlock(); result.resume(throwing: CancellationError()); return }
            continuation = result
            let task = Client.shared.register(self, source: source)
            self.task = task
            lock.unlock()
            task.resume()
        }

        func cancel() { finish(.failure(CancellationError())) }

        func finish(_ result: Result<Data, Error>) {
            lock.lock()
            guard !stopped else { lock.unlock(); return }
            stopped = true
            let next = continuation
            let old = task
            continuation = nil
            task = nil
            lock.unlock()
            if let old {
                Client.shared.remove(old.taskIdentifier)
                if case .failure = result { old.cancel() }
            }
            next?.resume(with: result)
        }
    }
}
