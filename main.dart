
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Narxoz Photo Journal',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const DiaryPage(),
    );
  }
}

// Diary entry model
class DiaryEntry {
  final String photoPath;
  final String caption;
  final double latitude;
  final double longitude;
  final double altitude;
  final double accuracy;
  final DateTime timestamp;

  DiaryEntry({
    required this.photoPath,
    required this.caption,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.accuracy,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'photoPath': photoPath,
      'caption': caption,
      'latitude': latitude,
      'longitude': longitude,
      'altitude': altitude,
      'accuracy': accuracy,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory DiaryEntry.fromJson(Map<String, dynamic> json) {
    return DiaryEntry(
      photoPath: json['photoPath'],
      caption: json['caption'],
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      altitude: (json['altitude'] as num).toDouble(),
      accuracy: (json['accuracy'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  final ImagePicker picker = ImagePicker();
  final TextEditingController captionController =
      TextEditingController();

  File? selectedImage;
  Position? position;
  DateTime? timestamp;

  bool isLoading = false;
  bool isPicking = false;
  bool isSaving = false;
  bool isRestoring = true;

  List<DiaryEntry> entries = [];

  @override
  void initState() {
    super.initState();
    loadEntries();
  }

  @override
  void dispose() {
    captionController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String formatTime(DateTime time) {
    return time
        .toLocal()
        .toString()
        .split('.')[0];
  }

  // Load saved diary entries
  Future<void> loadEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedData = prefs.getString('diary_entries');

      if (savedData != null) {
        final List decoded = jsonDecode(savedData);

        if (!mounted) return;

        setState(() {
          entries = decoded
              .map((item) => DiaryEntry.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList();
        });
      }
    } catch (e) {
      showMessage('Could not load diary entries.');
    } finally {
      if (mounted) {
        setState(() => isRestoring = false);
      }
    }
  }

  // Permission settings dialog
  Future<void> showPermissionDialog(String message) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Permission required'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }

  // Camera and gallery
  Future<void> pickImage(ImageSource source) async {
    setState(() => isPicking = true);

    try {
      // Request camera permission dynamically.
      // Android's system photo picker does not require
      // broad access to the photo library.
      if (source == ImageSource.camera ||
          Platform.isIOS) {
        final permission = source == ImageSource.camera
            ? Permission.camera
            : Permission.photos;

        final status = await permission.request();

        if (status.isPermanentlyDenied ||
            status.isRestricted) {
          await showPermissionDialog(
            'Enable media access in the app settings.',
          );
          return;
        }

        if (!status.isGranted && !status.isLimited) {
          showMessage('Media permission denied.');
          return;
        }
      }

      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );

      if (image == null || !mounted) return;

      setState(() {
        selectedImage = File(image.path);
        timestamp = DateTime.now();
        position = null;
      });
    } catch (e) {
      showMessage('Could not open camera or gallery.');
    } finally {
      if (mounted) {
        setState(() => isPicking = false);
      }
    }
  }

  // Retrieve current GPS position
  Future<void> fetchLocation() async {
    setState(() => isLoading = true);

    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!mounted) return;

        await showDialog<void>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('GPS is disabled'),
              content: const Text(
                'Please enable location services.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Geolocator.openLocationSettings();
                  },
                  child: const Text('Enable GPS'),
                ),
              ],
            );
          },
        );
        return;
      }

      LocationPermission permission =
          await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission =
            await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        showMessage('Location permission denied.');
        return;
      }

      if (permission ==
          LocationPermission.deniedForever) {
        await showPermissionDialog(
          'Location permission is permanently denied. '
          'Enable it in app settings.',
        );
        return;
      }

      final currentPosition =
          await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );

      if (!mounted) return;

      setState(() {
        position = currentPosition;
        timestamp ??= DateTime.now();
      });
    } catch (e) {
      showMessage(
        'Could not retrieve GPS location. Try again.',
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // Save photo and metadata permanently
  Future<void> saveEntry() async {
    if (selectedImage == null) {
      showMessage('Please select a photo.');
      return;
    }

    if (position == null) {
      showMessage('Please fetch GPS location.');
      return;
    }

    if (captionController.text.trim().isEmpty) {
      showMessage('Please enter a caption.');
      return;
    }

    setState(() => isSaving = true);

    try {
      final directory =
          await getApplicationDocumentsDirectory();

      final extension =
          selectedImage!.path.split('.').last;

      final photoName =
          'photo_${DateTime.now().microsecondsSinceEpoch}'
          '.$extension';

      final savedPhoto = await selectedImage!.copy(
        '${directory.path}/$photoName',
      );

      final entry = DiaryEntry(
        photoPath: savedPhoto.path,
        caption: captionController.text.trim(),
        latitude: position!.latitude,
        longitude: position!.longitude,
        altitude: position!.altitude,
        accuracy: position!.accuracy,
        timestamp: timestamp ?? DateTime.now(),
      );

      final updatedEntries = [entry, ...entries];

      final prefs = await SharedPreferences.getInstance();

      final saved = await prefs.setString(
        'diary_entries',
        jsonEncode(
          updatedEntries
              .map((item) => item.toJson())
              .toList(),
        ),
      );

      if (!saved) {
        throw Exception('Storage failed');
      }

      if (!mounted) return;

      setState(() {
        entries = updatedEntries;
        selectedImage = null;
        position = null;
        timestamp = null;
        captionController.clear();
      });

      showMessage('Entry saved successfully.');
    } catch (e) {
      showMessage('Could not save diary entry.');
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = isLoading || isPicking ||
        isSaving || isRestoring;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Narxoz Photo Journal'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Photo preview
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 220,
                width: double.infinity,
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                child: selectedImage == null
                    ? const Center(
                        child: Icon(
                          Icons.camera_alt_outlined,
                          size: 64,
                        ),
                      )
                    : Image.file(
                        selectedImage!,
                        fit: BoxFit.cover,
                      ),
              ),
            ),

            const SizedBox(height: 16),

            // Location information
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latitude: '
                      '${position?.latitude.toStringAsFixed(6) ?? "Not available"}',
                    ),
                    Text(
                      'Longitude: '
                      '${position?.longitude.toStringAsFixed(6) ?? "Not available"}',
                    ),
                    Text(
                      'Altitude: '
                      '${position?.altitude.toStringAsFixed(1) ?? "--"} m',
                    ),
                    Text(
                      'Accuracy: ± '
                      '${position?.accuracy.toStringAsFixed(1) ?? "--"} m',
                    ),
                    Text(
                      'Timestamp: '
                      '${timestamp == null ? "--" : formatTime(timestamp!)}',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Camera and gallery buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => pickImage(
                              ImageSource.camera,
                            ),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Take Photo'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => pickImage(
                              ImageSource.gallery,
                            ),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Pick Gallery'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            FilledButton.icon(
              onPressed: busy ? null : fetchLocation,
              icon: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.location_on),
              label: Text(
                isLoading
                    ? 'Fetching GPS...'
                    : 'Fetch Current GPS Location',
              ),
            ),

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),

            // Caption
            TextField(
              controller: captionController,
              enabled: !isSaving,
              decoration: const InputDecoration(
                labelText: 'Caption',
                hintText: 'Describe your photo',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit),
              ),
            ),

            const SizedBox(height: 12),

            FilledButton.icon(
              onPressed: busy ? null : saveEntry,
              icon: const Icon(Icons.save),
              label: Text(
                isSaving ? 'Saving...' : 'Save Entry',
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'Diary Entries (${entries.length})',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge,
            ),

            const SizedBox(height: 12),

            if (isRestoring)
              const Center(
                child: CircularProgressIndicator(),
              )
            else if (entries.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text('No diary entries yet.'),
                ),
              ),

            // Scrollable diary feed
            ListView.builder(
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];

                return Card(
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius:
                          BorderRadius.circular(8),
                      child: Image.file(
                        File(entry.photoPath),
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) {
                          return const Icon(
                            Icons.broken_image,
                            size: 50,
                          );
                        },
                      ),
                    ),
                    title: Text(entry.caption),
                    subtitle: Text(
                      '${entry.latitude.toStringAsFixed(4)}°, '
                      '${entry.longitude.toStringAsFixed(4)}°\n'
                      '${formatTime(entry.timestamp)}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
