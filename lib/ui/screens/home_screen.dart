import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart' as oaq;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../providers/player_provider.dart';
import '../../models/song_model.dart';
import 'player_view.dart';

// ============================================================================
// 1. MAIN HOME SCREEN WIDGET
// ============================================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final oaq.OnAudioQuery _audioQuery = oaq.OnAudioQuery();
  final ScrollController _scrollController = ScrollController();
  
  bool _hasPermission = false;
  bool _isLoading = true;
  
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  
  List<SongModel> _allSongs = [];
  List<SongModel> _filteredSongs = []; 
  Map<String, List<SongModel>> _folders = {};

  final List<String> _scrollBarChars = [
    '♥',
    ...List.generate(26, (index) => String.fromCharCode(index + 65)),
    ...List.generate(10, (index) => index.toString())
  ];
  
  String? _draggingLetter; 

  @override
  void initState() {
    super.initState();
    // ✅ BUG FIXED: Wait for the screen to render before asking for permissions!
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPermissionsAndFetch();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================================
  // 2. FLUID SCROLL LOGIC
  // ============================================================================
  
  void _handleFastScroll(double dy, double maxHeight) {
    if (!_scrollController.hasClients || _filteredSongs.isEmpty) return;

    double percentage = (dy / maxHeight).clamp(0.0, 1.0);
    double maxScroll = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(percentage * maxScroll);

    int charIndex = (percentage * (_scrollBarChars.length - 1)).round();
    String currentLetter = _scrollBarChars[charIndex];

    if (_draggingLetter != currentLetter) {
      setState(() {
        _draggingLetter = currentLetter;
      });
    }
  }

  // ============================================================================
  // 3. PERMISSIONS & DATA FETCHING
  // ============================================================================

  Future<void> _checkPermissionsAndFetch() async {
    var status = await Permission.audio.request();
    if (status.isDenied) {
      status = await Permission.storage.request();
    }

    if (status.isGranted) {
      setState(() => _hasPermission = true);
      _fetchAudioFiles();
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAudioFiles() async {
    setState(() => _isLoading = true);
    
    List<oaq.SongModel> deviceSongs = await _audioQuery.querySongs(
      sortType: oaq.SongSortType.TITLE,
      orderType: oaq.OrderType.ASC_OR_SMALLER,
      uriType: oaq.UriType.EXTERNAL,
      ignoreCase: true,
    );

    List<SongModel> mappedSongs = deviceSongs
        .where((song) => (song.duration ?? 0) >= 60000) 
        .map((song) {
      return SongModel(
        id: song.id.toString(),
        title: song.title,
        artist: song.artist ?? '<Unknown>',
        album: song.album ?? '<Unknown>',
        uri: song.data, 
        duration: Duration(milliseconds: song.duration ?? 0),
      );
    }).toList();

    mappedSongs.sort((a, b) {
      String titleA = a.title.trim().toUpperCase();
      String titleB = b.title.trim().toUpperCase();
      if (titleA.isEmpty) return 1;
      if (titleB.isEmpty) return -1;
      bool isDigitA = RegExp(r'^[0-9]').hasMatch(titleA);
      bool isDigitB = RegExp(r'^[0-9]').hasMatch(titleB);
      bool isLetterA = RegExp(r'^[A-Z]').hasMatch(titleA);
      bool isLetterB = RegExp(r'^[A-Z]').hasMatch(titleB);
      int getPriority(bool isLetter, bool isDigit) {
        if (isLetter) return 1; 
        if (isDigit) return 2;  
        return 3;               
      }
      int priorityA = getPriority(isLetterA, isDigitA);
      int priorityB = getPriority(isLetterB, isDigitB);
      if (priorityA != priorityB) return priorityA.compareTo(priorityB);
      return titleA.compareTo(titleB);
    });

    Map<String, List<SongModel>> groupedFolders = {};
    for (var song in mappedSongs) {
      String folderName = _extractFolderName(song.uri);
      if (!groupedFolders.containsKey(folderName)) groupedFolders[folderName] = [];
      groupedFolders[folderName]!.add(song);
    }

    setState(() {
      _allSongs = mappedSongs;
      _filteredSongs = mappedSongs; 
      _folders = groupedFolders;
      _isLoading = false;
    });
  }

  String _extractFolderName(String path) {
    try {
      final parts = path.split('/');
      return parts[parts.length - 2];
    } catch (e) {
      return "Unknown Folder";
    }
  }

  // ============================================================================
  // 4. SEARCH LOGIC
  // ============================================================================

  void _filterSearch(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredSongs = _allSongs;
      } else {
        _filteredSongs = _allSongs.where((song) {
          return song.title.toLowerCase().contains(query.toLowerCase()) ||
                 song.artist.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  Widget _buildSearchBar(Color primaryColor) {
    return Container(
      key: const ValueKey('search_bar'), 
      height: 42,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white.withOpacity(0.2), primaryColor.withOpacity(0.15)],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true, 
        style: const TextStyle(color: Colors.white, fontSize: 16),
        decoration: InputDecoration(
          hintText: 'Search songs or artists...',
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
          prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.7), size: 22),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
        onChanged: _filterSearch,
      ),
    );
  }

  // ============================================================================
  // 5. MAIN UI BUILDER
  // ============================================================================

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return DefaultTabController(
      length: 2, 
      child: Scaffold(
        backgroundColor: bgColor,
        body: !_hasPermission 
          ? Center(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                onPressed: _checkPermissionsAndFetch,
                icon: const Icon(Icons.folder_shared, color: Colors.black87),
                label: const Text('Grant Storage Permission', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
              ),
            )
          : Stack(
              children: [
                NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) {
                    return [
                      SliverAppBar(
                        expandedHeight: 120.0, floating: true, pinned: true, elevation: 0,
                        backgroundColor: Colors.transparent, 
                        flexibleSpace: ClipRRect(
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.white.withOpacity(0.1), primaryColor.withOpacity(0.15)],
                                ),
                                border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.1)))
                              ),
                            ),
                          ),
                        ),
                        title: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: _isSearching
                              ? _buildSearchBar(primaryColor)
                              : Container(
                                  key: const ValueKey('header_title'), 
                                  height: 42, alignment: Alignment.centerLeft,
                                  child: const Text('My Library', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 28)),
                                ),
                        ),
                        bottom: TabBar(
                          indicatorColor: primaryColor,
                          labelColor: primaryColor,
                          unselectedLabelColor: Colors.white54,
                          tabs: const [Tab(text: 'SONGS'), Tab(text: 'FOLDERS')],
                        ),
                        actions: [
                          IconButton(
                            icon: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: Icon(_isSearching ? Icons.close : Icons.search, key: ValueKey(_isSearching), color: Colors.white),
                            ), 
                            onPressed: () {
                              FocusScope.of(context).unfocus(); 
                              setState(() {
                                _isSearching = !_isSearching;
                                if (!_isSearching) { _searchController.clear(); _filterSearch(''); }
                              });
                            },
                          ),
                        ],
                      ),
                    ];
                  },
                  body: TabBarView(
                    children: [
                      _buildSongsList(_filteredSongs),
                      _buildFoldersList(),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SafeArea(child: GlassMiniPlayer(primaryColor: primaryColor)),
                ),
              ],
            ),
      ),
    );
  }

  // ============================================================================
  // 6. LIST VIEW BUILDERS (SONGS & FOLDERS)
  // ============================================================================

