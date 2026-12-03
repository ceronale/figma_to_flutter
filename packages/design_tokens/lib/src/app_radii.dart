import 'package:flutter/material.dart';

abstract final class AppRadii {
  static const sm = 4.0;
  static const md = 8.0;
  static const lg = 10.0;
  static const xl = 12.0;
  static const pill = 24.0;

  static final borderSm = BorderRadius.circular(sm);
  static final borderMd = BorderRadius.circular(md);
  static final borderPill = BorderRadius.circular(pill);
}
