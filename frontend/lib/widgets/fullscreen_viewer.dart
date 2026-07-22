import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:photo_view/photo_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';


import '../models/generated_image.dart';
import 'user_avatar.dart';

class FullscreenViewer extends StatefulWidget {
  final GeneratedImage item;
  final String heroTag;
  final bool initialShowSketch;

  const FullscreenViewer({
    super.key,
    required this.item,
    required this.heroTag,
    this.initialShowSketch = false,
  });

  @override
  State<FullscreenViewer> createState() => _FullscreenViewerState();
}

class _FullscreenViewerState extends State<FullscreenViewer> {
  late bool _showSketch;

  @override
  void initState() {
    super.initState();
    _showSketch = widget.initialShowSketch;
  }

  Future<void> _downloadImage(BuildContext context) async {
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

      if (context.mounted) {
        if (result['isSuccess'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image saved to gallery!'), backgroundColor: Colors.green),
          );
        } else {
          throw Exception('Save failed');
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to download: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> _shareImage(BuildContext context) async {
    try {
      final url = Uri.parse(widget.item.generatedImageUrl);
      final response = await http.get(url);
      final bytes = response.bodyBytes;

      final temp = await getTemporaryDirectory();
      final path = '${temp.path}/share_${widget.item.id}.jpg';
      File(path).writeAsBytesSync(bytes);

      if (context.mounted) {
        await Share.shareXFiles(
          [XFile(path)],
          text: 'Check out this AI artwork!\nPrompt: "${widget.item.prompt}"',
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to share: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  void _toggleSketch() {
    if (widget.item.sketchImageUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Original sketch not available'), backgroundColor: Colors.orangeAccent),
      );
      return;
    }
    setState(() {
      _showSketch = !_showSketch;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Pinch to Zoom Image Viewer
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: PhotoView(
                key: ValueKey<bool>(_showSketch),
                imageProvider: CachedNetworkImageProvider(
                  _showSketch ? widget.item.sketchImageUrl : widget.item.generatedImageUrl,
                ),
                heroAttributes: _showSketch ? null : PhotoViewHeroAttributes(tag: widget.heroTag),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
                backgroundDecoration: const BoxDecoration(color: Colors.transparent),
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.error,
                  color: Colors.redAccent,
                  size: 60,
                ),
              ),
            ),
          ),
          
          // Top Bar with Close button
          Positioned(
            top: 40,
            left: 10,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),

          // Bottom Bar with Info and Actions
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 30),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.9),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Prompt & Username
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.item.username != null && widget.item.username!.isNotEmpty) ...[
                              Row(
                                children: [
                                  UserAvatar(
                                    profileImageUrl: widget.item.profileImageUrl,
                                    username: widget.item.username!,
                                    radius: 12,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.item.username!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              widget.item.prompt,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Action Buttons
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          GestureDetector(
                            onTap: _toggleSketch,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: _showSketch ? Colors.purpleAccent.withOpacity(0.2) : Colors.cyanAccent.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _showSketch ? Colors.purpleAccent.withOpacity(0.5) : Colors.cyanAccent.withOpacity(0.5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _showSketch ? Icons.auto_awesome : Icons.draw,
                                    color: _showSketch ? Colors.purpleAccent : Colors.cyanAccent,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _showSketch ? 'View Result' : 'View Sketch',
                                    style: TextStyle(
                                      color: _showSketch ? Colors.purpleAccent : Colors.cyanAccent,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.file_download_outlined, color: Colors.white),
                                onPressed: () => _downloadImage(context),
                                tooltip: 'Download',
                              ),
                              IconButton(
                                icon: const Icon(Icons.share_outlined, color: Colors.white),
                                onPressed: () => _shareImage(context),
                                tooltip: 'Share',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
