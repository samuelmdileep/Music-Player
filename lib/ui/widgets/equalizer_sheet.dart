import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/player_provider.dart';

class EqualizerSheet extends StatefulWidget {
  const EqualizerSheet({super.key});

  @override
  State<EqualizerSheet> createState() => _EqualizerSheetState();
}

class _EqualizerSheetState extends State<EqualizerSheet> {
  final List<String> _presets = ['Custom', 'Normal', 'Pop', 'Rock', 'Bass Boost'];
  String _selectedPreset = 'Custom';

  // Helper function to map presets to actual decibel (dB) values
  void _applyPreset(String preset, PlayerProvider provider) {
    if (provider.eqParams == null) return;
    
    final int numBands = provider.eqParams!.bands.length;
    List<double> targetGains = [];

    // Standard 5-band EQ values (roughly 60Hz, 230Hz, 910Hz, 3.6kHz, 14kHz)
    switch (preset) {
      case 'Normal':
        targetGains = [0.0, 0.0, 0.0, 0.0, 0.0];
        break;
      case 'Pop':
        targetGains = [-2.0, 2.0, 5.0, 2.0, -2.0];
        break;
      case 'Rock':
        targetGains = [5.0, 3.0, -1.0, 3.0, 5.0];
        break;
      case 'Bass Boost':
        targetGains = [8.0, 5.0, 0.0, 0.0, 0.0];
        break;
      case 'Custom':
      default:
        return; // Leave the sliders exactly where they are
    }

    // Apply the values safely to the hardware limits of your specific phone
    for (int i = 0; i < numBands && i < targetGains.length; i++) {
      double clampedGain = targetGains[i].clamp(
        provider.eqParams!.minDecibels,
        provider.eqParams!.maxDecibels,
      );
      provider.setEqBand(i, clampedGain);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    
    // Connect to the provider safely
    final provider = Provider.of<PlayerProvider>(context);
    final eqParams = provider.eqParams;
    final isEqEnabled = provider.isEqEnabled;

    return Container(
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor, 
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        border: Border(top: BorderSide(color: primaryColor.withOpacity(0.3), width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Header & Master Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Equalizer',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              Switch(
                value: isEqEnabled, 
                activeColor: primaryColor,
                onChanged: eqParams != null ? (value) {
                  provider.toggleEqualizer(value); 
                } : null,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 2. Presets Selection
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _presets.length,
              itemBuilder: (context, index) {
                final preset = _presets[index];
                final isSelected = _selectedPreset == preset;
                
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(preset),
                    selected: isSelected,
                    selectedColor: primaryColor.withOpacity(0.2),
                    backgroundColor: Colors.transparent,
                    side: BorderSide(
                      color: isSelected ? primaryColor : Colors.white24,
                    ),
                    labelStyle: TextStyle(
                      color: isSelected ? primaryColor : Colors.white70,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: isEqEnabled ? (selected) {
                      setState(() {
                        _selectedPreset = preset;
                      });
                      // TRIGGER THE PRESET LOGIC HERE
                      _applyPreset(preset, provider);
                    } : null,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 30),

          // 3. Dynamic Band Sliders
          if (eqParams != null && eqParams.bands.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(eqParams.bands.length, (index) {
                final band = eqParams.bands[index];
                
                String freqText;
                if (band.centerFrequency >= 1000) {
                  freqText = '${(band.centerFrequency / 1000).toStringAsFixed(1)}k';
                } else {
                  freqText = '${band.centerFrequency.toInt()}';
                }

                return Column(
                  children: [
                    Text(
                      '${band.gain > 0 ? '+' : ''}${band.gain.toStringAsFixed(1)}',
                      style: TextStyle(
                        color: isEqEnabled ? primaryColor : Colors.white54, 
                        fontSize: 12, 
                        fontWeight: FontWeight.w600
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 150,
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            disabledActiveTrackColor: primaryColor.withOpacity(0.3),
                            disabledInactiveTrackColor: Colors.white10,
                            disabledThumbColor: primaryColor.withOpacity(0.5),
                          ),
                          child: Slider(
                            value: band.gain, 
                            min: eqParams.minDecibels,
                            max: eqParams.maxDecibels,
                            onChanged: isEqEnabled ? (value) {
                              provider.setEqBand(index, value); 
                              // If user manually moves a slider, auto-switch to "Custom" preset
                              if (_selectedPreset != 'Custom') {
                                setState(() {
                                  _selectedPreset = 'Custom'; 
                                });
                              }
                            } : null,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      freqText, 
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                );
              }),
            )
          else 
            const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text("Equalizer not supported or loading on this device.", style: TextStyle(color: Colors.white54)),
            ),
            
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}