import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../../data/services/osrm_routing_service.dart';
import '../../domain/entities/route_result.dart';

/// Tuyến đường được yêu cầu. Giữ nguyên điểm bắt đầu khi GPS cập nhật để
/// không gọi lại OSRM liên tục trong lúc người dùng di chuyển.
final activeRouteProvider = StateProvider<RouteParams?>((ref) => null);

/// Tham số cặp (from, to) dùng làm key cho routeProvider.family.
/// Implements == và hashCode để cache đúng cách.
class RouteParams {
  final LatLng from;
  final LatLng to;

  const RouteParams({required this.from, required this.to});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RouteParams &&
        from.latitude == other.from.latitude &&
        from.longitude == other.from.longitude &&
        to.latitude == other.to.latitude &&
        to.longitude == other.to.longitude;
  }

  @override
  int get hashCode => Object.hash(
        from.latitude,
        from.longitude,
        to.latitude,
        to.longitude,
      );
}

/// FutureProvider lấy tuyến đường OSRM.
/// - autoDispose: huỷ khi không còn được lắng nghe.
/// - family: cache riêng theo từng cặp (from, to) — tránh gọi lặp.
/// - Chỉ gọi API khi người dùng chủ động bấm nút "Xem đường đi".
final routeProvider =
    FutureProvider.autoDispose.family<RouteResult, RouteParams>((ref, params) {
  final service = OsrmRoutingService();
  return service.getRoute(from: params.from, to: params.to);
});
