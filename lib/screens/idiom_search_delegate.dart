import 'package:material_ui/material_ui.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hive/hive.dart';
import 'package:english_idioms_app/models/global_idiom.dart';
import 'package:english_idioms_app/models/favorite_idiom.dart';
import 'package:english_idioms_app/core/utils/debouncer.dart';
import 'package:english_idioms_app/services/search_service.dart';
import 'package:english_idioms_app/services/ai_idiom_service.dart';
import 'dart:io';

class IdiomSearchDelegate extends SearchDelegate<GlobalIdiom?> {
  final List<GlobalIdiom> allIdioms;

  IdiomSearchDelegate(this.allIdioms)
      : super(
          searchFieldLabel: 'ابحث عن مصطلح إنجليزي أو عربي...',
          keyboardType: TextInputType.text,
        );

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            query = '';
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    if (query.trim().isEmpty) {
      return const Center(
        child: Text('اكتب مصطلحاً للبدء في البحث...', style: TextStyle(fontSize: 16)),
      );
    }

    return _SearchResultsWidget(query: query, allIdioms: allIdioms);
  }
}

class _SearchResultsWidget extends StatefulWidget {
  final String query;
  final List<GlobalIdiom> allIdioms;

  const _SearchResultsWidget({
    required this.query,
    required this.allIdioms,
  });

  @override
  State<_SearchResultsWidget> createState() => _SearchResultsWidgetState();
}

class _SearchResultsWidgetState extends State<_SearchResultsWidget> {
  final Debouncer _debouncer = Debouncer(milliseconds: 250);
  List<GlobalIdiom> _results = [];
  bool _isLoading = false;
  bool _isGeneratingAI = false;

  FlutterTts? _flutterTts;
  bool _isSpeakingSlow = false;
  bool _isSpeakingNormal = false;
  bool _isSpeakingExampleSlow = false;
  bool _isSpeakingExampleNormal = false;

  @override
  void initState() {
    super.initState();
    _triggerSearch();
  }

