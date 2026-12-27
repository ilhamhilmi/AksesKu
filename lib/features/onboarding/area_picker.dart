import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/browse_location.dart';
import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';

Future<BrowseLocation?> pickBrowseArea(BuildContext context) {
  return showModalBottomSheet<BrowseLocation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _AreaPicker(),
  );
}

class _Area {
  _Area.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      children = [
        for (final child in json['children'] as List<dynamic>? ?? const [])
          _Area.fromJson(child as Map<String, dynamic>),
      ];

  final String id;
  final String name;
  final List<_Area> children;
}

class _AreaPicker extends StatefulWidget {
  const _AreaPicker();

  @override
  State<_AreaPicker> createState() => _AreaPickerState();
}

List<_Area>? _areaCatalog;

Future<List<_Area>> _loadAreaCatalog() async {
  final cached = _areaCatalog;
  if (cached != null) return cached;
  final areas = await _loadAreas();
  return _areaCatalog = areas;
}

Future<List<_Area>> _loadAreas() async {
  final data = await rootBundle.loadString(
    'assets/onboarding/indonesia_areas.json',
  );
  final catalog = jsonDecode(data) as Map<String, dynamic>;
  final areas = [
    for (final area in catalog['areas'] as List<dynamic>)
      _Area.fromJson(area as Map<String, dynamic>),
  ];
  // DI Yogyakarta & DKI Jakarta ditampilkan sejajar pulau lain, bukan di
  // bawah Jawa.
  final jawaIndex = areas.indexWhere((area) => area.id == 'jawa');
  if (jawaIndex != -1) {
    final jawa = areas[jawaIndex];
    final special = jawa.children
        .where((area) => area.id == '31' || area.id == '34')
        .toList();
    jawa.children.removeWhere((area) => area.id == '31' || area.id == '34');
    areas.insertAll(jawaIndex + 1, special);
  }
  return areas;
}

class _AreaPickerState extends State<_AreaPicker> {
  final _path = <_Area>[];
  final _searchController = TextEditingController();
  String _query = '';
  late final _areas = _loadAreaCatalog();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<({_Area area, List<_Area> path})> _search(
    List<_Area> areas,
    String query,
  ) {
    final keyword = query.trim().toLowerCase();
    if (keyword.isEmpty) return const [];
    final results = <({_Area area, List<_Area> path})>[];
    void visit(_Area area, List<_Area> path) {
      final nextPath = [...path, area];
      if (area.name.toLowerCase().contains(keyword)) {
        results.add((area: area, path: nextPath));
      }
      for (final child in area.children) {
        visit(child, nextPath);
      }
    }

    for (final area in areas) {
      visit(area, const []);
    }
    return results;
  }

  void _goUp() {
    setState(() => _path.removeLast());
  }

  void _pickSearchResult(_Area area, List<_Area> path) {
    _searchController.clear();
    setState(() {
      _query = '';
      _path
        ..clear()
        ..addAll(path);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = Theme.of(context);
    final selected = _path.lastOrNull;
    final atDistrict = selected != null && selected.children.isEmpty;
    final path = _path.map((area) => area.name).join(' › ');

    return PopScope(
      canPop: _path.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _path.isNotEmpty) _goUp();
      },
      child: FractionallySizedBox(
        heightFactor: 0.85,
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    if (_path.isNotEmpty) BackButton(onPressed: _goUp),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.md,
                        ),
                        child: Text(
                          strings.onboardingChooseArea,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ),
                    CloseButton(onPressed: () => Navigator.of(context).pop()),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: Text(
                  selected == null ? strings.onboardingAreaHint : path,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: strings.onboardingSearchArea,
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: FutureBuilder<List<_Area>>(
                  future: _areas,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(strings.onboardingAreasUnavailable),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (_query.trim().isNotEmpty) {
                      final results = _search(snapshot.data!, _query);
                      if (results.isEmpty) {
                        return Center(
                          child: Text(strings.onboardingAreaNotFound),
                        );
                      }
                      return ListView.builder(
                        key: ValueKey('area-search-$_query'),
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final result = results[index];
                          final parents = result.path
                              .sublist(0, result.path.length - 1)
                              .map((area) => area.name)
                              .join(' › ');
                          final isSelected = identical(result.area, selected);
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.page,
                            ),
                            selected: isSelected,
                            title: Text(result.area.name),
                            subtitle: parents.isEmpty ? null : Text(parents),
                            trailing: isSelected
                                ? const Icon(Icons.check_rounded)
                                : null,
                            onTap: () =>
                                _pickSearchResult(result.area, result.path),
                          );
                        },
                      );
                    }
                    final options = atDistrict
                        ? _path[_path.length - 2].children
                        : selected?.children ?? snapshot.data!;
                    return ListView.builder(
                      key: ValueKey(
                        atDistrict ? _path[_path.length - 2].id : selected?.id,
                      ),
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final area = options[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.page,
                          ),
                          selected: area == selected,
                          title: Text(area.name),
                          trailing: area.children.isNotEmpty
                              ? const Icon(Icons.chevron_right_rounded)
                              : area == selected
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => setState(() {
                            if (atDistrict) _path.removeLast();
                            _path.add(area);
                          }),
                        );
                      },
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.md,
                ),
                child: FilledButton(
                  onPressed: selected == null
                      ? null
                      : () => Navigator.of(context).pop(
                          BrowseLocation.area(
                            code: selected.id,
                            name: selected.name,
                          ),
                        ),
                  child: Text(strings.onboardingUseArea),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
