import 'package:flutter/material.dart';

import '../../../core/app_export.dart';
import '../bloc/add_new_bloc.dart';
import 'musami_app_color_picker.dart';

/// Bottom yellow panel for canvas background colour tools.
///
/// Extracted from [AddNewScreen] so widget tests can pump every mode on a
/// short phone viewport and catch RenderFlex overflow regressions.
class MusamiBgColorOverlay extends StatelessWidget {
  const MusamiBgColorOverlay({super.key, required this.state});

  final AddNewState state;

  static final swatchColors = <Color?>[
    null,
    Colors.black,
    Colors.white,
    Colors.grey.shade300,
    Colors.grey.shade600,
    const Color(0xFF6B2D2D),
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Colors.green,
    Colors.blue,
    Colors.indigo,
    Colors.purple,
  ];

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Wheel picker + tool/swatch rows exceed short viewports (phone + bottom tools).
    final maxPanelHeight = (media.size.height -
            media.padding.top -
            media.padding.bottom -
            media.viewInsets.bottom -
            45.v -
            72)
        .clamp(240.0, media.size.height * 0.72);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        margin: EdgeInsets.only(bottom: 45.v, left: 16.h, right: 16.h),
        padding: EdgeInsets.symmetric(horizontal: 20.h, vertical: 16.v),
        constraints: BoxConstraints(maxHeight: maxPanelHeight),
        decoration: AppDecoration.fillYellow.copyWith(
          borderRadius: BorderRadius.circular(20.adaptSize),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Header(state: state),
              SizedBox(height: 12.v),
              _Content(state: state),
              SizedBox(height: 12.v),
              _ToolRow(state: state),
              SizedBox(height: 12.v),
              _SwatchesRow(state: state),
              SizedBox(height: 8.v),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state});
  final AddNewState state;

  @override
  Widget build(BuildContext context) {
    final showsColorPreview =
        state.bgColorToolMode == 'wheel' || state.bgColorToolMode == 'picker';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (showsColorPreview)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28.adaptSize,
                height: 28.adaptSize,
                decoration: BoxDecoration(
                  color: state.selectedBgColor ?? Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black26),
                ),
              ),
              SizedBox(width: 8.h),
              Text(
                'Hex',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: Colors.black87,
                  fontSize: 14.0,
                ),
              ),
              Icon(
                Icons.unfold_more,
                size: 16.adaptSize,
                color: Colors.black87,
              ),
            ],
          )
        else
          const SizedBox(width: 24),
        const Expanded(child: SizedBox()),
        GestureDetector(
          onTap: () {
            BlocProvider.of<AddNewBloc>(
              context,
            ).add(ShowContainerEvent(ishow: '0'));
          },
          child: Icon(Icons.close, size: 24.adaptSize, color: Colors.black87),
        ),
      ],
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.state});
  final AddNewState state;

  @override
  Widget build(BuildContext context) {
    switch (state.bgColorToolMode) {
      case 'picker':
        return MusamiBgScreenColorPickerContent(state: state);
      case 'wheel':
        return MusamiBgWheelColorPickerContent(state: state);
      case 'swatch':
        return MusamiBgSwatchPaletteContent(state: state);
      case 'transparency':
        return MusamiBgTransparencySliderContent(state: state);
      case 'recent':
        return MusamiBgRecentColorsGridContent(state: state);
      default:
        return MusamiBgWheelColorPickerContent(state: state);
    }
  }
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.state});
  final AddNewState state;

  static const tools = [
    ('picker', Icons.colorize, 'Picker'),
    ('wheel', Icons.palette_outlined, 'Wheel'),
    ('swatch', Icons.square_rounded, 'Swatch'),
    ('transparency', Icons.water_drop_outlined, 'Transparency'),
    ('recent', Icons.history, 'Recent'),
  ];

  @override
  Widget build(BuildContext context) {
    // Five labelled tools overflow narrow phones (~360px); allow horizontal scroll.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tools.map((t) {
          final isActive = state.bgColorToolMode == t.$1;
          return GestureDetector(
            key: ValueKey('bg-color-tool-${t.$1}'),
            onTap: () {
              final bloc = context.read<AddNewBloc>();
              bloc.add(SetBgColorToolModeEvent(mode: t.$1));
              if (t.$1 == 'picker') {
                bloc.add(StartScreenColorPickEvent());
              }
            },
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8.h, vertical: 8.v),
              decoration: BoxDecoration(
                color: isActive ? Colors.black87 : Colors.transparent,
                borderRadius: BorderRadius.circular(10.adaptSize),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    t.$2,
                    size: 22.adaptSize,
                    color: isActive ? appTheme.yellow500 : Colors.black87,
                  ),
                  SizedBox(height: 4.v),
                  Text(
                    t.$3,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: isActive ? appTheme.yellow500 : Colors.black87,
                      fontSize: 10.0,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SwatchesRow extends StatelessWidget {
  const _SwatchesRow({required this.state});
  final AddNewState state;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40.v,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: MusamiBgColorOverlay.swatchColors.length,
        separatorBuilder: (_, __) => SizedBox(width: 10.h),
        itemBuilder: (context, index) {
          final c = MusamiBgColorOverlay.swatchColors[index];
          final isSelected = c == null
              ? state.isBackgroundTransparent &&
                    (state.selectedBgColor?.a ?? 0) == 0
              : state.selectedBgColor == c;
          return GestureDetector(
            onTap: () {
              if (c == null) {
                BlocProvider.of<AddNewBloc>(
                  context,
                ).add(MakeTransparentEvent());
                BlocProvider.of<AddNewBloc>(
                  context,
                ).add(ShowContainerEvent(ishow: '0'));
                return;
              }
              BlocProvider.of<AddNewBloc>(
                context,
              ).add(SetBgColorEvent(color: c));
            },
            child: Container(
              width: 36.adaptSize,
              height: 36.adaptSize,
              decoration: BoxDecoration(
                color: c == null ? Colors.transparent : c,
                borderRadius: BorderRadius.circular(8.adaptSize),
                border: Border.all(
                  color: isSelected ? Colors.black : Colors.black26,
                  width: isSelected ? 2.5 : 1,
                ),
              ),
              child: c == null
                  ? CustomPaint(
                      painter: MusamiCheckerboardPainter(),
                      size: Size.infinite,
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/// Eyedropper panel: sample colors from the live canvas via screen capture.
class MusamiBgScreenColorPickerContent extends StatelessWidget {
  const MusamiBgScreenColorPickerContent({super.key, required this.state});
  final AddNewState state;

  @override
  Widget build(BuildContext context) {
    final preview = state.selectedBgColor ?? Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 14.h, vertical: 16.v),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(12.adaptSize),
            border: Border.all(color: Colors.black12),
          ),
          child: Row(
            children: [
              Container(
                width: 44.adaptSize,
                height: 44.adaptSize,
                decoration: BoxDecoration(
                  color: preview,
                  borderRadius: BorderRadius.circular(10.adaptSize),
                  border: Border.all(color: Colors.black26),
                ),
              ),
              SizedBox(width: 12.h),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'lbl_pick_color_from_screen'.tr,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.black87,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4.v),
                    Text(
                      'msg_screen_color_picker_hint'.tr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.black54,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.v),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () {
              context.read<AddNewBloc>().add(StartScreenColorPickEvent());
            },
            style: FilledButton.styleFrom(
              backgroundColor: appTheme.blueGray90004,
              foregroundColor: appTheme.yellow500,
              padding: EdgeInsets.symmetric(vertical: 14.v),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.adaptSize),
              ),
            ),
            icon: Icon(Icons.colorize, size: 22.adaptSize),
            label: Text(
              'lbl_start_color_pick'.tr,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.fSize),
            ),
          ),
        ),
      ],
    );
  }
}

