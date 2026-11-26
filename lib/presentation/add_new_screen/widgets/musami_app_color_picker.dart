import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../../../core/app_export.dart';

/// Shared HSV colour panel matching the Material picker reference
/// (saturation square + hue + alpha + HEX / RGBA labels).
class MusamiAppColorPickerPanel extends StatelessWidget {
  const MusamiAppColorPickerPanel({
    super.key,
    required this.pickerColor,
    required this.onColorChanged,
    this.enableAlpha = true,
    this.colorPickerWidth,
  });

  final Color pickerColor;
  final ValueChanged<Color> onColorChanged;
  final bool enableAlpha;
  final double? colorPickerWidth;

  @override
  Widget build(BuildContext context) {
    final width = colorPickerWidth ??
        min(MediaQuery.sizeOf(context).width - 48, 320.0);

    // flutter_colorpicker labels/controls expect a light Material surface.
    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppDs.accentYellow,
          brightness: Brightness.light,
        ),
        textTheme: Typography.material2021(platform: TargetPlatform.android)
            .black
            .apply(bodyColor: const Color(0xFF1A1A1A)),
      ),
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppDs.radiusMd),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ColorPicker(
                pickerColor: pickerColor,
                onColorChanged: onColorChanged,
                enableAlpha: enableAlpha,
                displayThumbColor: true,
                portraitOnly: true,
                // Built-in hex bar displays RRGGBBAA but parses AARRGGBB when
                // typed without `#` (ED-09). We ship our own RRGGBB[AA] field.
                hexInputBar: false,
                paletteType: PaletteType.hsvWithHue,
                labelTypes: const [
                  ColorLabelType.rgb,
                ],
                pickerAreaHeightPercent: 0.72,
                colorPickerWidth: width,
                pickerAreaBorderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
              ),
              _MusamiHexColorField(
                color: pickerColor,
                enableAlpha: enableAlpha,
                onColorChanged: onColorChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hex field that always treats 8 digits as **RRGGBBAA** (matching the UI).
class _MusamiHexColorField extends StatefulWidget {
  const _MusamiHexColorField({
    required this.color,
    required this.onColorChanged,
    required this.enableAlpha,
  });

  final Color color;
  final ValueChanged<Color> onColorChanged;
  final bool enableAlpha;

  @override
  State<_MusamiHexColorField> createState() => _MusamiHexColorFieldState();
}

class _MusamiHexColorFieldState extends State<_MusamiHexColorField> {
  late final TextEditingController _controller;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.color));
  }

  @override
  void didUpdateWidget(covariant _MusamiHexColorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && oldWidget.color != widget.color) {
      _controller.text = _format(widget.color);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _format(Color c) {
    final r = (c.r * 255.0).round().clamp(0, 255);
    final g = (c.g * 255.0).round().clamp(0, 255);
    final b = (c.b * 255.0).round().clamp(0, 255);
    final a = (c.a * 255.0).round().clamp(0, 255);
    final rgb = '${_pad(r)}${_pad(g)}${_pad(b)}'.toUpperCase();
    if (!widget.enableAlpha) return '#$rgb';
    return '#$rgb${_pad(a)}'.toUpperCase();
  }

  String _pad(int v) => v.toRadixString(16).padLeft(2, '0');

  Color? _parseRrggbbaa(String raw) {
    var hex = raw.trim().replaceFirst('#', '').toUpperCase();
    if (hex.length == 3) {
      hex = hex.split('').map((c) => '$c$c').join();
    }
    if (hex.length == 6) {
      hex = '${hex}FF';
    }
    if (hex.length != 8) return null;
    final r = int.tryParse(hex.substring(0, 2), radix: 16);
    final g = int.tryParse(hex.substring(2, 4), radix: 16);
    final b = int.tryParse(hex.substring(4, 6), radix: 16);
    final a = int.tryParse(hex.substring(6, 8), radix: 16);
    if (r == null || g == null || b == null || a == null) return null;
    return Color.fromARGB(widget.enableAlpha ? a : 255, r, g, b);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          Text('Hex', style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'#?[0-9a-fA-F]*')),
                LengthLimitingTextInputFormatter(widget.enableAlpha ? 9 : 7),
              ],
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 5),
              ),
              onTap: () => _editing = true,
              onChanged: (value) {
                _editing = true;
                final color = _parseRrggbbaa(value);
                if (color != null) widget.onColorChanged(color);
              },
              onEditingComplete: () {
                _editing = false;
                _controller.text = _format(widget.color);
                FocusScope.of(context).unfocus();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// App-wide modal colour picker (image tint, text, border, etc.).
void musamiShowAppColorPicker(
  BuildContext context, {
  required String title,
  required Color initialColor,
  required ValueChanged<Color> onColorChanged,
  bool enableAlpha = true,
}) {
  showAppModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final sheetTheme = Theme.of(ctx);
      Color pickerColor = initialColor;
      return AppDarkSheetTheme(
        child: AppSheetPagePadding(
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: AppDs.sheetTitle(sheetTheme, color: Colors.white),
                    ),
                    SizedBox(height: AppDs.space4.v),
                    Center(
                      child: MusamiAppColorPickerPanel(
                        pickerColor: pickerColor,
                        enableAlpha: enableAlpha,
                        onColorChanged: (Color c) {
                          setModalState(() => pickerColor = c);
                          onColorChanged(c);
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
    },
  );
}
