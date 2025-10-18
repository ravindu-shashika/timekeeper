import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import '../constants.dart'; // <-- make sure importurl is here

class BusImagesPage extends StatefulWidget {
  final int busId;

  const BusImagesPage({super.key, required this.busId});

  @override
  State<BusImagesPage> createState() => _BusImagesPageState();
}

class _BusImagesPageState extends State<BusImagesPage> {
  final ImagePicker _picker = ImagePicker();
  List<Map<String, dynamic>> _serverImages = []; // from backend
  List<File> _localImages = []; // preview before upload
  bool _isUploading = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBusImages();
  }

  /// Load images from backend
  Future<void> _loadBusImages() async {
    setState(() => _isLoading = true);
    try {
      var uri = Uri.parse('$importurl/load-bus-images/${widget.busId}');
      var response = await http.get(uri);

      Logger().i("Load images response: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _serverImages = List<Map<String, dynamic>>.from(data['images'] ?? []);
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to load images")),
        );
      }
    } catch (e) {
      Logger().e("Error loading images: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// Upload new images
  Future<void> _uploadImages(List<File> imageFiles) async {
    setState(() => _isUploading = true);
    try {
      var uri = Uri.parse('$importurl/add-bus-images/${widget.busId}');
      var request = http.MultipartRequest('POST', uri);

      for (var file in imageFiles) {
        request.files.add(
          await http.MultipartFile.fromPath('images[]', file.path),
        );
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      Logger().i("Upload response: ${response.body}");

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Images uploaded successfully")),
        );
        _loadBusImages(); // refresh images after upload
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Upload failed: ${response.body}")),
        );
      }
    } catch (e) {
      Logger().e("Upload error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  /// Delete an image
  Future<void> _deleteImage(String imageId) async {
    try {
      var uri = Uri.parse(
          '$importurl/delete-bus-image/${widget.busId}/$imageId');
      var response = await http.post(uri);

      Logger().i("Delete response: ${response.body}");

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Image deleted")),
        );
        _loadBusImages();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Delete failed: ${response.body}")),
        );
      }
    } catch (e) {
      Logger().e("Delete error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }

  /// Pick one or more images
  Future<void> _pickImages({bool multiple = false}) async {
    if (multiple) {
      final pickedFiles = await _picker.pickMultiImage();
      if (pickedFiles.isNotEmpty) {
        List<File> files = pickedFiles.map((x) => File(x.path)).toList();
        setState(() => _localImages.addAll(files));
        await _uploadImages(files);
      }
    } else {
      final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        File file = File(pickedFile.path);
        setState(() => _localImages.add(file));
        await _uploadImages([file]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Bus Images (${widget.busId})"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBusImages,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: _serverImages.isEmpty
                ? const Center(child: Text("No images found"))
                : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _serverImages.length,
              itemBuilder: (context, index) {
                final img = _serverImages[index];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        getImageUrlPath(img['image']),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: InkWell(
                        onTap: () => _deleteImage(img['id'].toString()),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.delete,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    )
                  ],
                );
              },
            ),
          ),
          if (_isUploading)
            const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickImages(multiple: false),
                  icon: const Icon(Icons.photo),
                  label: const Text("Gallery"),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImages(multiple: true),
                  icon: const Icon(Icons.collections),
                  label: const Text("Multi"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
String getImageUrlPath(String imagePath) {
  Logger().i(imagePath);
  return 'https://traveller.newgenideas.com/frontend/busimages/medium/$imagePath';
}
