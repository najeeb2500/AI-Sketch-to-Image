import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/generated_image.dart';
import '../widgets/fullscreen_viewer.dart';
import '../services/firestore_service.dart';

class HistorySessionScreen extends StatefulWidget {
  final GeneratedImage item;
  final String date;

  const HistorySessionScreen({
    super.key,
    required this.item,
    required this.date,
  });

  @override
  State<HistorySessionScreen> createState() => _HistorySessionScreenState();
}

class _HistorySessionScreenState extends State<HistorySessionScreen> {
  bool _isPublishing = false;
  bool _isPublished = false;

  @override
  void initState() {
    super.initState();
    _checkIfPublished();
  }

  Future<void> _checkIfPublished() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('public_gallery').doc(widget.item.id).get();
      if (doc.exists && mounted) {
        setState(() {
          _isPublished = true;
        });
      }
    } catch (e) {
      // Ignore
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? Colors.redAccent : Colors.greenAccent.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _downloadImage() async {
    _showSnackBar('Downloading image...');
    try {
      var response = await http.get(Uri.parse(widget.item.generatedImageUrl));
      final result = await ImageGallerySaverPlus.saveImage(
        response.bodyBytes,
        quality: 100,
        name: "sketch_ai_${widget.item.id}",
      );

      if (mounted) {
        if (result['isSuccess'] == true) {
          _showSnackBar('Image saved to gallery!');
        } else {
          throw Exception('Save failed');
        }
      }
    } catch (e) {
      _showSnackBar('Failed to download: $e', isError: true);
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

      if (mounted) {
        await Share.shareXFiles(
          [XFile(path)],
          text: 'Check out this AI artwork!\nPrompt: "${widget.item.prompt}"',
        );
      }
    } catch (e) {
      _showSnackBar('Failed to share: $e', isError: true);
    }
  }

  Future<void> _publishToGallery() async {
    if (_isPublished) return;
    setState(() => _isPublishing = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      // Fetch user profile to get username and profileImageUrl
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      String username = 'Anonymous';
      String? profileImageUrl;
      if (userDoc.exists) {
        final data = userDoc.data();
        username = data?['username'] ?? 'Anonymous';
        profileImageUrl = data?['profileImageUrl'];
      }
      if (username.isEmpty) username = 'Anonymous';

      final publicImage = GeneratedImage(
        id: widget.item.id,
        prompt: widget.item.prompt,
        generatedImageUrl: widget.item.generatedImageUrl,
        sketchImageUrl: widget.item.sketchImageUrl,
        createdAt: DateTime.now(),
        isPublic: true,
        userId: user.uid,
        username: username,
        profileImageUrl: profileImageUrl,
        likesCount: 0,
      );

      await FirestoreService().publishToGallery(publicImage);

      setState(() {
        _isPublished = true;
        _isPublishing = false;
      });
      _showSnackBar('Published to Public Gallery!');
    } catch (e) {
      setState(() => _isPublishing = false);
      _showSnackBar('Error: ${e.toString()}', isError: true);
    }
  }

  Widget _buildGlassCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 10,
                spreadRadius: 2,
              )
            ],
          ),
          padding: padding ?? const EdgeInsets.all(20),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final date = widget.date;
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
            'Session Details',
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
            top: 100,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.purpleAccent.withValues(alpha: 0.3),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 50,
            left: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.cyanAccent.withValues(alpha: 0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Main Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Main Result Image
                  _buildGlassCard(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.of(context).push(
                                  PageRouteBuilder(
                                    opaque: false,
                                    pageBuilder: (context, animation, secondaryAnimation) {
                                      return FullscreenViewer(
                                        item: item,
                                        heroTag: 'history_image_${item.id}',
                                      );
                                    },
                                    transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                      return FadeTransition(opacity: animation, child: child);
                                    },
                                  )
                                );
                              },
                              child: Hero(
                                tag: 'history_image_${item.id}',
                                child: Image.network(
                                  item.generatedImageUrl,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Date
                        Text(
                          date,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        // Prompt display
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                          child: Text(
                            '"${item.prompt}"',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Original Sketch section
                  const Text(
                    'Original Sketch',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: 120,
                      height: 120,
                      child: _buildGlassCard(
                        padding: const EdgeInsets.all(4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                PageRouteBuilder(
                                  opaque: false,
                                  pageBuilder: (context, animation, secondaryAnimation) {
                                    return FullscreenViewer(
                                      item: item,
                                      heroTag: 'history_sketch_${item.id}',
                                      initialShowSketch: true,
                                    );
                                  },
                                  transitionsBuilder: (context, animation, secondaryAnimation, child) {
                                    return FadeTransition(opacity: animation, child: child);
                                  },
                                )
                              );
                            },
                            child: Hero(
                              tag: 'history_sketch_${item.id}',
                              child: Image.network(
                                item.sketchImageUrl,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 100), // Space for FABs
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFF161621).withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildActionButton(
                icon: Icons.download_rounded,
                label: 'Save',
                color: Colors.cyanAccent,
                onTap: _downloadImage,
              ),
              Container(width: 1, height: 30, color: Colors.white12, margin: const EdgeInsets.symmetric(horizontal: 10)),
              _buildActionButton(
                icon: Icons.share_rounded,
                label: 'Share',
                color: Colors.purpleAccent,
                onTap: _shareImage,
              ),
              Container(width: 1, height: 30, color: Colors.white12, margin: const EdgeInsets.symmetric(horizontal: 10)),
              _isPublishing
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.greenAccent, strokeWidth: 2),
                      ),
                    )
                  : _buildActionButton(
                      icon: _isPublished ? Icons.check_circle : Icons.public,
                      label: _isPublished ? 'Published' : 'Gallery',
                      color: _isPublished ? Colors.white54 : Colors.greenAccent,
                      onTap: _isPublished ? () {} : _publishToGallery,
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
