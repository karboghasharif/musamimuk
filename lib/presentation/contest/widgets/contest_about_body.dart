import 'package:flutter/material.dart';

import '../../../core/app_export.dart';

/// Renders contest copy that is stored as light markdown (`#`, `##`, lists, **bold**).
class ContestAboutBody extends StatelessWidget {
  const ContestAboutBody({super.key, required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = AppTypography.secondary(theme).copyWith(height: 1.45);
    final blocks = <Widget>[];
    for (final raw in source.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) {
        blocks.add(SizedBox(height: AppDs.space2.v));
        continue;
      }
      var text = line;
      var style = body;
      if (line.startsWith('### ')) {
        text = line.substring(4);
        style = theme.textTheme.titleSmall!.copyWith(
          color: AppDs.textOnDarkPrimary,
          fontWeight: FontWeight.w700,
          height: 1.35,
        );
      } else if (line.startsWith('## ')) {
        text = line.substring(3);
        style = theme.textTheme.titleMedium!.copyWith(
          color: AppDs.textOnDarkPrimary,
          fontWeight: FontWeight.w700,
          height: 1.3,
        );
      } else if (line.startsWith('# ')) {
        text = line.substring(2);
        style = theme.textTheme.titleLarge!.copyWith(
          color: AppDs.textOnDarkPrimary,
          fontWeight: FontWeight.w700,
          height: 1.25,
        );
      } else if (line.startsWith('- ') || line.startsWith('* ')) {
        text = '• ${line.substring(2)}';
      }
      blocks.add(
        Padding(
          padding: EdgeInsets.only(bottom: 4.v),
          child: Text.rich(_inline(text, style)),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }

  TextSpan _inline(String text, TextStyle style) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    var start = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: style.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }
    return TextSpan(style: style, children: spans);
  }
}
