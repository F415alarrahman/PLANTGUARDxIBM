import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'package:ibm/network/network.dart';

class GraniteReplicateAnalysis {
  final String summary;
  final String severity;
  final List<String> actions;
  final List<String> cautions;
  final String whenToEscalate;
  final String note;

  GraniteReplicateAnalysis({
    required this.summary,
    required this.severity,
    required this.actions,
    required this.cautions,
    required this.whenToEscalate,
    required this.note,
  });

  factory GraniteReplicateAnalysis.fromJson(Map<String, dynamic> j) =>
      GraniteReplicateAnalysis(
        summary: (j['summary'] ?? '').toString(),
        severity: (j['severity'] ?? '').toString(),
        actions: ((j['actions'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        cautions: ((j['cautions'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        whenToEscalate: (j['when_to_escalate'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

class GraniteReplicateService {
  final String apiToken;
  final String owner;
  final String name;

  /// Saat web, panggil Netlify Functions lewat base URL ini.
  /// Dengan netlify.toml yang aku beri, cukup '/api'
  final String? proxyBaseUrl;

  GraniteReplicateService({
    required this.apiToken,
    required this.owner,
    required this.name,
    this.proxyBaseUrl,
  });

  Future<GraniteReplicateAnalysis> analyze({
    required String species,
    required String disease,
    List<Map<String, dynamic>> alternatives = const [],
    String? precautionBullets,
  }) async {
    final prompt = _buildPrompt(
      species,
      disease,
      alternatives,
      precautionBullets,
    );

    if (kIsWeb) {
      // ===== WEB: lewat Netlify Functions (CORS aman, token aman) =====
      final base = proxyBaseUrl ?? '/api'; // default ke /api
      // 1) Create prediction (cepat, return id)
      final createResp = await http.post(
        Uri.parse('$base/replicate/create'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'owner': owner,
          'name': name,
          'prompt': prompt,
          'temperature': 0.2,
          'max_new_tokens': 250,
        }),
      );
      if (createResp.statusCode != 200) {
        throw Exception(
          'Proxy create error: ${createResp.statusCode} ${createResp.body}',
        );
      }
      final id = (jsonDecode(createResp.body)['id'] ?? '').toString();
      if (id.isEmpty) throw Exception('Prediction id kosong dari proxy');

      // 2) Poll hingga selesai
      while (true) {
        await Future.delayed(const Duration(seconds: 2));
        final pollResp = await http.get(
          Uri.parse('$base/replicate/get?id=$id'),
        );
        if (pollResp.statusCode != 200) {
          throw Exception(
            'Proxy get error: ${pollResp.statusCode} ${pollResp.body}',
          );
        }
        final detail = jsonDecode(pollResp.body) as Map<String, dynamic>;
        final status = (detail['status'] ?? '').toString();
        if (status == 'succeeded') {
          final output = detail['output'];
          final text = output is List && output.isNotEmpty
              ? output.join(' ')
              : (output?.toString() ?? '');
          final parsed = _parseJsonLoose(text);
          return GraniteReplicateAnalysis.fromJson(parsed);
        }
        if (status == 'failed' || status == 'canceled') {
          throw Exception('Prediction $status: ${detail['error'] ?? ''}');
        }
      }
    } else {
      // ===== MOBILE/DESKTOP: direct ke Replicate (kode kamu) =====
      final createUrl = Uri.parse(
        'https://api.replicate.com/v1/models/$owner/$name/predictions',
      );
      final createBody = {
        "input": {
          "prompt": prompt,
          "temperature": 0.2,
          "max_new_tokens": 250,
          "stop": ["}\n", "}\r\n", "}\r", "} "],
        },
      };

      final createResp = await http.post(
        createUrl,
        headers: {
          'Authorization': 'Bearer $apiToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(createBody),
      );
      if (createResp.statusCode != 201 && createResp.statusCode != 200) {
        throw Exception(
          'Replicate create error: ${createResp.statusCode} ${createResp.body}',
        );
      }

      final created = jsonDecode(createResp.body) as Map<String, dynamic>;
      final predId = (created['id'] ?? '').toString();
      if (predId.isEmpty) throw Exception('Replicate: prediction id kosong');

      final detailUrl = Uri.parse(
        'https://api.replicate.com/v1/predictions/$predId',
      );
      Map<String, dynamic> detail;

      while (true) {
        final r = await http.get(
          detailUrl,
          headers: {'Authorization': 'Bearer $apiToken'},
        );
        if (r.statusCode != 200) {
          throw Exception('Replicate get error: ${r.statusCode} ${r.body}');
        }
        detail = jsonDecode(r.body) as Map<String, dynamic>;
        final status = (detail['status'] ?? '').toString();
        if (status == 'succeeded') break;
        if (status == 'failed' || status == 'canceled') {
          throw Exception(
            'Replicate prediction $status: ${detail['error'] ?? ''}',
          );
        }
        await Future.delayed(const Duration(seconds: 2));
      }

      final output = detail['output'];
      final text = output is List && output.isNotEmpty
          ? output.join(' ')
          : (output?.toString() ?? '');
      final parsed = _parseJsonLoose(text);
      return GraniteReplicateAnalysis.fromJson(parsed);
    }
  }

  String _buildPrompt(
    String species,
    String disease,
    List<Map<String, dynamic>> alternatives,
    String? precautionBullets,
  ) {
    final alts = jsonEncode(
      alternatives
          .map(
            (e) => {
              "name": e['name'] ?? '',
              "confidence": e['confidence'] ?? 0,
            },
          )
          .toList(),
    );
    final basePrec = (precautionBullets ?? '').trim();

    return '''
Anda adalah agronom (ahli perlindungan tanaman). Bahasa: Indonesia.

Konteks:
- Spesies: $species
- Diagnosis paling mungkin: $disease
- Kandidat alternatif (opsional): $alts
- Tindakan awal dari model sebelumnya: ${basePrec.isEmpty ? '-' : basePrec}

KELUARKAN **HANYA** JSON VALID, **SATU BARIS** (tanpa newline, tanpa code block, tanpa teks di luar JSON).
- Gunakan tanda kutip ganda standar untuk kunci & nilai.
- Tidak ada koma menggantung (trailing comma).
- **Akhiri output tepat dengan tanda kurung kurawal penutup `}`.**

Struktur yang WAJIB:
{"summary":"...","severity":"ringan|sedang|berat","actions":["..."],"cautions":["..."],"when_to_escalate":"...","note":"..."}
''';
  }

  Map<String, dynamic> _parseJsonLoose(String raw) {
    final jsonSlice = _extractBalancedJson(raw)
        .replaceAll('\u201c', '"')
        .replaceAll('\u201d', '"')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll(RegExp(r',\s*([}\]])'), r'$1');
    return jsonDecode(jsonSlice) as Map<String, dynamic>;
  }

  String _extractBalancedJson(String raw) {
    final text = raw.trim();
    final start = text.indexOf('{');
    if (start < 0)
      throw FormatException('Tidak ditemukan "{" pada output model');
    int depth = 0;
    bool inString = false;
    bool escaped = false;
    for (int i = start; i < text.length; i++) {
      final c = text[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (c == '\\') {
          escaped = true;
        } else if (c == '"') {
          inString = false;
        }
      } else {
        if (c == '"') {
          inString = true;
        } else if (c == '{') {
          depth++;
        } else if (c == '}') {
          depth--;
          if (depth == 0) return text.substring(start, i + 1);
        }
      }
    }
    // fallback
    return text.substring(start);
  }
}

class GeminiPlantService {
  final GenerativeModel _model = GenerativeModel(
    model: GEMINI_MODEL,
    apiKey: GEMINI_API_KEY,
  );

  Future<Map<String, dynamic>> analyzePlantBytes(
    Uint8List imageBytes, {
    String species = 'Tomato',
    String mimeType = 'image/jpeg',
  }) async {
    final prompt = _prompt(species);
    final input = [
      Content.multi([TextPart(prompt), DataPart(mimeType, imageBytes)]),
    ];

    final response = await _model.generateContent(input);
    final txt = response.text?.trim() ?? '';
    if (txt.isEmpty) {
      throw Exception('Gemini tidak mengembalikan teks');
    }
    return _extractJson(txt);
  }

  String _prompt(String species) =>
      '''
Anda adalah sistem deteksi penyakit tanaman. Bahasa: Indonesia.

Analisis gambar berikut yang diasumsikan adalah tanaman $species.
Tugas:
1. Jika gambar bukan tanaman, jawab "not_plant".
2. Jika tidak bisa mengidentifikasi penyakit, jawab "unknown".
3. Jika ada penyakit: sebutkan nama penyakit & gejala utama.
4. Tambahkan 2-3 tindakan awal sederhana untuk petani.
5. Opsional: daftar penyakit alternatif (dengan confidence 0-1).

Format output HARUS JSON:
{
  "disease": "...",
  "precautions": ["...", "..."],
  "alternatives": [{"name": "...", "confidence": 0.x}]
}
''';

  Map<String, dynamic> _extractJson(String text) {
    String s = text.trim();
    if (s.startsWith('```')) {
      final start = s.indexOf('{');
      final end = s.lastIndexOf('}');
      if (start != -1 && end != -1 && end > start) {
        s = s.substring(start, end + 1);
      }
    }
    return _looseDecode(s);
  }

  Map<String, dynamic> _looseDecode(String s) {
    s = s
        .replaceAll('\u201c', '"')
        .replaceAll('\u201d', '"')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll(RegExp(r',\s*([}\]])'), r'$1');
    return Map<String, dynamic>.from(const JsonDecoder().convert(s));
  }
}
