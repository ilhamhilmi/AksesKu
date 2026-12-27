enum BrowseLocationScope { everywhere, nearby, area }

class BrowseLocation {
  const BrowseLocation.everywhere()
    : scope = BrowseLocationScope.everywhere,
      radiusKm = null,
      areaCode = null,
      areaName = null;

  const BrowseLocation.nearby(int this.radiusKm)
    : scope = BrowseLocationScope.nearby,
      areaCode = null,
      areaName = null;

  const BrowseLocation.area({required String code, required String name})
    : scope = BrowseLocationScope.area,
      radiusKm = null,
      areaCode = code,
      areaName = name;

  static const radiusOptions = [10, 25, 100];
  static const defaultRadius = 25;

  final BrowseLocationScope scope;
  final int? radiusKm;
  final String? areaCode;
  final String? areaName;

  factory BrowseLocation.fromStorage(List<String>? values) {
    switch (values) {
      case ['nearby', final radius]:
        final km = int.tryParse(radius);
        if (km != null && radiusOptions.contains(km)) {
          return BrowseLocation.nearby(km);
        }
      case ['area', final code, final name]
          when code.isNotEmpty && name.isNotEmpty:
        return BrowseLocation.area(code: code, name: name);
    }
    return const BrowseLocation.everywhere();
  }

  List<String> toStorage() => switch (scope) {
    BrowseLocationScope.everywhere => ['everywhere'],
    BrowseLocationScope.nearby => ['nearby', radiusKm.toString()],
    BrowseLocationScope.area => ['area', areaCode!, areaName!],
  };

  @override
  bool operator ==(Object other) =>
      other is BrowseLocation &&
      other.scope == scope &&
      other.radiusKm == radiusKm &&
      other.areaCode == areaCode &&
      other.areaName == areaName;

  @override
  int get hashCode => Object.hash(scope, radiusKm, areaCode, areaName);
}
