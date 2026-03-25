import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:on_audio_query/on_audio_query.dart' as oaq;

import '../../providers/player_provider.dart';
import '../../models/song_model.dart'; // Make sure this is imported for SongModel
import '../widgets/glass_controls.dart';

class PlayerView extends StatelessWidget {
  const PlayerView({super.key});

  @override
  Widget build(BuildContext context) {
    // 1. OPTIMIZED: Use context.select to ONLY rebuild when the track changes,
    // completely preventing the album art from flickering while playing.
    final track = context.select<PlayerProvider, SongModel?>((provider) => provider.currentTrack);

    // Fallback if accessed without a track loaded
    if (track == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: Text("No track selected", style: TextStyle(color: Colors.white))),
      );
    }

    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 2. Dynamic Blurred Background based on the Album Art
          oaq.QueryArtworkWidget(
            key: ValueKey('bg_${track.id}'), // OPTIMIZED: Added ValueKey
            id: int.parse(track.id),
            type: oaq.ArtworkType.AUDIO,
            artworkFit: BoxFit.cover,
            nullArtworkWidget: Container(color: Theme.of(context).scaffoldBackgroundColor),
          ),
          
          // The heavy blur and dark overlay to make text readable
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 50, sigmaY: 50),
            child: Container(
              color: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.6),
            ),
          ),

          // 3. Main UI Content
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Custom Top Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down, size: 32, color: Colors.white),
                        onPressed: () => Navigator.pop(context), 
                      ),
                      const Text(
                        'Now Playing',
                        style: TextStyle(
                          color: Colors.white, 
                          fontSize: 16, 
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.more_vert, color: Colors.white),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),

                // 4. Center Art and Track Info
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Massive Album Art
                      Hero(
                        tag: 'album_art_${track.id}', 
                        child: Container(
                          height: MediaQuery.of(context).size.width * 0.75,
                          width: MediaQuery.of(context).size.width * 0.75,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withOpacity(0.2),
                                blurRadius: 40,
                                offset: const Offset(0, 10),
                              ),
                              BoxShadow(
                                color: Colors.black.withOpacity(0.5),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              )
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: oaq.QueryArtworkWidget(
                              key: ValueKey('fg_${track.id}'), // OPTIMIZED: Added ValueKey
                              id: int.parse(track.id),
                              type: oaq.ArtworkType.AUDIO,
                              artworkFit: BoxFit.cover,
                              nullArtworkWidget: Container(
                                color: Colors.white.withOpacity(0.05),
                                child: Icon(Icons.music_note, size: 100, color: primaryColor.withOpacity(0.5)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 40),
                      
                      // Title
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30.0),
                        child: Text(
                          track.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white, 
                            fontSize: 26, 
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      // Artist
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30.0),
                        child: Text(
                          track.artist,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6), 
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),

                // 5. The extracted Modular Controls
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: GlassControls(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}