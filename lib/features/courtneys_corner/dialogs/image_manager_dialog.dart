import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart'; // ✅ Import Shimmer

import '../../../../utils/utils.dart'; // ✅ Import utility functions for screen size detection

class ImageManagerDialog extends StatefulWidget {
  final Function(String) onImageSelected;

  const ImageManagerDialog({required this.onImageSelected, Key? key})
      : super(key: key);

  @override
  _ImageManagerDialogState createState() => _ImageManagerDialogState();
}

class _ImageManagerDialogState extends State<ImageManagerDialog> {
  List<String> _imageUrls = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchImages();
  }

  Future<void> _fetchImages() async {
    try {
      final ListResult result =
          await FirebaseStorage.instance.ref('quill_images').listAll();
      final urls =
          await Future.wait(result.items.map((ref) => ref.getDownloadURL()));

      setState(() {
        _imageUrls = urls;
        _isLoading = false;
      });
    } catch (e) {
      print("❌ Error fetching images: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteImage(String imageUrl) async {
    try {
      Uri uri = Uri.parse(imageUrl);
      String path = uri.pathSegments.sublist(1).join('/');

      await FirebaseStorage.instance.ref(path).delete();
      setState(() {
        _imageUrls.remove(imageUrl);
      });
    } catch (e) {
      print("❌ Error deleting image: $e");
    }
  }

  Future<void> _uploadNewImage() async {
    FilePickerResult? result =
        await FilePicker.platform.pickFiles(type: FileType.image);

    if (result != null && result.files.single.bytes != null) {
      try {
        String fileName = result.files.single.name;
        Reference ref =
            FirebaseStorage.instance.ref().child('quill_images/$fileName');

        UploadTask uploadTask = ref.putData(result.files.single.bytes!);
        TaskSnapshot snapshot = await uploadTask;
        String downloadUrl = await snapshot.ref.getDownloadURL();

        setState(() {
          _imageUrls.add(downloadUrl);
        });

        print("✅ Image uploaded: $downloadUrl");
      } catch (e) {
        print("❌ Error uploading image: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double dialogWidth = isMobile(context)
        ? MediaQuery.of(context).size.width * 0.9
        : isTablet(context)
            ? MediaQuery.of(context).size.width * 0.6
            : MediaQuery.of(context).size.width * 0.4;

    double dialogHeight = isMobile(context)
        ? MediaQuery.of(context).size.height * 0.7
        : isTablet(context)
            ? MediaQuery.of(context).size.height * 0.6
            : MediaQuery.of(context).size.height * 0.5;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        width: dialogWidth,
        height: dialogHeight,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Manage Images',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _isLoading
                  ? _buildShimmerLoading() // ✅ Use Shimmer instead of CircularProgressIndicator
                  : _imageUrls.isEmpty
                      ? const Center(child: Text("No images found."))
                      : ListView.builder(
                          itemCount: _imageUrls.length,
                          itemBuilder: (context, index) {
                            final imageUrl = _imageUrls[index];
                            final fileName = Uri.parse(imageUrl)
                                .pathSegments
                                .last
                                .split('?')
                                .first;

                            return ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  imageUrl,
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.broken_image, size: 50),
                                ),
                              ),
                              title: Text(
                                fileName.length > 25
                                    ? "${fileName.substring(0, 22)}..." // ✅ Shorten long names
                                    : fileName,
                                style: const TextStyle(fontSize: 14),
                              ),
                              trailing: IconButton(
                                icon:
                                    const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteImage(imageUrl),
                              ),
                              onTap: () {
                                widget.onImageSelected(imageUrl);
                                Navigator.pop(context);
                              },
                            );
                          },
                        ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _uploadNewImage,
                  child: const Text("Upload New Image"),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Close"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// **Shimmer Skeleton Loader**
  Widget _buildShimmerLoading() {
    return ListView.builder(
      itemCount: 5, // ✅ Simulate 5 loading items
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey.shade300,
          highlightColor: Colors.grey.shade100,
          child: ListTile(
            leading: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            title: Container(
              width: double.infinity,
              height: 10,
              color: Colors.white,
            ),
            trailing: Container(
              width: 20,
              height: 20,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}
