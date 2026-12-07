import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:optimeal/features/map_search/data/services/osrm_routing_service.dart';

void main() {
  const from = LatLng(16.0544, 108.2022);
  const to = LatLng(16.06, 108.21);

  test('requests GeoJSON route and reads coordinates, distance and duration',
      () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.host, 'router.project-osrm.org');
      expect(
        request.url.path,
        '/route/v1/driving/108.2022,16.0544;108.21,16.06',
      );
      expect(request.url.queryParameters['overview'], 'full');
      expect(request.url.queryParameters['geometries'], 'geojson');
      return http.Response(
        '{"code":"Ok","routes":[{"distance":1200.5,"duration":300,'
        '"geometry":{"coordinates":[[108.2022,16.0544],[108.21,16.06]]}}]}',
        200,
      );
    });
    addTearDown(client.close);

    final route = await OsrmRoutingService(client: client).getRoute(
      from: from,
      to: to,
    );

    expect(route.points, [from, to]);
    expect(route.distanceMeters, 1200.5);
    expect(route.durationSeconds, 300);
  });

  test('reports when OSRM cannot find a route', () async {
    final client =
        MockClient((_) async => http.Response('{"code":"NoRoute"}', 200));
    addTearDown(client.close);

    await expectLater(
      OsrmRoutingService(client: client).getRoute(from: from, to: to),
      throwsA(isA<RoutingException>()),
    );
  });
}
