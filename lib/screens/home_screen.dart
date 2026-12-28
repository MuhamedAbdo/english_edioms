import 'package:material_ui/material_ui.dart';
import 'package:english_idioms_app/screens/category_screen.dart';
import 'package:english_idioms_app/screens/favorites_screen.dart';
import 'package:english_idioms_app/data/categories.dart';
import 'package:english_idioms_app/models/global_idiom.dart';
import 'package:english_idioms_app/screens/idiom_search_delegate.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:english_idioms_app/models/favorite_idiom.dart';
import 'package:english_idioms_app/models/idiom.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _activeTab = 0; // 0: idioms, 1: favorites

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              List<GlobalIdiom> globalList = [];
              idiomsData.forEach((category, idioms) {
                for (var idiom in idioms) {
                  globalList.add(GlobalIdiom(idiom: idiom, category: category));
                }
              });
              showSearch(
                context: context,
                delegate: IdiomSearchDelegate(globalList),
              );
            },
          ),
        ],
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // زر English Idioms
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _activeTab = 0;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'English Idioms',
                        style: TextStyle(
                          color:
                              _activeTab == 0 ? Colors.white : Colors.white70,
                          fontSize: 16,
                          fontWeight: _activeTab == 0
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      if (_activeTab == 0)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          height: 0.5, // سُمك الخط
                          width: double.infinity, // يمتد لأسفل الزر بالكامل
                          color: Colors.white,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            // زر Favorites
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _activeTab = 1;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Favorites',
                        style: TextStyle(
                          color:
                              _activeTab == 1 ? Colors.white : Colors.white70,
                          fontSize: 16,
                          fontWeight: _activeTab == 1
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      if (_activeTab == 1)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          height: 0.5, // سُمك الخط
                          width: double.infinity, // يمتد لأسفل الزر بالكامل
                          color: Colors.white,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: _activeTab == 0
          ? ValueListenableBuilder(
              valueListenable: Hive.box<FavoriteIdiom>('ai_idioms').listenable(),
              builder: (context, Box<FavoriteIdiom> box, _) {
                final aiIdioms = box.values
                    .map((fav) => Idiom(
                          phrase: fav.phrase,
                          meaningAr: fav.meaningAr,
                          literalMeaningAr: fav.literalMeaningAr,
                          explanationAr: fav.explanationAr,
                          exampleEn: fav.exampleEn,
                          exampleTranslationAr: fav.exampleTranslationAr,
                        ))
                    .toList();
                
                final List<String> allCategoryNames = List.from(idiomsData.keys);
                if (aiIdioms.isNotEmpty) {
                  allCategoryNames.insert(0, 'مصطلحات الـ AI'); // Add at the beginning
                }

                return ListView.builder(
                  itemCount: allCategoryNames.length,
                  itemBuilder: (context, index) {
                    final categoryName = allCategoryNames[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: ListTile(
                        title: Text(
                          categoryName,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.right,
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          List<Idiom> idiomsToPass = [];
                          if (categoryName == 'مصطلحات الـ AI') {
                            idiomsToPass = aiIdioms;
                          } else {
                            idiomsToPass = idiomsData[categoryName]!;
                          }
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => CategoryScreen(
                                categoryName: categoryName,
                                idioms: idiomsToPass,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            )
          : const FavoritesScreen(),
    );
  }
}
