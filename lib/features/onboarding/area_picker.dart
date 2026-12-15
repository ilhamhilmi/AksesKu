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

class _AreaPickerState extends State<_AreaPicker> {
  final _path = <_Area>[];
  late final _areas = _loadAreas();

  Future<List<_Area>> _loadAreas() async {
    final data = await rootBundle.loadString(
      'assets/onboarding/indonesia_areas.json',
    );
    final catalog = jsonDecode(data) as Map<String, dynamic>;
    return [
      for (final area in catalog['areas'] as List<dynamic>)
        _Area.fromJson(area as Map<String, dynamic>),
    ];
  }

  void _goUp() {
    setState(() => _path.removeLast());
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
