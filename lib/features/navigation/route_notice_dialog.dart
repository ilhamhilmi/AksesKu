import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

class RouteNoticeDialog extends StatefulWidget {
  const RouteNoticeDialog({super.key});

  @override
  State<RouteNoticeDialog> createState() => _RouteNoticeDialogState();
}

class _RouteNoticeDialogState extends State<RouteNoticeDialog> {
  static const _seconds = 5;
  int _remaining = _seconds;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (timer.tick >= _seconds) {
        _close();
      } else {
        setState(() => _remaining = _seconds - timer.tick);
      }
    });
  }

  void _close() {
    _timer.cancel();
    if (ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.accessible_forward_rounded),
      title: Text(context.strings.beforeNavigation),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.strings.routeNotice, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            child: Text(
              context.strings.routeNoticeCountdown((_remaining).toString()),
              key: ValueKey(_remaining),
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(onPressed: _close, child: Text(context.strings.gotIt)),
      ],
    );
  }
}
