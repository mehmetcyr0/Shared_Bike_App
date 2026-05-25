import 'package:latlong2/latlong.dart';

/// Google encoded polyline (encode only).
class PolylineCodec {
  static String encode(List<LatLng> points) {
    if (points.isEmpty) return '';
    final buffer = StringBuffer();
    var prevLat = 0;
    var prevLng = 0;
    for (final p in points) {
      final lat = (p.latitude * 1e5).round();
      final lng = (p.longitude * 1e5).round();
      _encodeSigned(lat - prevLat, buffer);
      _encodeSigned(lng - prevLng, buffer);
      prevLat = lat;
      prevLng = lng;
    }
    return buffer.toString();
  }

  static List<LatLng> decode(String encoded) {
    if (encoded.isEmpty) return [];
    final points = <LatLng>[];
    var index = 0;
    var lat = 0;
    var lng = 0;
    while (index < encoded.length) {
      final rLat = _decodeSigned(encoded, index);
      index = rLat.$2;
      lat += rLat.$1;
      final rLng = _decodeSigned(encoded, index);
      index = rLng.$2;
      lng += rLng.$1;
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }

  static void _encodeSigned(int value, StringBuffer buffer) {
    var v = value < 0 ? ~(value << 1) : value << 1;
    while (v >= 0x20) {
      buffer.writeCharCode(((0x20 | (v & 0x1f)) + 63));
      v >>= 5;
    }
    buffer.writeCharCode(v + 63);
  }

  static (int, int) _decodeSigned(String encoded, int index) {
    var result = 0;
    var shift = 0;
    int b;
    do {
      b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
    } while (b >= 0x20);
    final value = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    return (value, index);
  }
}
