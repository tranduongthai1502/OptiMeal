import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart' hide Path;

import '../../domain/entities/route_result.dart';

class RoutingException implements Exception {
  final String userMessage;
  const RoutingException(this.userMessage);

  @override
  String toString() => userMessage;
}

/// Calls OSRM's public demo only when the user asks to see a driving route.
class OsrmRoutingService {
  final http.Client _client;

  OsrmRoutingService({http.Client? client}) : _client = client ?? http.Client();

  Future<RouteResult> getRoute({
    required LatLng from,
    required LatLng to,
  }) async {
    // OSRM expects longitude,latitude for both endpoints.
    final uri = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/'
      '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
      '?overview=full&geometries=geojson&steps=false',
    );

    try {
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode == 429) {
        throw const RoutingException(
          'Dịch vụ chỉ đường đang quá tải. Hãy đợi một chút rồi thử lại.',
        );
      }
      if (response.statusCode != 200) {
        throw RoutingException(
          'Không lấy được tuyến đường (HTTP ${response.statusCode}). Hãy thử lại sau.',
        );
      }
      return _parse(response.body);
    } on RoutingException {
      rethrow;
    } catch (error) {
      if (kDebugMode) debugPrint('[OSRM] Request failed: $error');
      throw const RoutingException(
        'Không kết nối được dịch vụ chỉ đường. Kiểm tra mạng rồi thử lại.',
      );
    }
  }

  RouteResult _parse(String body) {
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>?;
      if (data['code'] != 'Ok' || routes == null || routes.isEmpty) {
        throw const RoutingException(
            'Không tìm được đường đi giữa hai điểm này.');
      }
      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'] as Map<String, dynamic>;
      final coordinates = geometry['coordinates'] as List<dynamic>;
      final points = coordinates.map((coordinate) {
        final pair = coordinate as List<dynamic>;
        return LatLng((pair[1] as num).toDouble(), (pair[0] as num).toDouble());
      }).toList();
      if (points.isEmpty) {
        throw const RoutingException(
            'Không tìm được đường đi giữa hai điểm này.');
      }
      return RouteResult(
        points: points,
        distanceMeters: (route['distance'] as num).toDouble(),
        durationSeconds: (route['duration'] as num).toDouble(),
      );
    } on RoutingException {
      rethrow;
    } catch (error) {
      if (kDebugMode) debugPrint('[OSRM] Invalid response: $error');
      throw const RoutingException(
          'Dữ liệu tuyến đường không hợp lệ. Hãy thử lại.');
    }
  }
}
