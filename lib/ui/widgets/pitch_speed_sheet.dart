import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/player_provider.dart';

class PitchSpeedSheet extends StatefulWidget {
  const PitchSpeedSheet({super.key});

  @override
  State<PitchSpeedSheet> createState() => _PitchSpeedSheetState();
}

class _PitchSpeedSheetState extends State<PitchSpeedSheet> {
  double _playbackSpeed = 1.0;
  double _pitch = 1.0;

  @override
  void initState() {
    super.initState();
    // Fetch the current engine values when the sheet opens so the sliders match reality
    final provider = Provider.of<PlayerProvider>(context, listen: false);
    _playbackSpeed = provider.playbackSpeed;
    _pitch = provider.pitch;
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final provider = Provider.of<PlayerProvider>(context, listen: false);

    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor, // Matches your app's deep theme
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(top: BorderSide(color: primaryColor.withOpacity(0.3), width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Playback Controls',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: () {
                  // Reset both local UI and the actual audio engine
                  setState(() {
                    _playbackSpeed = 1.0;
                    _pitch = 1.0;
                  });
                  provider.setSpeed(1.0);
                  provider.setPitch(1.0);
                },
                child: Text('Reset', style: TextStyle(color: primaryColor, fontSize: 16)),
              ),
            ],
          ),
          const SizedBox(height: 30),

          // Speed Control
          _buildControlSlider(
            title: 'Speed',
            value: _playbackSpeed,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            unit: 'x',
            activeColor: primaryColor,
            onChanged: (value) {
              setState(() {
                _playbackSpeed = value;
              });
              provider.setSpeed(value); // Tells just_audio to speed up!
            },
          ),
          
          const SizedBox(height: 20),

          // Pitch Control
          _buildControlSlider(
            title: 'Pitch',
            value: _pitch,
            min: 0.5,
            max: 2.0,
            divisions: 15,
            unit: 'x', // Changed to 'x' since just_audio pitch is a multiplier, not strict semitones
            activeColor: primaryColor,
            onChanged: (value) {
              setState(() {
                _pitch = value;
              });
              provider.setPitch(value); // Tells just_audio to alter the pitch!
            },
          ),
          
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Helper widget for consistent slider rows
  Widget _buildControlSlider({
    required String title,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required String unit,
    required Color activeColor,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 16)),
            Text(
              '${value.toStringAsFixed(2)}$unit',
              style: TextStyle(color: activeColor, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: activeColor,
            inactiveTrackColor: Colors.white10,
            thumbColor: activeColor,
            overlayColor: activeColor.withOpacity(0.2),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}