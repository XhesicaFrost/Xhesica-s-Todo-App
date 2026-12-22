import 'package:flutter/material.dart';
import '../models/deadline.dart';

abstract final class PanelStyle {
  static const background = Color(0xff0d1015);
  static const surface = Color(0xff191e26);
  static const border = Color(0xff2b323d);
  static const track = Color(0xff343e4c);
  static const text = Color(0xfff1f4f8);
  static const muted = Color(0xffa3afbf);
  static const mint = Color(0xff66f0c4);
  static const hudFont = 'ChakraPetch';
  static const digits = [FontFeature.tabularFigures()];
}

extension HorizonStyle on Horizon {
  Color get color => switch (this) {
    Horizon.late => const Color(0xffff7c84),
    Horizon.day => const Color(0xffffb568),
    Horizon.week => const Color(0xff80b2ff),
    Horizon.later => PanelStyle.mint,
  };
}
