import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get darkTheme {
    // A sleek, vibrant light blue
    const Color primaryBlue = Color(0xFF00D2FF); 
    
    return ThemeData(
      brightness: Brightness.dark,
      // A very deep navy/midnight blue makes the light blue pop better than pure black
      scaffoldBackgroundColor: const Color(0xFF050B14), 
      primaryColor: primaryBlue, 
      iconTheme: const IconThemeData(color: Colors.white),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: primaryBlue,
        inactiveTrackColor: Colors.white.withOpacity(0.2),
        thumbColor: primaryBlue,
        overlayColor: primaryBlue.withOpacity(0.2),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
      ),
    );
  }
}