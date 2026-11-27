import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../models/diary_entry.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _captionController = TextEditingController();

  XFile? _selectedImage;
  Position? _position;
  List<DiaryEntry> _entries = [];

  bool _isLoadingLocation = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadEntries() async {
    try {
      final entries = await StorageService.getEntries();

      if (!mounted) return;

      setState(() {
        _entries = entries;
      });
    } catch (e) {
      _showMessage('Could not load entries.');
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = image;
      });

      _showMessage('Photo selected successfully!');

      await _fetchLocation();
    } catch (e) {
      _showMessage('Photo error: $e');
    }
  }

  Future<void> _fetchLocation() async {
    if (_isLoadingLocation) return;

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      final position = await LocationService.getCurrentLocation();

      if (!mounted) return;

      setState(() {
        _position = position;
      });

      _showMessage('GPS location received!');
    } catch (e) {
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
      }
    }
  }

  Future<void> _saveEntry() async {
    if (_selectedImage == null) {
      _showMessage('Please select a photo first.');
      return;
    }

    if (_position == null) {
      _showMessage('Please fetch GPS location first.');
      return;
    }

    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final permanentPath = await StorageService.savePhoto(
        _selectedImage!.path,
      );

      final entry = DiaryEntry(
        imagePath: permanentPath,
        caption: _captionController.text.trim().isEmpty
            ? 'My Narxoz Moment'
            : _captionController.text.trim(),
        latitude: _position!.latitude,
        longitude: _position!.longitude,
        accuracy: _position!.accuracy,
        timestamp: DateTime.now(),
      );

      await StorageService.saveEntry(entry);
      await _loadEntries();

      if (!mounted) return;

      setState(() {
        _selectedImage = null;
        _position = null;
        _captionController.clear();
      });

      _showMessage('Entry saved successfully!');
    } catch (e) {
      _showMessage('Error saving entry: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');

    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}:${two(date.second)}';
  }

  Widget _locationRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF5267A8)),
          const SizedBox(width: 10),
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F7),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _locationRow(
            Icons.public,
            'Latitude',
            _position?.latitude.toStringAsFixed(6) ?? '--',
          ),
          const Divider(),
          _locationRow(
            Icons.public,
            'Longitude',
            _position?.longitude.toStringAsFixed(6) ?? '--',
          ),
          const Divider(),
          _locationRow(
            Icons.gps_fixed,
            'Accuracy',
            _position == null
                ? '--'
                : '± ${_position!.accuracy.toStringAsFixed(1)} m',
          ),
          const Divider(),
          _locationRow(
            Icons.access_time,
            'Timestamp',
            _position == null ? '--' : _formatDate(_position!.timestamp),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoPreview() {
    return Container(
      height: 220,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F2F7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: _selectedImage == null
          ? const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 55,
                  color: Colors.blueGrey,
                ),
                SizedBox(height: 12),
                Text('Your photo will appear here'),
              ],
            )
          : Image.file(File(_selectedImage!.path), fit: BoxFit.cover),
    );
  }

  Widget _buildDiaryCard(DiaryEntry entry) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(entry.imagePath),
                width: 90,
                height: 95,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const SizedBox(
                    width: 90,
                    height: 95,
                    child: Icon(Icons.broken_image),
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.caption,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${entry.latitude.toStringAsFixed(4)}° N, '
                    '${entry.longitude.toStringAsFixed(4)}° E',
                    style: const TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _formatDate(entry.timestamp),
                    style: const TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Accuracy: ± ${entry.accuracy.toStringAsFixed(1)} m',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF293B70);

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFC),
      appBar: AppBar(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'Narxoz Photo Journal',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildPhotoPreview(),

          const SizedBox(height: 22),

          const Text(
            'LOCATION DETAILS',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),

          const SizedBox(height: 12),

          _buildLocationCard(),

          const SizedBox(height: 14),

          SizedBox(
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _isLoadingLocation ? null : _fetchLocation,
              icon: _isLoadingLocation
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.location_on),
              label: Text(
                _isLoadingLocation
                    ? 'Fetching GPS...'
                    : 'Fetch Current GPS Location',
              ),
            ),
          ),

          const SizedBox(height: 22),

          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take Photo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 25),

          const Text(
            'YOUR CAPTION',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _captionController,
            decoration: InputDecoration(
              hintText: 'Describe your moment...',
              prefixIcon: const Icon(Icons.edit_note),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),

          const SizedBox(height: 16),

          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveEntry,
              icon: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_alt),
              label: Text(_isSaving ? 'Saving...' : 'SAVE ENTRY TO DIARY'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          const SizedBox(height: 30),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Diary Entries',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              Text('${_entries.length} entries'),
            ],
          ),

          const SizedBox(height: 14),

          if (_entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Column(
                children: [
                  Icon(
                    Icons.photo_album_outlined,
                    size: 45,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 10),
                  Text('No diary entries yet.'),
                ],
              ),
            )
          else
            ..._entries.map(_buildDiaryCard),
        ],
      ),
    );
  }
}
