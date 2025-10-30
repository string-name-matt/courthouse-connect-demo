import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../authentication/providers/user_provider.dart';
import '../services/media_library_service.dart';

class MediaLibraryDialog extends ConsumerStatefulWidget {
  const MediaLibraryDialog({super.key});

  @override
  ConsumerState<MediaLibraryDialog> createState() => _MediaLibraryDialogState();
}

class _MediaLibraryDialogState extends ConsumerState<MediaLibraryDialog> {
  final MediaLibraryService _mediaService = MediaLibraryService();
  List<MediaLibraryImage> _mediaLibraryImages = [];
  List<String> _articleImages = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String? _selectedImageUrl;
  MediaLibraryImage? _selectedMediaImage;
  bool _isUploading = false;
  String _currentTab = 'library'; // 'library' or 'articles'

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  Future<void> _loadImages() async {
    try {
      // Load media library images
      final mediaImages = await _mediaService.getMediaLibraryImagesFuture();

      // Load article images
      final allImages = await _mediaService.getAllAvailableImages();
      final mediaUrls = mediaImages.map((img) => img.url).toSet();
      final articleOnlyImages =
          allImages.where((url) => !mediaUrls.contains(url)).toList();

      if (mounted) {
        setState(() {
          _mediaLibraryImages = mediaImages;
          _articleImages = articleOnlyImages;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) print('Error loading images: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<dynamic> get _filteredImages {
    final images = _currentTab == 'library'
        ? _mediaLibraryImages
        : _articleImages.map((url) => url).toList();

    if (_searchQuery.isEmpty) return images;

    if (_currentTab == 'library') {
      return _mediaLibraryImages
          .where((img) =>
              img.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              img.uploadedBy.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    } else {
      return _articleImages
          .where(
              (url) => url.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
  }

  Future<void> _uploadImage() async {
    final user = ref.read(userDataProvider).asData?.value;
    if (user == null) {
      _showError('Please sign in to upload images');
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.single;
      final fileBytes = file.bytes;
      final fileName = file.name;

      if (fileBytes != null) {
        setState(() => _isUploading = true);

        try {
          final mediaImage = await _mediaService.uploadImage(
            imageData: fileBytes,
            fileName: fileName,
            uploadedBy: '${user.firstName} ${user.lastName}'.trim().isNotEmpty
                ? '${user.firstName} ${user.lastName}'
                : user.email,
          );

          if (mounted) {
            setState(() {
              _mediaLibraryImages.insert(0, mediaImage);
              _selectedImageUrl = mediaImage.url;
              _selectedMediaImage = mediaImage;
              _currentTab = 'library'; // Switch to library tab
              _isUploading = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('✅ Image uploaded to media library: $fileName'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            setState(() => _isUploading = false);
            _showError('Failed to upload image: $e');
          }
        }
      }
    }
  }

  Future<void> _renameImage(MediaLibraryImage image) async {
    final controller = TextEditingController(text: image.name);

    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename Image'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Image Name',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter a descriptive name to make this image easier to find.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != image.name) {
      try {
        final updatedImage = await _mediaService.renameImage(image, newName);
        if (mounted) {
          setState(() {
            final index =
                _mediaLibraryImages.indexWhere((img) => img.id == image.id);
            if (index != -1) {
              _mediaLibraryImages[index] = updatedImage;
              if (_selectedMediaImage?.id == image.id) {
                _selectedMediaImage = updatedImage;
              }
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Renamed to "$newName"'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          _showError('Failed to rename image: $e');
        }
      }
    }
  }

  Future<void> _deleteImage(MediaLibraryImage image) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Image'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to delete "${image.name}"?'),
            const SizedBox(height: 8),
            const Text(
              'This action cannot be undone.',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _mediaService.deleteImage(image);
        if (mounted) {
          setState(() {
            _mediaLibraryImages.removeWhere((img) => img.id == image.id);
            if (_selectedImageUrl == image.url) {
              _selectedImageUrl = null;
              _selectedMediaImage = null;
            }
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Deleted ${image.name}'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          _showError('Failed to delete image: $e');
        }
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 1000, // Larger width for management features
        height: 750, // Larger height
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(Icons.photo_library,
                    color: Colors.blueGrey[700], size: 28),
                const SizedBox(width: 12),
                Text(
                  'Media Library',
                  style: GoogleFonts.roboto(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey[800],
                  ),
                ),
                const Spacer(),
                if (_selectedMediaImage != null &&
                    _currentTab == 'library') ...[
                  IconButton(
                    onPressed: () => _renameImage(_selectedMediaImage!),
                    icon: const Icon(Icons.edit),
                    tooltip: 'Rename Image',
                  ),
                ],
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Tabs
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildTabButton(
                        'Library', 'library', _mediaLibraryImages.length),
                  ),
                  Expanded(
                    child: _buildTabButton(
                        'From Articles', 'articles', _articleImages.length),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Search and Upload
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: _currentTab == 'library'
                          ? 'Search by name or uploader...'
                          : 'Search images...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: Theme.of(context).primaryColor),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _isUploading ? null : _uploadImage,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.add_photo_alternate,
                          color: Colors.white),
                  label: Text(
                    _isUploading ? 'Uploading...' : 'Upload to Library',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Images Grid
            Expanded(
              child: _isLoading
                  ? _buildLoadingGrid()
                  : _filteredImages.isEmpty
                      ? _buildEmptyState()
                      : _buildImagesGrid(),
            ),

            // Action Buttons
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
                if (_selectedMediaImage != null &&
                    _currentTab == 'library') ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _deleteImage(_selectedMediaImage!),
                      icon:
                          const Icon(Icons.delete_outline, color: Colors.white),
                      label: const Text('Delete',
                          style: TextStyle(color: Colors.white)),
                      style:
                          ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _selectedImageUrl != null
                        ? () => Navigator.of(context).pop(_selectedImageUrl)
                        : null,
                    icon: const Icon(Icons.check, color: Colors.white),
                    label: const Text('Use Selected Image',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, String tabId, int count) {
    final isActive = _currentTab == tabId;
    return GestureDetector(
      onTap: () => setState(() {
        _currentTab = tabId;
        // Clear selection when switching tabs
        _selectedImageUrl = null;
        _selectedMediaImage = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? Theme.of(context).primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '$label ($count)',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.grey[700],
            fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _currentTab == 'library'
                ? Icons.photo_library_outlined
                : Icons.image_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty
                ? (_currentTab == 'library'
                    ? 'No images in library yet'
                    : 'No article images found')
                : 'No images match your search',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          if (_currentTab == 'library' && _searchQuery.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Upload images to build your reusable media library',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImagesGrid() {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _filteredImages.length,
      itemBuilder: (context, index) {
        final item = _filteredImages[index];
        final isMediaImage = item is MediaLibraryImage;
        final imageUrl = isMediaImage ? item.url : item as String;
        final isSelected = _selectedImageUrl == imageUrl;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedImageUrl = isSelected ? null : imageUrl;
              _selectedMediaImage = isMediaImage ? item : null;
            });
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).primaryColor
                      : Colors.grey[300]!,
                  width: isSelected ? 3 : 1,
                ),
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (context, url) => Shimmer.fromColors(
                        baseColor: Colors.grey[300]!,
                        highlightColor: Colors.grey[100]!,
                        child: Container(color: Colors.white),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey[200],
                        child: const Center(
                          child: Icon(Icons.broken_image,
                              color: Colors.grey, size: 32),
                        ),
                      ),
                    ),
                  ),

                  // Selection indicator
                  if (isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check,
                            color: Colors.white, size: 20),
                      ),
                    ),

                  // Delete button for library images
                  if (isMediaImage && _currentTab == 'library')
                    Positioned(
                      top: 8,
                      left: 8,
                      child: GestureDetector(
                        onTap: () => _deleteImage(item),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.8),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.delete_outline,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ),

                  // Image info overlay
                  if (isMediaImage)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(12)),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.7)
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'By ${item.uploadedBy}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 8,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLoadingGrid() {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 12,
      itemBuilder: (context, index) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