Widget _buildSongsList(List<SongModel> songs) {
    if (_isLoading) return Center(child: CircularProgressIndicator(color: Theme.of(context).primaryColor));
    if (songs.isEmpty) return const Center(child: Text("No music found", style: TextStyle(color: Colors.white54)));
    
    final favorites = context.select<PlayerProvider, Set<String>>((provider) => provider.favorites);
    
    // Performance improvement: create a stable display list 
    List<SongModel> displaySongs = List.from(songs);
    displaySongs.sort((a, b) {
      bool aFav = favorites.contains(a.id);
      bool bFav = favorites.contains(b.id);
      if (aFav && !bFav) return -1; 
      if (!aFav && bFav) return 1;  
      return 0; 
    });

    return Stack(
      children: [
        ListView.builder(
          controller: _scrollController,
          itemExtent: 72.0, 
          padding: const EdgeInsets.only(bottom: 130, top: 10), 
          itemCount: displaySongs.length,
          itemBuilder: (context, index) {
            final song = displaySongs[index];
            final isFav = favorites.contains(song.id); 

            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              leading: Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: oaq.QueryArtworkWidget(
                    id: int.parse(song.id),
                    type: oaq.ArtworkType.AUDIO,
                    nullArtworkWidget: Icon(Icons.music_note, color: Theme.of(context).primaryColor.withOpacity(0.7)),
                  ),
                ),
              ),
              title: Text(song.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(song.artist, style: TextStyle(color: Colors.white.withOpacity(0.5)), maxLines: 1, overflow: TextOverflow.ellipsis),
              
              trailing: IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.redAccent : Colors.white38,
                  size: 20,
                ),
                onPressed: () {
                  // Assuming your PlayerProvider has this method. Adjust if named differently.
                  context.read<PlayerProvider>().toggleFavorite(song.id);
                },
              ),              
              onTap: () {
                Provider.of<PlayerProvider>(context, listen: false).setQueue(displaySongs, index);
              },
            );
          },
        ),

        // Fluid Scrollbar UI
        if (!_isSearching)
          Positioned(
            right: 5,
            top: 20,
            bottom: 140, 
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onVerticalDragUpdate: (details) => _handleFastScroll(details.localPosition.dy, constraints.maxHeight),
                  onVerticalDragStart: (details) => _handleFastScroll(details.localPosition.dy, constraints.maxHeight),
                  onVerticalDragEnd: (details) => setState(() => _draggingLetter = null),
                  child: Container(
                    width: 24,
                    color: Colors.transparent, 
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: _scrollBarChars.map((char) {
                        bool isActive = _draggingLetter == char;
                        Color charColor = isActive ? Theme.of(context).primaryColor : Colors.white38;
                        if (char == '♥' && isActive) charColor = Colors.redAccent;

                        return Expanded( 
                          child: FittedBox( 
                            fit: BoxFit.scaleDown,
                            child: Text(
                              char,
                              style: TextStyle(
                                fontSize: isActive ? 12 : 10,
                                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                color: charColor,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              }
            ),
          ),
          
        // Central Glass Indicator
        if (_draggingLetter != null)
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  width: 100, height: 100,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.5)),
                  ),
                  child: Text(
                    _draggingLetter!, 
                    style: TextStyle(
                      fontSize: 48, 
                      fontWeight: FontWeight.bold, 
                      color: _draggingLetter == '♥' ? Colors.redAccent : Theme.of(context).primaryColor
                    )
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFoldersList() {
    if (_isLoading) return Center(child: CircularProgressIndicator(color: Theme.of(context).primaryColor));
    final folderNames = _folders.keys.toList()..sort();
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 130, top: 10),
      itemCount: folderNames.length,
      itemBuilder: (context, index) {
        final folderName = folderNames[index];
        final songsInFolder = _folders[folderName]!;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
          child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            tileColor: Colors.white.withOpacity(0.05),
            leading: Icon(Icons.folder_rounded, color: Theme.of(context).primaryColor.withOpacity(0.8), size: 36),
            title: Text(folderName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            subtitle: Text('${songsInFolder.length} tracks', style: TextStyle(color: Colors.white.withOpacity(0.5))),
            trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => FolderViewScreen(folderName: folderName, songs: songsInFolder)));
            },
          ),
        );
      },
    );
  }
}
// ============================================================================
// 7. FOLDER VIEW SCREEN
// ============================================================================

