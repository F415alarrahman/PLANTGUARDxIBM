// ============================
// lib/module/home/home_notifier.dart (mobile + web)
// ============================
import 'dart:typed_data';
import 'dart:io' show File; // only used on mobile

import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:ibm/network/network.dart';
import 'package:ibm/repository/homepage_repository.dart';
import 'package:ibm/utils/constants.dart';
import 'package:image_picker/image_picker.dart';

class HomeNotifier extends ChangeNotifier {
  final BuildContext context;
  HomeNotifier({required this.context});

  // Services
  final gemini = GeminiPlantService();
  final graniteReplicate = GraniteReplicateService(
    apiToken: REPLICATE_API_TOKEN, // dipakai Android/iOS (direct)
    owner: REPLICATE_MODEL_OWNER,
    name: REPLICATE_MODEL_NAME,
    proxyBaseUrl: kIsWeb ? '/api' : null, // web lewat Netlify Functions
  );

  // ===== State (compatible mobile + web) =====
  File? _selectedImageFile; // mobile
  Uint8List? _selectedImageBytes; // web or mobile (also used for preview)
  String _imageMime = 'image/jpeg';

  bool _detecting = false;

  String _diseaseName = '';
  String _diseasePrecautions = '';
  GraniteReplicateAnalysis? _analysis;

  // Species
  final List<String> _species = const [
    'Tomato',
    'Chili',
    'Rice',
    'Maize',
    'Potato',
  ];
  String _selectedSpecies = 'Tomato';

  // Scroll controller
  final ScrollController scroll = ScrollController();

  // ===== Getters for UI =====
  bool get detecting => _detecting;
  List<String> get species => _species;
  String get selected => _selectedSpecies;
  File? get imageFile => _selectedImageFile;
  Uint8List? get imageBytes => _selectedImageBytes;
  String get imageMime => _imageMime;
  bool get hasImage =>
      _selectedImageBytes != null || _selectedImageFile != null;
  String get diseaseName => _diseaseName;
  String get diseasePrecautions => _diseasePrecautions;
  GraniteReplicateAnalysis? get analysis => _analysis;

  // ===== Mutations =====
  void onSpeciesChanged(String v) {
    _selectedSpecies = v;
    notifyListeners();
  }

  Future<void> onPickGallery() => _pickImage(ImageSource.gallery);
  Future<void> onPickCamera() => _pickImage(ImageSource.camera);

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (picked == null) return; // user canceled

      final bytes = await picked.readAsBytes();

      // Try infer mime from extension
      final path = picked.name.toLowerCase();
      _imageMime = path.endsWith('.png')
          ? 'image/png'
          : path.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';

      _selectedImageBytes =
          bytes; // used both on web & mobile for preview/upload
      if (!kIsWeb) {
        _selectedImageFile = File(picked.path);
      } else {
        _selectedImageFile = null; // web doesn't support File in dart:io
      }

      _diseaseName = '';
      _diseasePrecautions = '';
      _analysis = null;
      notifyListeners();
    } catch (e) {
      _showErrorSnackBar(e);
    }
  }

  Future<void> detectAndGuide() async {
    if (!hasImage || _detecting) return;
    _detecting = true;
    notifyListeners();

    try {
      // 1) DETEKSI via Gemini (use bytes, works on web & mobile)
      if (_selectedImageBytes == null) {
        throw Exception('Tidak ada gambar untuk dianalisis');
      }

      final result = await gemini.analyzePlantBytes(
        _selectedImageBytes!,
        mimeType: _imageMime,
        species: _selectedSpecies,
      );

      final disease = (result['disease'] ?? '').toString();
      final List precautions = (result['precautions'] as List?) ?? const [];
      final List alts = (result['alternatives'] as List?) ?? const [];

      _diseaseName = disease.trim();
      _diseasePrecautions = precautions.isEmpty
          ? ''
          : '• ' + precautions.map((e) => e.toString()).join('\n• ');
      notifyListeners();

      if (_diseaseName.isEmpty ||
          _diseaseName.toLowerCase() == 'unknown' ||
          _diseaseName.toLowerCase() == 'not_plant') {
        _showErrorSnackBar(
          'Gambar tidak dikenali / bukan tanaman. Coba foto yang lebih jelas & fokus.',
        );
        return;
      }

      // 2) ANALISIS via Granite (Replicate)
      final altList = alts.map<Map<String, dynamic>>((e) {
        final m = (e as Map);
        return {
          'name': (m['name'] ?? '').toString(),
          'confidence': double.tryParse('${m['confidence']}') ?? 0.0,
        };
      }).toList();

      final ga = await graniteReplicate.analyze(
        species: _selectedSpecies,
        disease: _diseaseName,
        alternatives: altList,
        precautionBullets: _diseasePrecautions,
      );

      _analysis = ga;
      notifyListeners();

      _showSuccessDialog(
        _diseaseName,
        _diseasePrecautions.isEmpty
            ? 'Tidak ada tindakan awal dari deteksi.'
            : _diseasePrecautions,
      );
    } catch (e) {
      _showErrorSnackBar(e);
    } finally {
      _detecting = false;
      notifyListeners();
    }
  }

  void _showErrorSnackBar(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$error'), backgroundColor: Colors.red),
    );
  }

  void _showSuccessDialog(String title, String content) {
    AwesomeDialog(
      context: context,
      dialogType: DialogType.success,
      animType: AnimType.rightSlide,
      title: title,
      desc: content.isEmpty ? 'No precautions provided.' : content,
      btnOkText: 'OK',
      btnOkColor: themeColor,
      btnOkOnPress: () {},
    ).show();
  }
}
