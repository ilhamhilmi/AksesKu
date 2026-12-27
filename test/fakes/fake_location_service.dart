import 'package:hci_flutter/core/location/location_service.dart';
import 'package:hci_flutter/models/route.dart';

class FakeLocationService implements LocationService {
  FakeLocationService({
    this.access = LocationAccess.granted,
    this.fix = const LocationFix(
      coordinate: Coordinate(latitude: -6.2, longitude: 106.9),
      accuracyMeters: 5,
    ),
    this.failRead = false,
  });

  LocationAccess access;
  LocationFix? fix;
  bool failRead;
  int requests = 0;
  int reads = 0;
  bool settingsOpened = false;

  @override
  Future<LocationAccess> checkAccess({bool request = false}) async {
    if (request) requests++;
    return access;
  }

  @override
  Future<void> ensurePermission() async {}

  @override
  Future<void> openAppSettings() async {
    settingsOpened = true;
  }

  @override
  Future<LocationFix> readCurrentPosition() async {
    reads++;
    if (failRead) throw const LocationException('Lokasi tidak tersedia.');
    return fix!;
  }

  @override
  Stream<LocationFix> watchPosition() => const Stream.empty();
}
