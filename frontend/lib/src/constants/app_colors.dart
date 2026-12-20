import 'package:flutter/material.dart';

abstract final class AppColors {
  static const orange = Color(0xFFC64F10);
  static const paleOrange = Color(0xFFFFEEE4);

  /// Point bleu de la position de l'utilisateur sur la carte.
  static const mapUserLocation = Color(0xFF2F6FED);

  /// Halo semi-transparent du cercle de proximité autour de l'utilisateur.
  static const mapUserLocationHalo = Color(0x332F6FED);

  /// Fond affiché tant que les tuiles de la carte ne sont pas chargées.
  static const mapBackground = Color(0xFFF4F1E8);
}
