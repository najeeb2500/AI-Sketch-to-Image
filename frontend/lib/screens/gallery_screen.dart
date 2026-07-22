import 'dart:io';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:http/http.dart' as http;
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';

import '../models/generated_image.dart';
import '../services/firestore_service.dart';
import '../widgets/fullscreen_viewer.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  // Key for RefreshIndicator
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'Latest'; // 'Latest', 'Most Liked', 'My Uploads'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    // A small delay to show the refresh animation, since Firestore streams update automatically.
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Determine cross axis count based on screen width for responsiveness
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount = 2;
    if (screenWidth > 1200) {
      crossAxisCount = 4;
    } else if (screenWidth > 800) {
      crossAxisCount = 3;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F16), // Dark futuristic background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [Colors.cyanAccent, Colors.purpleAccent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          child: const Text(
            'Global Gallery',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 22,
              color: Colors.white,
            ),
          ),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Background Gradient Orbs
          Positioned(
            top: 50,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.cyanAccent.withOpacity(0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.purpleAccent.withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: Column(
              children: [
                _buildSearchAndFilter(),
                Expanded(
                  child: RefreshIndicator(
                    key: _refreshIndicatorKey,
                    onRefresh: _handleRefresh,
                    color: Colors.cyanAccent,
                    backgroundColor: const Color(0xFF161621),
                    child: StreamBuilder<List<GeneratedImage>>(
                      stream: FirestoreService().getPublicGalleryStream(),
                      builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return _buildShimmerGrid(crossAxisCount);
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
                          const SizedBox(height: 16),
                          Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)),
                        ],
                      ),
                    );
                  }

                  var galleryItems = snapshot.data ?? [];
                  
                  // Filter by Search
                  if (_searchQuery.isNotEmpty) {
                    final query = _searchQuery.toLowerCase();
                    galleryItems = galleryItems.where((item) {
                      return item.prompt.toLowerCase().contains(query) ||
                             (item.username?.toLowerCase().contains(query) ?? false);
                    }).toList();
                  }

                  // Filter by Category
                  if (_activeFilter == 'My Uploads') {
                    final currentUser = FirebaseAuth.instance.currentUser;
                    if (currentUser != null) {
                      galleryItems = galleryItems.where((item) => item.userId == currentUser.uid).toList();
                    } else {
                      galleryItems = []; // Not logged in
                    }
                  } else if (_activeFilter == 'Most Liked') {
                    // Create a new list before sorting to avoid mutating the snapshot data directly
                    galleryItems = galleryItems.toList()
                      ..sort((a, b) => b.likesCount.compareTo(a.likesCount));
                  }

                  if (galleryItems.isEmpty) {
                    return _buildEmptyState();
                  }

                  return MasonryGridView.count(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    crossAxisCount: crossAxisCount,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    itemCount: galleryItems.length,
                    itemBuilder: (context, index) {
                      final item = galleryItems[index];
                      return GalleryCard(item: item);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        children: [
          // Search Bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by prompt or username...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
                prefixIcon: const Icon(Icons.search, color: Colors.cyanAccent),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Latest', 'Most Liked', 'My Uploads'].map((filter) {
                final isActive = _activeFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _activeFilter = filter;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: isActive
                            ? const LinearGradient(colors: [Colors.cyanAccent, Colors.purpleAccent])
                            : null,
                        color: isActive ? null : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isActive ? Colors.transparent : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isActive ? Colors.black : Colors.white70,
                          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Colors.cyanAccent, Colors.purpleAccent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.image_not_supported_outlined,
                      size: 80,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'No Artworks Yet',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Be the first to publish a masterpiece\nto the community gallery.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    );
  }

  Widget _buildShimmerGrid(int crossAxisCount) {
    return MasonryGridView.count(
      padding: const EdgeInsets.all(12),
      crossAxisCount: crossAxisCount,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      itemCount: 6,
      itemBuilder: (context, index) {
        final height = (index % 3 + 2) * 100.0;
        return Shimmer.fromColors(
          baseColor: Colors.white.withOpacity(0.05),
          highlightColor: Colors.white.withOpacity(0.15),
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );
      },
    );
  }
}

class GalleryCard extends StatefulWidget {
  final GeneratedImage item;

  const GalleryCard({super.key, required this.item});

  @override
  State<GalleryCard> createState() => _GalleryCardState();
}

class _GalleryCardState extends State<GalleryCard> with SingleTickerProviderStateMixin {
  bool _isLiked = false;
  bool _isSavedToFavorites = false;
  int _localLikesCount = 0;
  bool _isCheckingLike = true;
  bool _isCheckingFavorite = true;
  bool _showHeartOverlay = false;
  final User? currentUser = FirebaseAuth.instance.currentUser;

  late AnimationController _heartAnimationController;
  late Animation<double> _heartScaleAnimation;

  @override
  void initState() {
    super.initState();
    _localLikesCount = widget.item.likesCount;
    _checkLikeStatus();
    _checkFavoriteStatus();

    _heartAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _heartScaleAnimation = Tween<double>(begin: 0.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _heartAnimationController,
        curve: Curves.elasticOut,
      ),
    );
  }

  @override
  void dispose() {
    _heartAnimationController.dispose();
    super.dispose();
  }

  Future<void> _checkLikeStatus() async {
    if (currentUser == null) {
      if (mounted) setState(() => _isCheckingLike = false);
      return;
    }
    final liked = await FirestoreService().checkIfLiked(widget.item.id, currentUser!.uid);
    if (mounted) {
      setState(() {
        _isLiked = liked;
        _isCheckingLike = false;
      });
    }
  }

  Future<void> _checkFavoriteStatus() async {
    if (currentUser == null) {
      if (mounted) setState(() => _isCheckingFavorite = false);
      return;
    }
    final saved = await FirestoreService().checkIfFavorite(widget.item.id, currentUser!.uid);
    if (mounted) {
      setState(() {
        _isSavedToFavorites = saved;
        _isCheckingFavorite = false;
      });
    }
  }

  Future<void> _toggleSaveToFavorites() async {
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to save artworks')),
      );
      return;
    }

    setState(() {
      _isSavedToFavorites = !_isSavedToFavorites;
    });

    try {
      await FirestoreService().toggleGalleryFavorite(currentUser!.uid, widget.item, !_isSavedToFavorites);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSavedToFavorites = !_isSavedToFavorites;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _toggleLike() async {
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to like artworks')),
      );
      return;
    }

    // Optimistic UI update
    setState(() {
      _isLiked = !_isLiked;
      _localLikesCount += _isLiked ? 1 : -1;
    });

    try {
      await FirestoreService().togglePublicGalleryLike(widget.item.id, currentUser!.uid);
    } catch (e) {
      // Revert if failed
      if (mounted) {
        setState(() {
          _isLiked = !_isLiked;
          _localLikesCount += _isLiked ? 1 : -1;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update like: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _handleDoubleTap() {
    if (!_isLiked) {
      _toggleLike();
    }
    
    // Show animated heart overlay
    setState(() {
      _showHeartOverlay = true;
    });
    
    _heartAnimationController.forward().then((_) async {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        _heartAnimationController.reverse().then((_) {
          if (mounted) {
            setState(() {
              _showHeartOverlay = false;
            });
          }
        });
      }
    });
  }

  Future<void> _downloadImage() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Downloading image...')),
    );
    try {
      var response = await http.get(Uri.parse(widget.item.generatedImageUrl));
      final result = await ImageGallerySaverPlus.saveImage(
        response.bodyBytes,
        quality: 100,
        name: "sketch_ai_${widget.item.id}",
      );
      
      if (!mounted) return;
      if (result['isSuccess'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image saved to gallery!'), backgroundColor: Colors.green),
        );
      } else {
        throw Exception('Save failed');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to download: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _shareImage() async {
    try {
      final url = Uri.parse(widget.item.generatedImageUrl);
      final response = await http.get(url);
      final bytes = response.bodyBytes;

      final temp = await getTemporaryDirectory();
      final path = '${temp.path}/share_${widget.item.id}.jpg';
      File(path).writeAsBytesSync(bytes);

      await Share.shareXFiles(
        [XFile(path)],
        text: 'Check out this AI artwork I found!\nPrompt: "${widget.item.prompt}"',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _handleLongPress() async {
    if (currentUser == null || widget.item.userId != currentUser!.uid) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        title: const Text('Delete this public artwork?', style: TextStyle(color: Colors.white)),
        content: const Text('This will permanently remove it from the community gallery. This action cannot be undone.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
      );
      try {
        await FirestoreService().deleteFromPublicGallery(widget.item.id);
        if (mounted) {
          Navigator.pop(context); // Dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Artwork deleted successfully.'), backgroundColor: Colors.green),
          );
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Dismiss loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete: $e'), backgroundColor: Colors.redAccent),
          );
        }
      }
    }
  }

  void _openFullScreen() {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        pageBuilder: (context, animation, secondaryAnimation) {
          return FullscreenViewer(
            item: widget.item,
            heroTag: 'gallery_image_${widget.item.id}',
          );
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _openFullScreen,
      onDoubleTap: _handleDoubleTap,
      onLongPress: _handleLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 15,
              spreadRadius: 2,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // Image Layer
              Hero(
                tag: 'gallery_image_${widget.item.id}',
                child: CachedNetworkImage(
                  imageUrl: widget.item.generatedImageUrl,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: Colors.white.withOpacity(0.05),
                    highlightColor: Colors.white.withOpacity(0.15),
                    child: Container(
                      color: Colors.white,
                      height: 200, // Fallback height
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.white.withOpacity(0.1),
                    height: 200,
                    child: const Icon(Icons.error, color: Colors.redAccent),
                  ),
                ),
              ),

              // Double-Tap Heart Overlay
              if (_showHeartOverlay)
                Positioned.fill(
                  child: Center(
                    child: ScaleTransition(
                      scale: _heartScaleAnimation,
                      child: const Icon(
                        Icons.favorite,
                        color: Colors.white,
                        size: 80,
                      ),
                    ),
                  ),
                ),
              
              // Bottom Gradient Overlay for text readability
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.only(top: 40),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.8),
                      ],
                    ),
                  ),
                  child: ClipRRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.2),
                          border: Border(
                            top: BorderSide(
                              color: Colors.white.withOpacity(0.1),
                              width: 1,
                            ),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // User Info Row
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [Colors.cyanAccent, Colors.purpleAccent],
                                    ),
                                  ),
                                  child: (widget.item.profileImageUrl != null && widget.item.profileImageUrl!.isNotEmpty && widget.item.profileImageUrl != 'https://placehold.co/200x200/1E1E2C/FFFFFF/png?text=User')
                                      ? CircleAvatar(
                                          radius: 10,
                                          backgroundImage: NetworkImage(widget.item.profileImageUrl!),
                                        )
                                      : CircleAvatar(
                                          radius: 10,
                                          backgroundColor: Colors.cyanAccent.withOpacity(0.2),
                                          child: Text(
                                            (widget.item.username != null && widget.item.username!.isNotEmpty)
                                                ? widget.item.username![0].toUpperCase()
                                                : 'A',
                                            style: const TextStyle(
                                              color: Colors.cyanAccent,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 8,
                                            ),
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    widget.item.username ?? 'Anonymous',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Prompt
                            Text(
                              widget.item.prompt,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 12),
                            // Actions Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Likes
                                GestureDetector(
                                  onTap: _toggleLike,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        _isCheckingLike
                                            ? const SizedBox(
                                                width: 14, 
                                                height: 14, 
                                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent)
                                              )
                                            : Icon(
                                                _isLiked ? Icons.favorite : Icons.favorite_border,
                                                color: _isLiked ? Colors.redAccent : Colors.white70,
                                                size: 16,
                                              ),
                                        const SizedBox(width: 6),
                                        Text(
                                          '$_localLikesCount',
                                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                // Download & Share & Save
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: _toggleSaveToFavorites,
                                      child: _isCheckingFavorite
                                          ? const SizedBox(
                                              width: 14, 
                                              height: 14, 
                                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amberAccent)
                                            )
                                          : Icon(
                                              _isSavedToFavorites ? Icons.star_rounded : Icons.star_outline_rounded,
                                              color: _isSavedToFavorites ? Colors.amberAccent : Colors.white70,
                                              size: 22,
                                            ),
                                    ),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: _downloadImage,
                                      child: const Icon(
                                        Icons.file_download_outlined,
                                        color: Colors.white70,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: _shareImage,
                                      child: const Icon(
                                        Icons.share_outlined,
                                        color: Colors.white70,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

  
