import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/player_provider.dart';
import '../../models/song_model.dart';
import 'equalizer_sheet.dart';
import 'pitch_speed_sheet.dart';

class GlassControls extends StatefulWidget {
  const GlassControls({super.key});

  @override
  State<GlassControls> createState() => _GlassControlsState();
}

class _GlassControlsState extends State<GlassControls> {
  // Tracks slider dragging to prevent the thumb from jumping while seeking
  bool _isDragging = false;
  double _dragValue = 0.0;

  // Helper method for formatting duration into MM:SS
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }

// --- UPGRADED: Premium Sleep Timer Bottom Sheet ---
  void _showTimerSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final primaryColor = Theme.of(context).primaryColor;
        
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              border: Border(top: BorderSide(color: Colors.white.withOpacity(0.2))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(2)),
                ),
                
                const Text("Sleep Timer", style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                const SizedBox(height: 24),
                
                Consumer<PlayerProvider>(
                  builder: (context, provider, child) {
                    final isTimerOn = provider.isTimerActive;
                    final isStopAfter = provider.stopAfterCurrent;
                    final activeDur = provider.activeTimerDuration; // <-- Get the specific duration

                    Widget timerCard(String title, IconData icon, bool isActive, VoidCallback onTap) {
                      return GestureDetector(
                        onTap: onTap,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: isActive ? primaryColor.withOpacity(0.15) : Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isActive ? primaryColor : Colors.transparent, width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Icon(icon, color: isActive ? primaryColor : Colors.white70, size: 28),
                              const SizedBox(height: 8),
                              Text(title, style: TextStyle(color: isActive ? primaryColor : Colors.white70, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
                            ],
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: timerCard("Off", Icons.timer_off_outlined, !isTimerOn && !isStopAfter, () => provider.cancelSleepTimer())),
                            const SizedBox(width: 16),
                            Expanded(child: timerCard("End of Song", Icons.music_note_outlined, isStopAfter, () => provider.setStopAfterCurrent())),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            // FIXED: Now we check if the active duration exactly matches the button!
                            Expanded(child: timerCard("15 Min", Icons.access_time, activeDur?.inMinutes == 15, () => provider.startSleepTimer(const Duration(minutes: 15)))),
                            const SizedBox(width: 16),
                            Expanded(child: timerCard("30 Min", Icons.update, activeDur?.inMinutes == 30, () => provider.startSleepTimer(const Duration(minutes: 30)))),
                            const SizedBox(width: 16),
                            Expanded(child: timerCard("60 Min", Icons.hourglass_bottom, activeDur?.inMinutes == 60, () => provider.startSleepTimer(const Duration(hours: 1)))),
                          ],
                        ),
                      ],
                    );
                  }
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    
    // --- Listen to Track, Favorites, and Timer states ---
    final track = context.select<PlayerProvider, SongModel?>((p) => p.currentTrack);
    final playbackMode = context.select<PlayerProvider, PlaybackMode>((p) => p.playbackMode);
    final isFav = context.select<PlayerProvider, bool>((p) => p.isFavorite(track?.id ?? ''));
    
    // Check if either the strict timer OR the "End of Song" timer is active
    final isTimerActive = context.select<PlayerProvider, bool>((p) => p.isTimerActive || p.stopAfterCurrent);

    // Determine correct icon for Playback Mode (Repeat / Shuffle)
    IconData modeIcon;
    Color modeColor = primaryColor;
    if (playbackMode == PlaybackMode.shuffle) {
      modeIcon = Icons.shuffle;
    } else if (playbackMode == PlaybackMode.repeatOne) {
      modeIcon = Icons.repeat_one;
    } else {
      modeIcon = Icons.repeat;
      modeColor = Colors.white54; // Dim it when it's just normal sequence
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25), 
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.4),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).primaryColor.withOpacity(0.15),
                blurRadius: 30,
                spreadRadius: -10,
              ), 
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              
              // --- Top Row for Favorite & Timer ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: isFav ? Colors.redAccent : Colors.white54),
                    onPressed: () {
                      if (track != null) context.read<PlayerProvider>().toggleFavorite(track.id);
                    },
                  ),
                  IconButton(
                    icon: Icon(isTimerActive ? Icons.timer : Icons.timer_outlined, color: isTimerActive ? primaryColor : Colors.white54),
                    // Just pass context to our new upgraded method
                    onPressed: () => _showTimerSheet(context),
                  ),
                ],
              ),

              // --- 1. Live Progress Slider & Timers ---
              Consumer<PlayerProvider>(
                builder: (context, provider, child) {
                  final currentPos = provider.currentPosition;
                  final totalDur = provider.totalDuration;
                  
                  // Calculate remaining time
                  final remainingTime = totalDur - (_isDragging 
                      ? Duration(milliseconds: (_dragValue * totalDur.inMilliseconds).toInt()) 
                      : currentPos);
                      
                  // Calculate slider value safely
                  double sliderValue = 0.0;
                  if (totalDur.inMilliseconds > 0) {
                    sliderValue = currentPos.inMilliseconds / totalDur.inMilliseconds;
                  }
                  sliderValue = sliderValue.clamp(0.0, 1.0);

                  return Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                        ),
                        child: Slider(
                          value: _isDragging ? _dragValue : sliderValue,
                          onChanged: (value) {
                            setState(() {
                              _isDragging = true;
                              _dragValue = value;
                            });
                          },
                          onChangeEnd: (value) {
                            final seekMillis = (value * totalDur.inMilliseconds).toInt();
                            provider.seek(Duration(milliseconds: seekMillis));
                            setState(() {
                              _isDragging = false;
                            });
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDuration(_isDragging 
                                ? Duration(milliseconds: (_dragValue * totalDur.inMilliseconds).toInt()) 
                                : currentPos), 
                            style: const TextStyle(color: Colors.white70)
                          ),
                          
                          // --- SHUFFLE/REPEAT TOGGLE ---
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(modeIcon, color: modeColor, size: 22),
                            onPressed: () => context.read<PlayerProvider>().togglePlaybackMode(), 
                          ),
                          
                          Text(
                            '-${_formatDuration(remainingTime)}', 
                            style: const TextStyle(color: Colors.white70)
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 15),

              // --- 2. Playback & Bottom Sheet Controls ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: const Icon(Icons.speed, color: Colors.white), 
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent, 
                        isScrollControlled: true,
                        builder: (context) => const PitchSpeedSheet(),
                      );
                    }, 
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_previous, size: 36, color: Colors.white),
                    onPressed: () => context.read<PlayerProvider>().skipPrevious(),
                  ),
                  
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).primaryColor,
                    ),
                    child: Selector<PlayerProvider, bool>(
                      selector: (context, provider) => provider.isPlaying,
                      builder: (context, isPlaying, child) {
                        return IconButton(
                          icon: Icon(
                            isPlaying ? Icons.pause : Icons.play_arrow, 
                            color: Colors.black, 
                            size: 40
                          ),
                          onPressed: () => context.read<PlayerProvider>().togglePlayPause(),
                        );
                      },
                    ),
                  ),
                  
                  IconButton(
                    icon: const Icon(Icons.skip_next, size: 36, color: Colors.white),
                    onPressed: () => context.read<PlayerProvider>().skipNext(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.tune, color: Colors.white),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent, 
                        isScrollControlled: true,
                        builder: (context) => const EqualizerSheet(),
                      );
                    }, 
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}