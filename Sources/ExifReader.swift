import Foundation
import ImageIO

struct PhotoExif {
    var model: String = ""
    var dateText: String = ""
    var paramsText: String = ""
    var gpsText: String = ""
}

enum ExifReader {
    static func read(from data: Data) -> PhotoExif {
        var result = PhotoExif()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else {
            return result
        }

        if let tiff = props[kCGImagePropertyTIFFDictionary as String] as? [String: Any],
           let model = tiff[kCGImagePropertyTIFFModel as String] as? String {
            result.model = model
        }

        if let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any] {
            if let dto = exif[kCGImagePropertyExifDateTimeOriginal as String] as? String {
                result.dateText = formatDate(dto)
            }
            var parts: [String] = []
            if let focal = exif["FocalLenIn35mmFilm"] as? NSNumber {
                parts.append("\(focal.intValue)mm")
            } else if let focal = exif[kCGImagePropertyExifFocalLength as String] as? NSNumber {
                parts.append("\(Int(focal.doubleValue.rounded()))mm")
            }
            if let fnum = exif[kCGImagePropertyExifFNumber as String] as? NSNumber {
                parts.append(String(format: "F%.1f", fnum.doubleValue))
            }
            if let exp = exif[kCGImagePropertyExifExposureTime as String] as? NSNumber {
                parts.append(formatShutter(exp.doubleValue))
            }
            if let iso = exif[kCGImagePropertyExifISOSpeedRatings as String] as? [NSNumber], let first = iso.first {
                parts.append("ISO\(first.intValue)")
            }
            result.paramsText = parts.joined(separator: "  ")
        }

        if let gps = props[kCGImagePropertyGPSDictionary as String] as? [String: Any] {
            result.gpsText = formatGPS(gps)
        }

        return result
    }

    private static func formatDate(_ raw: String) -> String {
        // EXIF: "2026:08:11 17:53:08" -> "2026.08.11 17:53:08"
        let halves = raw.split(separator: " ")
        guard halves.count == 2 else { return raw }
        let date = halves[0].replacingOccurrences(of: ":", with: ".")
        return "\(date) \(halves[1])"
    }

    private static func formatShutter(_ seconds: Double) -> String {
        if seconds >= 1 {
            return String(format: "%.1fs", seconds)
        }
        let denom = Int((1.0 / seconds).rounded())
        return "1/\(denom)s"
    }

    private static func formatGPS(_ gps: [String: Any]) -> String {
        guard let lat = gps[kCGImagePropertyGPSLatitude as String] as? NSNumber,
              let lon = gps[kCGImagePropertyGPSLongitude as String] as? NSNumber else {
            return ""
        }
        let latRef = (gps[kCGImagePropertyGPSLatitudeRef as String] as? String) ?? "N"
        let lonRef = (gps[kCGImagePropertyGPSLongitudeRef as String] as? String) ?? "E"
        return "\(dms(lat.doubleValue))\"\(latRef) \(dms(lon.doubleValue))\"\(lonRef)"
    }

    private static func dms(_ value: Double) -> String {
        let deg = Int(value)
        let minutesFull = (value - Double(deg)) * 60
        let min = Int(minutesFull)
        let sec = Int(((minutesFull - Double(min)) * 60).rounded())
        return "\(deg)°\(min)'\(sec)"
    }
}
