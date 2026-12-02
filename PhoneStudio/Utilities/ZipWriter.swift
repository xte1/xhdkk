import Foundation

/// A small ZIP writer that stores UTF-8 source files without compression.
/// It keeps project export fully local and does not require a third-party package.
enum ZipWriter {
    private struct CentralEntry {
        let name: Data
        let crc: UInt32
        let size: UInt32
        let offset: UInt32
    }

    static func makeArchive(files: [String: Data]) -> Data {
        var output = Data()
        var centralDirectory = Data()
        var entries: [CentralEntry] = []

        for path in files.keys.sorted() {
            guard let content = files[path] else { continue }
            let name = Data(path.replacingOccurrences(of: "\\", with: "/").utf8)
            let crc = crc32(content)
            let size = UInt32(clamping: content.count)
            let offset = UInt32(clamping: output.count)

            // Local file header
            output.appendLE(UInt32(0x04034B50))
            output.appendLE(UInt16(20))       // version needed
            output.appendLE(UInt16(0))        // flags
            output.appendLE(UInt16(0))        // stored, no compression
            output.appendLE(UInt16(0))        // time
            output.appendLE(UInt16(0x0021))   // date: 1980-01-01
            output.appendLE(crc)
            output.appendLE(size)
            output.appendLE(size)
            output.appendLE(UInt16(clamping: name.count))
            output.appendLE(UInt16(0))
            output.append(name)
            output.append(content)

            entries.append(CentralEntry(name: name, crc: crc, size: size, offset: offset))
        }

        let centralOffset = UInt32(clamping: output.count)
        for entry in entries {
            centralDirectory.appendLE(UInt32(0x02014B50))
            centralDirectory.appendLE(UInt16(20))
            centralDirectory.appendLE(UInt16(20))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0x0021))
            centralDirectory.appendLE(entry.crc)
            centralDirectory.appendLE(entry.size)
            centralDirectory.appendLE(entry.size)
            centralDirectory.appendLE(UInt16(clamping: entry.name.count))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt16(0))
            centralDirectory.appendLE(UInt32(0))
            centralDirectory.appendLE(entry.offset)
            centralDirectory.append(entry.name)
        }

        output.append(centralDirectory)
        let centralSize = UInt32(clamping: centralDirectory.count)
        output.appendLE(UInt32(0x06054B50))
        output.appendLE(UInt16(0))
        output.appendLE(UInt16(0))
        output.appendLE(UInt16(clamping: entries.count))
        output.appendLE(UInt16(clamping: entries.count))
        output.appendLE(centralSize)
        output.appendLE(centralOffset)
        output.appendLE(UInt16(0))
        return output
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                let mask = (crc & 1) == 1 ? UInt32(0xEDB88320) : UInt32(0)
                crc = (crc >> 1) ^ mask
            }
        }
        return crc ^ 0xFFFFFFFF
    }
}

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { bytes in
            append(contentsOf: bytes)
        }
    }
}
