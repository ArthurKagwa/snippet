import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../cards/card_content.dart';
import '../../cards/card_palette.dart';
import '../../cards/card_shape.dart';
import '../../cards/card_style_spec.dart';
import '../../cards/verse_scale.dart';
import '../../core/theme/snippet_colors.dart';
import '../../core/theme/snippet_fonts.dart';
import '../../services/export_service.dart';
import '../../services/services.dart';
import '../../widgets/arch_sheet.dart';
import '../../widgets/circle_button.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/overlay_toast.dart';
import 'export_toggle_row.dart';
import 'shape_option.dart';

/// "Share it": pick a shape, optionally add the mark, save or share a PNG.
/// Never needs an account.
Future<void> showExportSheet(
  BuildContext context, {
  required CardContent content,
  required CardStyleSpec style,
  required CardVariant variant,
}) => showArchSheet<void>(
  context,
  padding: const EdgeInsets.fromLTRB(24, 52, 24, 16),
  builder: (_) => ExportSheet(content: content, style: style, variant: variant),
);

class ExportSheet extends StatefulWidget {
  const ExportSheet({
    super.key,
    required this.content,
    required this.style,
    required this.variant,
  });

  final CardContent content;
  final CardStyleSpec style;
  final CardVariant variant;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  late final List<CardShape> _shapes = VerseScales.exportShapes(
    widget.style,
    widget.content,
  );
  late CardShape _shape =
      _shapes.contains(Services.of(context).settings.defaultShape)
      ? Services.of(context).settings.defaultShape
      : _shapes.first;
  late bool _mark = Services.of(context).settings.showMark;
  late bool _hd = Services.of(context).settings.hdExport;

  /// 'save' or 'share' while that export runs; everything else waits.
  String? _running;

  bool get _busy => _running != null;

  static const Map<CardShape, double> _previewWidth = {
    CardShape.feed: 84,
    CardShape.portrait: 80,
    CardShape.story: 72,
  };

  String get _fileName {
    final slug = widget.content.reference.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '_',
    );
    return 'snippet_${slug}_${_shape.name}${_hd ? '_hd' : ''}';
  }

  Future<void> _run(
    String id,
    Future<void> Function(Services s, Uint8List png) action,
  ) async {
    if (_busy) return;
    final services = Services.of(context);
    setState(() => _running = id);
    try {
      final boundary =
          _boundaryKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final ratio = _shape.exportWidth(hd: _hd) / boundary.size.width;
      final png = await services.export.capturePng(boundary, pixelRatio: ratio);
      await action(services, png);
    } catch (e) {
      debugPrint('Export failed: $e');
      if (mounted) {
        showOverlayToast(context, 'Could not export the image. Try again.');
      }
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  Future<void> _saveImage() => _run('save', (s, png) async {
    final saved = await s.export.saveToGallery(png, name: _fileName);
    if (!mounted) return;
    if (saved == null || !saved.canView) {
      showOverlayToast(context, 'Saved to Photos');
      return;
    }
    showOverlayToast(
      context,
      'Saved to Photos',
      actionLabel: 'View',
      onAction: () => unawaited(_openSaved(s, saved)),
    );
  });

  Future<void> _openSaved(Services s, SavedGalleryImage saved) async {
    final opened = await s.export.openSaved(saved);
    if (!opened && mounted) {
      showOverlayToast(context, 'Could not open the photo.');
    }
  }

  Future<void> _share(BuildContext anchor) {
    final origin = shareAnchorOf(anchor);
    return _run('share', (s, png) async {
      final config = await s.contentConfig.load();
      await s.export.share(
        png,
        name: _fileName,
        text: config.captionFor(widget.content),
        sharePositionOrigin: origin,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Share it',
                style: SnippetFonts.display(
                  32,
                  color: c.ink,
                  letterSpacing: -1.3,
                  height: 1,
                ),
              ),
            ),
            CircleButton(
              tooltip: 'Close',
              icon: Icons.close_rounded,
              onPressed: () => Navigator.of(context).pop(),
              background: c.stone2,
              foreground: c.ink,
              borderColor: c.stone2,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Each shape gets its own layout, so nothing gets cropped.',
          style: SnippetFonts.body(11.5, color: c.inkDim),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final s in _shapes)
              Expanded(
                child: ShapeOption(
                  key: Key('shape-${s.name}'),
                  shape: s,
                  content: widget.content,
                  style: widget.style,
                  variant: widget.variant,
                  showMark: _mark,
                  selected: s == _shape,
                  width: _previewWidth[s]!,
                  boundaryKey: s == _shape ? _boundaryKey : null,
                  onTap: _busy ? null : () => setState(() => _shape = s),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border.symmetric(
              horizontal: BorderSide(color: c.stone2, width: 1),
            ),
          ),
          child: Column(
            children: [
              ExportToggleRow(
                label: 'Small Snippet mark',
                value: _mark,
                onChanged: (v) {
                  if (!_busy) setState(() => _mark = v);
                },
              ),
              const SizedBox(height: 8),
              ExportToggleRow(
                key: const Key('hd-export'),
                label: 'HD quality',
                detail:
                    'PNG · ${_shape.exportWidth(hd: _hd)} × '
                    '${_shape.exportHeight(hd: _hd)} px',
                value: _hd,
                onChanged: (v) {
                  if (!_busy) setState(() => _hd = v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Expanded(
              flex: 10,
              child: PillButton(
                key: const Key('save-image'),
                label: 'Save image',
                icon: Icons.download_rounded,
                onPressed: _busy ? null : _saveImage,
                busy: _running == 'save',
                foreground: c.ink,
                fontSize: 12.7,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 13,
              child: Builder(
                builder: (buttonContext) => PillButton(
                  key: const Key('share-image'),
                  label: 'Share',
                  icon: Icons.share_rounded,
                  onPressed: _busy ? null : () => _share(buttonContext),
                  busy: _running == 'share',
                  background: c.cobalt,
                  foreground: c.white,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
