import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../theme.dart';

class AnimePlayerScreen extends StatefulWidget {
  final String title;
  final bool isLocal;
  final String? localPath;
  final String? streamUrl;

  const AnimePlayerScreen({
    super.key,
    required this.title,
    this.isLocal = false,
    this.localPath,
    this.streamUrl,
  });

  @override
  State<AnimePlayerScreen> createState() => _AnimePlayerScreenState();
}

class _AnimePlayerScreenState extends State<AnimePlayerScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      if (widget.isLocal && widget.localPath != null) {
        _videoController = VideoPlayerController.file(File(widget.localPath!));
      } else if (widget.streamUrl != null &&
          (widget.streamUrl!.endsWith('.mp4') ||
              widget.streamUrl!.endsWith('.m3u8'))) {
        _videoController =
            VideoPlayerController.networkUrl(Uri.parse(widget.streamUrl!));
      } else {
        setState(() {
          _errorMessage =
              'Flux vidéo direct non détecté sur cette source.\nImporte un fichier vidéo (.mp4 / .mkv) dans la Bibliothèque pour le lire en mode hybride.';
        });
        return;
      }

      await _videoController!.initialize();
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        materialProgressColors: ChewieProgressColors(
          playedColor: AppTheme.accent,
          handleColor: AppTheme.accent,
        ),
      );
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Erreur de lecture vidéo : $e');
      }
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontSize: 15)),
      ),
      body: Center(
        child: _errorMessage != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              )
            : _chewieController != null &&
                    _chewieController!
                        .videoPlayerController.value.isInitialized
                ? Chewie(controller: _chewieController!)
                : const CircularProgressIndicator(),
      ),
    );
  }
}