import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:ibm/module/home/home_notifier.dart';
import 'package:ibm/utils/asset_path.dart';
import 'package:ibm/utils/constants.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HomeNotifier(context: context),
      child: Consumer<HomeNotifier>(
        builder: (context, value, child) => Scaffold(
          floatingActionButton: !value.hasImage
              ? null
              : FloatingActionButton.extended(
                  backgroundColor: themeColor,
                  onPressed: value.detecting ? null : value.detectAndGuide,
                  label: value.detecting
                      ? const SpinKitWave(color: Colors.white, size: 20)
                      : const Text(
                          'DETECT + ANALYZE',
                          style: TextStyle(color: Colors.white),
                        ),
                  icon: value.detecting
                      ? null
                      : const Icon(Icons.analytics, color: Colors.white),
                ),
          body: SafeArea(
            child: ListView(
              controller: value.scroll,
              padding: const EdgeInsets.only(
                bottom: 100,
                left: 16,
                right: 16,
                top: 16,
              ),
              children: [
                // Species selector
                Container(
                  decoration: BoxDecoration(
                    color: themeColor.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: themeColor.withOpacity(0.15)),
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        ImageAssets.logo,
                        fit: BoxFit.cover,
                        height: 64,
                        width: 64,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Pilih Species',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: themeColor, width: 1),
                          color: Colors.white,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: value.selected,
                            items: value.species
                                .map(
                                  (s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                v == null ? null : value.onSpeciesChanged(v),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // PREVIEW / PLACEHOLDER (Image.memory for web, Image.file for mobile when possible)
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFEAEAEA)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: value.hasImage
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                if (value.imageBytes != null)
                                  Image.memory(
                                    value.imageBytes!,
                                    fit: BoxFit.cover,
                                  )
                                else if (!kIsWeb && value.imageFile != null)
                                  Image.file(
                                    value.imageFile!,
                                    fit: BoxFit.cover,
                                  )
                                else
                                  const SizedBox.shrink(),
                                Positioned(
                                  right: 8,
                                  bottom: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.45),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'Preview',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Center(child: Lottie.asset(LottieAssets.scan)),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                if (value.hasImage)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: value.detecting ? null : value.detectAndGuide,
                      child: value.detecting
                          ? const SpinKitWave(color: Colors.white, size: 24)
                          : const Text(
                              'DETECT + ANALYZE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                if (value.diseaseName.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Hasil Deteksi',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DefaultTextStyle(
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                            child: AnimatedTextKit(
                              isRepeatingAnimation: false,
                              displayFullTextOnTap: true,
                              totalRepeatCount: 1,
                              animatedTexts: [
                                TyperAnimatedText(value.diseaseName),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (value.diseasePrecautions.isNotEmpty) ...[
                            const Text(
                              'Tindakan Awal:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            SelectableText(value.diseasePrecautions),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],

                if (value.analysis != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Analisis Lanjutan (Granite via Replicate)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (value.analysis!.summary.isNotEmpty) ...[
                            const Text(
                              'Ringkasan',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            SelectableText(value.analysis!.summary),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            children: [
                              const Text(
                                'Tingkat Keparahan: ',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(value.analysis!.severity.toUpperCase()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (value.analysis!.actions.isNotEmpty) ...[
                            const Text(
                              'Langkah Disarankan',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: value.analysis!.actions
                                  .map((s) => Text('• $s'))
                                  .toList(),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (value.analysis!.cautions.isNotEmpty) ...[
                            const Text(
                              'Hindari',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: value.analysis!.cautions
                                  .map((s) => Text('• $s'))
                                  .toList(),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const Text(
                            'Kapan Perlu Eskalasi',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          SelectableText(value.analysis!.whenToEscalate),
                          if (value.analysis!.note.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Catatan: ${value.analysis!.note}',
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          bottomNavigationBar: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: value.onPickGallery,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('BUKA GALERI', style: TextStyle(color: textColor)),
                        SizedBox(width: 10),
                        Icon(Icons.image, color: textColor),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: value.onPickCamera,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'MULAI KAMERA',
                          style: TextStyle(color: textColor),
                        ),
                        SizedBox(width: 10),
                        Icon(Icons.camera_alt, color: textColor),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