class FolderViewScreen extends StatefulWidget {
  final String folderName;
  final List<SongModel> songs;
  const FolderViewScreen({super.key, required this.folderName, required this.songs});

  @override
  State<FolderViewScreen> createState() => _FolderViewScreenState();
}

class _FolderViewScreenState extends State<FolderViewScreen> {
  final ScrollController _scrollController = ScrollController();
  String? _draggingLetter;
  
  final List<String> _scrollBarChars = [
    ...List.generate(26, (index) => String.fromCharCode(index + 65)),
    ...List.generate(10, (index) => index.toString())
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _handleFastScroll(double dy, double maxHeight) {
    if (!_scrollController.hasClients || widget.songs.isEmpty) return;

    double percentage = (dy / maxHeight).clamp(0.0, 1.0);
    double maxScroll = _scrollController.position.maxScrollExtent;
    _scrollController.jumpTo(percentage * maxScroll);

    int charIndex = (percentage * (_scrollBarChars.length - 1)).round();
    String currentLetter = _scrollBarChars[charIndex];

    if (_draggingLetter != currentLetter) {
      setState(() {
        _draggingLetter = currentLetter;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        title: Text(widget.folderName, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          ListView.builder(
            controller: _scrollController, 
            padding: const EdgeInsets.only(bottom: 130, top: 10), 
            itemCount: widget.songs.length,
            itemBuilder: (context, index) {
              final song = widget.songs[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                leading: Container(
                   width: 50, height: 50,
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: oaq.QueryArtworkWidget(
                      id: int.parse(song.id),
                      type: oaq.ArtworkType.AUDIO,
                      nullArtworkWidget: Icon(Icons.music_note, color: primaryColor.withOpacity(0.7)),
                    ),
                  ),
                ),
                title: Text(song.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(song.artist, style: TextStyle(color: Colors.white.withOpacity(0.5)), maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () {
                  Provider.of<PlayerProvider>(context, listen: false).setQueue(widget.songs, index);
                },
              );
            },
          ),

          Positioned(
            right: 5,
            top: 20,
            bottom: 140, 
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onVerticalDragUpdate: (details) => _handleFastScroll(details.localPosition.dy, constraints.maxHeight),
                  onVerticalDragStart: (details) => _handleFastScroll(details.localPosition.dy, constraints.maxHeight),
                  onVerticalDragEnd: (details) => setState(() => _draggingLetter = null),
                  child: Container(
                    width: 24,
                    color: Colors.transparent, 
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: _scrollBarChars.map((char) {
                        bool isActive = _draggingLetter == char;
                        return Expanded( 
                          child: FittedBox( 
                            fit: BoxFit.scaleDown,
                            child: Text(
                              char,
                              style: TextStyle(
                                fontSize: isActive ? 12 : 10,
                                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                color: isActive ? Theme.of(context).primaryColor : Colors.white38,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              }
            ),
          ),
          
          if (_draggingLetter != null)
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    width: 100, height: 100,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.5)),
                    ),
                    child: Text(_draggingLetter!, style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)),
                  ),
                ),
              ),
            ),

          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(child: GlassMiniPlayer(primaryColor: primaryColor)),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 8. GLASS MINI PLAYER (OPTIMIZED FOR NO FLICKERING)
// ============================================================================

class GlassMiniPlayer extends StatelessWidget {
  final Color primaryColor;
  const GlassMiniPlayer({super.key, required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    final currentTrack = context.select<PlayerProvider, SongModel?>((provider) => provider.currentTrack);
    
    if (currentTrack == null) return const SizedBox.shrink(); 

    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PlayerView())),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16.0, 0, 16.0, 16.0),
        height: 72,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.white.withOpacity(0.15), primaryColor.withOpacity(0.1)],
                    ),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48, height: 48,
                        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: oaq.QueryArtworkWidget(
                            key: ValueKey(currentTrack.id), 
                            id: int.parse(currentTrack.id),
                            type: oaq.ArtworkType.AUDIO,
                            nullArtworkWidget: Icon(Icons.album, color: primaryColor.withOpacity(0.8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(currentTrack.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(currentTrack.artist, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),  
                            icon: const Icon(Icons.skip_previous, color: Colors.white, size: 28),
                            onPressed: () => context.read<PlayerProvider>().skipPrevious(), 
                          ),
                          const SizedBox(width: 8),
                          Selector<PlayerProvider, bool>(
                            selector: (context, provider) => provider.isPlaying,
                            builder: (context, isPlaying, child) {
                              return IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: Icon(isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, color: Colors.white, size: 36),
                                onPressed: () => context.read<PlayerProvider>().togglePlayPause(),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(Icons.skip_next, color: Colors.white, size: 28),
                            onPressed: () => context.read<PlayerProvider>().skipNext(), 
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                Positioned(
                  bottom: 0, left: 0,
                  child: Consumer<PlayerProvider>(
                    builder: (context, provider, child) {
                      double progress = 0.0;
                      if (provider.totalDuration.inMilliseconds > 0) {
                        progress = (provider.currentPosition.inMilliseconds / provider.totalDuration.inMilliseconds).clamp(0.0, 1.0);
                      }
                      return Container(
                        height: 3,
                        width: MediaQuery.of(context).size.width * progress,
                        decoration: BoxDecoration(color: primaryColor, boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.6), blurRadius: 4)]),
                      );
                    }
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}