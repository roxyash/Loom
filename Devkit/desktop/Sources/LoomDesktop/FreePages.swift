import CLoomHost

final class FreePages {
    static let delay = 1.0

    var release: () -> Void = {
        #if canImport(Glibc)
        _ = malloc_trim(0)
        #endif
    }
    private var cancel: () -> Void = {}

    static func limitFree(open: Bool) {
        #if canImport(Glibc)
        _ = mallopt(M_MMAP_THRESHOLD, 4 << 20)
        _ = mallopt(M_TRIM_THRESHOLD, open ? 8 << 20 : 128 << 10)
        #endif
    }

    func releaseLater(on clock: Clock) {
        cancel()
        Self.limitFree(open: false)
        cancel = clock.schedule(Self.delay) { [weak self] in self?.release() }
    }

    func keep() {
        cancel()
        Self.limitFree(open: true)
    }
}
