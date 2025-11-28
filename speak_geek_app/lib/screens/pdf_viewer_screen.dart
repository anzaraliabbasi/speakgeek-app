import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfx/pdfx.dart';
import 'package:flutter/services.dart' show rootBundle;

class PdfViewerScreen extends StatefulWidget {
  final String pdfPath;
  final String? audioPath;
  final bool isAsset;

  const PdfViewerScreen({super.key, required this.pdfPath, this.audioPath, this.isAsset = false});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  late final PdfControllerPinch _pdfController;
  AudioPlayer? _audioPlayer;
  bool _isPlaying = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _pdfController = PdfControllerPinch(
      document: widget.isAsset
          ? PdfDocument.openAsset(widget.pdfPath)
          : PdfDocument.openFile(widget.pdfPath),
    );
    if (widget.audioPath != null && widget.audioPath!.isNotEmpty) {
      _initializeAudioPlayer();
    }
  }

  void _initializeAudioPlayer() {
    _audioPlayer = AudioPlayer();
    _audioPlayer!.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
        // No loading state in PlayerState enum, so we handle it manually
        if (state == PlayerState.playing) {
          _isLoading = false;
        }
      });
    });
    _audioPlayer!.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
        _isLoading = false;
      });
    });
  }

  @override
  void dispose() {
    _pdfController.dispose();
    _audioPlayer?.stop();
    _audioPlayer?.dispose();
    super.dispose();
  }

  String _getAssetAudioPath(String path) {
    // Remove "assets/" prefix if present for AssetSource
    if (path.startsWith('assets/')) {
      return path.substring(7); // Remove "assets/" (7 characters)
    }
    return path;
  }

  Future<void> _togglePlay() async {
    if (_audioPlayer == null || widget.audioPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Audio player not initialized')),
        );
      }
      return;
    }

    try {
      if (_isPlaying) {
        await _audioPlayer!.pause();
        setState(() {
          _isPlaying = false;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _isLoading = true;
          _errorMessage = null;
        });

        if (widget.isAsset) {
          final assetPath = _getAssetAudioPath(widget.audioPath!);
          print('DEBUG: Playing audio asset: $assetPath');
          await _audioPlayer!.play(AssetSource(assetPath));
        } else {
          if (!File(widget.audioPath!).existsSync()) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _errorMessage = 'Audio file not found';
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Audio file not found')),
            );
            return;
          }
          print('DEBUG: Playing audio file: ${widget.audioPath}');
          await _audioPlayer!.play(DeviceFileSource(widget.audioPath!));
        }

        setState(() {
          _isPlaying = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error playing audio: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isPlaying = false;
        _errorMessage = 'Failed to play audio: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error playing audio: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasAudio = widget.audioPath != null && widget.audioPath!.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(hasAudio ? 'PDF + Audio' : 'PDF Viewer'),
        actions: [
          if (hasAudio)
            IconButton(
              onPressed: _togglePlay,
              icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill),
            ),
        ],
      ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            if (!widget.isAsset) {
              if (!File(widget.pdfPath).existsSync()) {
                return const Center(child: Text('PDF file not found'));
              }
            }
            return PdfViewPinch(
              controller: _pdfController,
              onDocumentError: (error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to open PDF: $error')),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: hasAudio
          ? FloatingActionButton.extended(
              onPressed: _isLoading ? null : _togglePlay,
              label: _isLoading
                  ? const Text('Loading...')
                  : Text(_isPlaying ? 'Pause Audio' : 'Play Audio'),
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_isPlaying ? Icons.pause : Icons.play_arrow),
            )
          : null,
      bottomNavigationBar: hasAudio && _errorMessage != null
          ? Container(
              padding: const EdgeInsets.all(8),
              color: Colors.red[50],
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            )
          : null,
    );
  }
}

class PdfRouteData {
  final String pdfPath;
  final String? audioPath;
  final bool isAsset;
  const PdfRouteData({required this.pdfPath, this.audioPath, this.isAsset = false});
}