/// Wheel mode: saturation/value gradient, hue slider, transparency, hex.
class MusamiBgWheelColorPickerContent extends StatelessWidget {
  const MusamiBgWheelColorPickerContent({super.key, required this.state});
  final AddNewState state;

  @override
  Widget build(BuildContext context) {
    final color = state.selectedBgColor ?? Colors.red;
    return Center(
      child: MusamiAppColorPickerPanel(
        pickerColor: color,
        enableAlpha: true,
        onColorChanged: (c) {
          BlocProvider.of<AddNewBloc>(context).add(SetBgColorEvent(color: c));
        },
      ),
    );
  }
}

/// Swatch mode: 8 vertical palette strips.
class MusamiBgSwatchPaletteContent extends StatelessWidget {
  const MusamiBgSwatchPaletteContent({super.key, required this.state});
  final AddNewState state;

  static const List<List<Color>> palettes = [
    [
      Color(0xFF8B4513),
      Color(0xFFCD853F),
      Color(0xFFDEB887),
      Color(0xFFF5DEB3),
      Color(0xFFFFF8DC),
    ],
    [
      Color(0xFF8B008B),
      Color(0xFFDA70D6),
      Color(0xFFEE82EE),
      Color(0xFFF0B0F0),
      Color(0xFFFFE4F0),
    ],
    [
      Color(0xFF4B0082),
      Color(0xFF6A5ACD),
      Color(0xFF9370DB),
      Color(0xFFDDA0DD),
      Color(0xFFE6E6FA),
    ],
    [
      Color(0xFF00008B),
      Color(0xFF4169E1),
      Color(0xFF6495ED),
      Color(0xFF87CEEB),
      Color(0xFFB0E0E6),
    ],
    [
      Color(0xFF008080),
      Color(0xFF20B2AA),
      Color(0xFF40E0D0),
      Color(0xFF7FFFD4),
      Color(0xFFE0FFFF),
    ],
    [
      Color(0xFF006400),
      Color(0xFF228B22),
      Color(0xFF32CD32),
      Color(0xFF90EE90),
      Color(0xFFF0FFF0),
    ],
    [
      Color(0xFF800080),
      Color(0xFFBA55D3),
      Color(0xFFDDA0DD),
      Color(0xFFFFB6C1),
      Color(0xFFFFC0CB),
    ],
    [
      Color(0xFF2F4F4F),
      Color(0xFF708090),
      Color(0xFFA9A9A9),
      Color(0xFFD3D3D3),
      Color(0xFFF5F5F5),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10.h,
      runSpacing: 10.v,
      children: List.generate(8, (i) {
        final palette = palettes[i];
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: palette.map((c) {
            return GestureDetector(
              onTap: () {
                BlocProvider.of<AddNewBloc>(
                  context,
                ).add(SetBgColorEvent(color: c));
              },
              child: Container(
                width: 36.h,
                height: 28.v,
                margin: EdgeInsets.only(bottom: 2.v),
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(4.adaptSize),
                  border: Border.all(color: Colors.black26),
                ),
              ),
            );
          }).toList(),
        );
      }),
    );
  }
}