  Future<void> _askAI() async {
    setState(() {
      _isGeneratingAI = true;
    });
    try {
      final aiIdiom = await AiIdiomService.generateIdiom(widget.query);
      if (mounted) {
        setState(() {
          _isGeneratingAI = false;
          if (aiIdiom != null) {
            _results.add(GlobalIdiom(idiom: aiIdiom, category: 'مصطلحات الـ AI'));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('فشل في جلب المصطلح من الذكاء الاصطناعي')),
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isGeneratingAI = false;
        });
        
        String errorMsg = e.toString();
        if (e is SocketException || errorMsg.contains('SocketException')) {
          errorMsg = 'تأكد من اتصالك بالإنترنت وحاول مرة أخرى';
        } else if (errorMsg.startsWith('Exception: ')) {
          errorMsg = errorMsg.replaceFirst('Exception: ', '');
        }

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('عذراً، حدث خطأ', textAlign: TextAlign.right),
            content: Text(errorMsg, textAlign: TextAlign.right),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant _SearchResultsWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      _triggerSearch();
    }
  }

  void _triggerSearch() {
    setState(() => _isLoading = true);
    _debouncer.run(() async {
      final results = await SearchService.searchIdioms(widget.query, widget.allIdioms);
      if (mounted) {
        setState(() {
          _results = results;
          _isLoading = false;
        });
      }
    });
  }

  Future<FlutterTts> _getTts() async {
    _flutterTts ??= FlutterTts();
    await _flutterTts!.setLanguage("en-US");
    await _flutterTts!.setVolume(1.0);
    await _flutterTts!.setPitch(1.0);
    return _flutterTts!;
  }

  Future<void> _speak(String text, {double rate = 1.0, bool isSlow = false}) async {
    if (isSlow) {
      if (mounted) setState(() => _isSpeakingSlow = true);
    } else {
      if (mounted) setState(() => _isSpeakingNormal = true);
    }

    try {
      final tts = await _getTts();
      await tts.setSpeechRate(rate);
      await tts.speak(text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في تشغيل الصوت: $e')),
        );
      }
    } finally {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        if (isSlow) {
          setState(() => _isSpeakingSlow = false);
        } else {
          setState(() => _isSpeakingNormal = false);
        }
      }
    }
  }

  Future<void> _speakExample(String text, {double rate = 1.0, bool isSlow = false}) async {
    if (isSlow) {
      if (mounted) setState(() => _isSpeakingExampleSlow = true);
    } else {
      if (mounted) setState(() => _isSpeakingExampleNormal = true);
    }

    try {
      final tts = await _getTts();
      await tts.setSpeechRate(rate);
      await tts.speak(text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('فشل في تشغيل الصوت: $e')),
        );
      }
    } finally {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        if (isSlow) {
          setState(() => _isSpeakingExampleSlow = false);
        } else {
          setState(() => _isSpeakingExampleNormal = false);
        }
      }
    }
  }

  void _toggleFavorite(GlobalIdiom globalIdiom) {
    final box = Hive.box<FavoriteIdiom>('favorites');
    final idiom = globalIdiom.idiom;
    final exists = box.values.any((fav) => fav.phrase == idiom.phrase);

    if (exists) {
      final item = box.values.firstWhere((fav) => fav.phrase == idiom.phrase);
      item.delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إزالة العبارة من المفضلة')),
        );
      }
    } else {
      final favorite = FavoriteIdiom(
        phrase: idiom.phrase,
        meaningAr: idiom.meaningAr,
        explanationAr: idiom.explanationAr,
        exampleEn: idiom.exampleEn,
        exampleTranslationAr: idiom.exampleTranslationAr,
        literalMeaningAr: idiom.literalMeaningAr,
      );
      box.add(favorite);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت إضافة العبارة إلى المفضلة')),
        );
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _flutterTts?.stop();
    super.dispose();
  }

  Widget _buildSection(String title, String content, {Color? color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color ?? Colors.grey.shade900,
            fontSize: 16,
          ),
          textAlign: TextAlign.right,
        ),
        const SizedBox(height: 4),
        Text(
          content,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize: 16,
            color: color ?? Colors.grey.shade800,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _isGeneratingAI) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('لم يتم العثور على نتائج.', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _askAI,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('لم تجد مصطلحك؟ اسأل الذكاء الاصطناعي'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final globalIdiom = _results[index];
        final idiom = globalIdiom.idiom;
        
        // Check favorite status
        final box = Hive.box<FavoriteIdiom>('favorites');
        final isFavorite = box.values.any((fav) => fav.phrase == idiom.phrase);
        
        final isAiCategory = globalIdiom.category == 'مصطلحات الـ AI';
        final aiBox = Hive.box<FavoriteIdiom>('ai_idioms');
        final isSavedInAi = aiBox.values.any((fav) => fav.phrase == idiom.phrase);

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 10),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        globalIdiom.category,
                        style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : Colors.grey,
                      ),
                      onPressed: () => _toggleFavorite(globalIdiom),
                    ),
                  ],
                ),
                Text(
                  idiom.phrase,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                  textAlign: TextAlign.right,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Tooltip(
                      message: 'نطق العبارة ببطء (0.2x)',
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: SizedBox(
                          width: 20,
                          height: 20,
                          child: Image.asset(
                            'assets/turtle.png',
                            color: _isSpeakingSlow ? Colors.green.shade700 : Colors.black,
                            fit: BoxFit.contain,
                          ),
                        ),
                        onPressed: () => _speak(idiom.phrase, rate: 0.2, isSlow: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'نطق العبارة طبيعي (0.4x)',
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          Icons.campaign,
                          color: _isSpeakingNormal ? Colors.blue.shade700 : Colors.black,
                          size: 20,
                        ),
                        onPressed: () => _speak(idiom.phrase, rate: 0.4, isSlow: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: Colors.grey, height: 10, thickness: 0.5),
                const SizedBox(height: 12),
                _buildSection("المعنى:", idiom.meaningAr, color: Colors.teal.shade700),
                const SizedBox(height: 10),
                if (idiom.literalMeaningAr != null && idiom.literalMeaningAr!.isNotEmpty)
                  _buildSection("المعنى الحرفي:", idiom.literalMeaningAr!, color: Colors.orange.shade700),
                const SizedBox(height: 10),
                _buildSection("الشرح:", idiom.explanationAr, color: Colors.grey.shade800),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "مثال:",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        idiom.exampleEn,
                        textAlign: TextAlign.left,
                        style: const TextStyle(
                          fontSize: 17,
                          color: Colors.indigo,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Tooltip(
                      message: 'نطق المثال ببطء (0.2x)',
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: SizedBox(
                          width: 20,
                          height: 20,
                          child: Image.asset(
                            'assets/turtle.png',
                            color: _isSpeakingExampleSlow ? Colors.green.shade700 : Colors.black,
                            fit: BoxFit.contain,
                          ),
                        ),
                        onPressed: () => _speakExample(idiom.exampleEn, rate: 0.2, isSlow: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'نطق المثال طبيعي (0.4x)',
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          Icons.campaign,
                          color: _isSpeakingExampleNormal ? Colors.blue.shade700 : Colors.black,
                          size: 20,
                        ),
                        onPressed: () => _speakExample(idiom.exampleEn, rate: 0.4, isSlow: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _buildSection("ترجمة المثال:", idiom.exampleTranslationAr, color: Colors.grey.shade800),
                const SizedBox(height: 16),
                if (isAiCategory && !isSavedInAi)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Center(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.bookmark_add),
                        label: const Text('حفظ المصطلح'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          final favorite = FavoriteIdiom(
                            phrase: idiom.phrase,
                            meaningAr: idiom.meaningAr,
                            explanationAr: idiom.explanationAr,
                            exampleEn: idiom.exampleEn,
                            exampleTranslationAr: idiom.exampleTranslationAr,
                            literalMeaningAr: idiom.literalMeaningAr,
                          );
                          aiBox.add(favorite);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم حفظ المصطلح في قسم الذكاء الاصطناعي')),
                            );
                            setState(() {}); // to rebuild and hide the button
                          }
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
