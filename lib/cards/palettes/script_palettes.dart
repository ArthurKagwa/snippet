import 'package:flutter/painting.dart';

import '../card_palette.dart';

/// Colourways for the handwritten styles, Quill and Jotter.
abstract final class ScriptPalettes {
  static const Color _cream = Color(0xFFF6F1E4);
  static const Color _ink = Color(0xFF241C14);
  static const Color _gold = Color(0xFFD4A84B);

  static const List<CardVariant> quill = [
    CardVariant(
      id: 'inkwell',
      name: 'Inkwell',
      swatch: Color(0xFF1C2430),
      palette: CardPalette(
        background: Color(0xFF1C2430),
        ink: _cream,
        accent: _gold,
        accentDim: Color(0xFF8C7350),
      ),
    ),
    CardVariant(
      id: 'spruce',
      name: 'Spruce',
      swatch: Color(0xFF1E3A32),
      palette: CardPalette(
        background: Color(0xFF1E3A32),
        ink: _cream,
        accent: _gold,
        accentDim: Color(0xFF7E8A80),
      ),
    ),
    CardVariant(
      id: 'berry',
      name: 'Berry',
      swatch: Color(0xFF6E2430),
      palette: CardPalette(
        background: Color(0xFF6E2430),
        ink: _cream,
        accent: Color(0xFFE7C98A),
        accentDim: Color(0xFFC4A0A6),
      ),
    ),
    CardVariant(
      id: 'paper',
      name: 'Paper',
      swatch: _cream,
      palette: CardPalette(
        background: _cream,
        ink: _ink,
        accent: Color(0xFF8F3D3A),
        accentDim: Color(0xFFC4B4A4),
      ),
    ),
  ];

  static const List<CardVariant> jotter = [
    CardVariant(
      id: 'kraft',
      name: 'Kraft',
      swatch: Color(0xFFF3E6D0),
      palette: CardPalette(
        background: Color(0xFFF3E6D0),
        ink: Color(0xFF2C241C),
        accent: Color(0xFF8C4A2F),
        accentDim: Color(0xFFC4B09A),
      ),
    ),
    CardVariant(
      id: 'midnight',
      name: 'Midnight',
      swatch: Color(0xFF1A1814),
      palette: CardPalette(
        background: Color(0xFF1A1814),
        ink: _cream,
        accent: _gold,
        accentDim: Color(0xFF8A7040),
      ),
    ),
    CardVariant(
      id: 'pine',
      name: 'Pine',
      swatch: Color(0xFF24352C),
      palette: CardPalette(
        background: Color(0xFF24352C),
        ink: _cream,
        accent: Color(0xFFD7C4A1),
        accentDim: Color(0xFF7E8A80),
      ),
    ),
  ];
}
