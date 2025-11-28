import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'pdf_viewer_screen.dart';

class IeltsBookScreen extends StatelessWidget {
  const IeltsBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('IELTS Book'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildButton(
                context,
                label: 'IELTS Book 1',
                onPressed: () {
                  context.push('/pdf-viewer', extra: const PdfRouteData(
                    pdfPath: 'assets/ielts/IELTS_1.pdf',
                    isAsset: true,
                  ));
                },
              ),
              const SizedBox(height: 12),
              _buildButton(
                context,
                label: 'Practice Set 1',
                onPressed: () {
                  context.push('/pdf-viewer', extra: const PdfRouteData(
                    pdfPath: 'assets/ielts/Prc_1.pdf',
                    audioPath: 'assets/audio/Prc_1.mp3',
                    isAsset: true,
                  ));
                },
              ),
              const SizedBox(height: 12),
              _buildButton(
                context,
                label: 'Practice Set 2',
                onPressed: () {
                  context.push('/pdf-viewer', extra: const PdfRouteData(
                    pdfPath: 'assets/ielts/Prc_2.pdf',
                    audioPath: 'assets/audio/Prc_2.mp3',
                    isAsset: true,
                  ));
                },
              ),
              const SizedBox(height: 12),
              _buildButton(
                context,
                label: 'Practice Set 3',
                onPressed: () {
                  context.push('/pdf-viewer', extra: const PdfRouteData(
                    pdfPath: 'assets/ielts/Prc_3.pdf',
                    audioPath: 'assets/audio/Prc_3.mp3',
                    isAsset: true,
                  ));
                },
              ),
              const SizedBox(height: 12),
              _buildButton(
                context,
                label: 'Practice Set 4',
                onPressed: () {
                  context.push('/pdf-viewer', extra: const PdfRouteData(
                    pdfPath: 'assets/ielts/Prc_4.pdf',
                    audioPath: 'assets/audio/Prc_4.mp3',
                    isAsset: true,
                  ));
                },
              ),
              const SizedBox(height: 12),
              _buildButton(
                context,
                label: 'Ilets Test Question',
                onPressed: () {
                  context.push('/ielts-test-question');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButton(BuildContext context, {required String label, required VoidCallback onPressed}) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

// route args are provided by PdfRouteData


