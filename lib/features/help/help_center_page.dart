import 'package:material_ui/material_ui.dart';

import '../../design_system/app_tokens.dart';
import '../../l10n/l10n.dart';

class HelpCenterPage extends StatelessWidget {
  const HelpCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final faqs = [
      (strings.faqFindPlacesQuestion, strings.faqFindPlacesAnswer),
      (strings.faqFacilityInfoQuestion, strings.faqFacilityInfoAnswer),
      (strings.faqCreatePostQuestion, strings.faqCreatePostAnswer),
      (strings.faqLocationQuestion, strings.faqLocationAnswer),
      (strings.faqRouteQuestion, strings.faqRouteAnswer),
      (strings.faqNotificationsQuestion, strings.faqNotificationsAnswer),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(strings.helpCenter)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          children: [
            for (final (question, answer) in faqs)
              ExpansionTile(
                key: PageStorageKey(question),
                minTileHeight: 48,
                tilePadding: EdgeInsets.zero,
                expandedAlignment: AlignmentDirectional.centerStart,
                childrenPadding: const EdgeInsets.only(bottom: AppSpacing.md),
                expansionAnimationStyle: reduceMotion
                    ? AnimationStyle.noAnimation
                    : null,
                title: Text(question),
                children: [Text(answer, style: textTheme.bodyLarge)],
              ),
          ],
        ),
      ),
    );
  }
}