/// Transparency mode: opacity slider with checkerboard preview.
class MusamiBgTransparencySliderContent extends StatefulWidget {
  const MusamiBgTransparencySliderContent({super.key, required this.state});
  final AddNewState state;

  @override
  State<MusamiBgTransparencySliderContent> createState() =>
      _MusamiBgTransparencySliderContentState();
}

class _MusamiBgTransparencySliderContentState
    extends State<MusamiBgTransparencySliderContent> {
  late Color _baseRgb;
  late double _opacity;

  static Color _opaqueRgb(Color color) {
    return Color.fromARGB(255, color.red, color.green, color.blue);
  }

  void _syncFromSelectedColor(Color? color) {
    final resolved = color ?? Colors.red;
    _baseRgb = _opaqueRgb(resolved);
    _opacity = resolved.a.clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _syncFromSelectedColor(widget.state.selectedBgColor);
  }

  @override
  void didUpdateWidget(covariant MusamiBgTransparencySliderContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.selectedBgColor != widget.state.selectedBgColor) {
      _syncFromSelectedColor(widget.state.selectedBgColor);
    }
  }

  Color get _previewColor => _baseRgb.withValues(alpha: _opacity);

  void _applyOpacity(double value) {
    final opacity = value.clamp(0.0, 1.0);
    setState(() => _opacity = opacity);
    context.read<AddNewBloc>().add(
      SetBgColorEvent(color: _baseRgb.withValues(alpha: opacity)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 56.v,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12.adaptSize),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CustomPaint(
                  painter: MusamiCheckerboardPainter(cellSize: 10),
                ),
                ColoredBox(color: _previewColor),
              ],
            ),
          ),
        ),
        SizedBox(height: 12.v),
        Row(
          children: [
            Expanded(
              child: SliderTheme(
                data: SliderThemeData(
                  trackShape: const RoundedRectSliderTrackShape(),
                  overlayShape: const RoundSliderOverlayShape(),
                  activeTrackColor: appTheme.blueGray90004,
                  inactiveTrackColor: Colors.black26,
                  thumbColor: appTheme.blueGray90004,
                ),
                child: Slider(
                  value: _opacity,
                  min: 0,
                  max: 1,
                  onChanged: _applyOpacity,
                ),
              ),
            ),
            Container(
              width: 48.h,
              padding: EdgeInsets.symmetric(vertical: 6.v),
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(8.adaptSize),
              ),
              alignment: Alignment.center,
              child: Text(
                '${(_opacity * 100).round()}%',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Recent mode: grid of colour swatches.
class MusamiBgRecentColorsGridContent extends StatelessWidget {
  const MusamiBgRecentColorsGridContent({super.key, required this.state});
  final AddNewState state;

  static const List<Color> gridColors = [
    Colors.black,
    Colors.white,
    Colors.red,
    Colors.green,
    Colors.blue,
    Colors.yellow,
    Colors.purple,
    Colors.orange,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
    Colors.amber,
    Colors.brown,
    Colors.cyan,
    Colors.deepOrange,
    Colors.lime,
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8.h,
      runSpacing: 8.v,
      children: gridColors.map((c) {
        return GestureDetector(
          onTap: () {
            BlocProvider.of<AddNewBloc>(context).add(SetBgColorEvent(color: c));
          },
          child: Container(
            width: 32.adaptSize,
            height: 32.adaptSize,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(6.adaptSize),
              border: Border.all(color: Colors.black26),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Classic high-contrast checkerboard for small UI chips / swatches.
class MusamiCheckerboardPainter extends CustomPainter {
  const MusamiCheckerboardPainter({this.cellSize = 6});

  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = Colors.white;
    final gray = Paint()..color = Colors.grey.shade400;
    for (var y = 0.0; y < size.height; y += cellSize) {
      for (var x = 0.0; x < size.width; x += cellSize) {
        final isLight = ((x ~/ cellSize) + (y ~/ cellSize)) % 2 == 0;
        canvas.drawRect(
          Rect.fromLTWH(x, y, cellSize, cellSize),
          isLight ? white : gray,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant MusamiCheckerboardPainter oldDelegate) {
    return oldDelegate.cellSize != cellSize;
  }
}
