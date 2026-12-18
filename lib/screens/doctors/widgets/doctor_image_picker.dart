import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../services/api_client.dart';
import '../../../themes/app_theme.dart';

class DoctorImagePicker extends StatelessWidget {
  final Uint8List? selectedImageBytes;
  final String? existingImageUrl;
  final VoidCallback onPickImage;

  const DoctorImagePicker({
    super.key,
    required this.selectedImageBytes,
    required this.existingImageUrl,
    required this.onPickImage,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                width: 2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppTheme.shadowInsetDark,
                  offset: Offset(2, 2),
                  blurRadius: 6,
                ),
              ],
              image: selectedImageBytes != null
                  ? DecorationImage(
                      image: MemoryImage(selectedImageBytes!),
                      fit: BoxFit.cover,
                    )
                  : (existingImageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(
                            '${ApiClient.baseUrl}$existingImageUrl',
                          ),
                          fit: BoxFit.cover,
                        )
                      : null),
            ),
            child: (selectedImageBytes == null && existingImageUrl == null)
                ? Icon(
                    Icons.person,
                    size: 50,
                    color: AppTheme.textSecondary.withValues(alpha: 0.3),
                  )
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: InkWell(
              onTap: onPickImage,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
