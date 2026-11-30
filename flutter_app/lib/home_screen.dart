/// Ana sayfa: Keşfet / Favoriler / Hakkında sekmeleri.
import 'package:flutter/material.dart';

import 'favorites.dart';
import 'feature_screen.dart';
import 'features.dart';
import 'models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _query = '';
  String _category = 'Tümü';

  List<ApiFeature> get _filtered {
    final q = _query.trim().toLowerCase();
    return kAllFeatures.where((f) {
      final matchesCategory = _category == 'Tümü' || f.category == _category;
      final matchesQuery = q.isEmpty ||
          f.name.toLowerCase().contains(q) ||
          f.description.toLowerCase().contains(q) ||
          f.id.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _ExploreTab(
        query: _query,
        category: _category,
        onQueryChanged: (v) => setState(() => _query = v),
        onCategoryChanged: (v) => setState(() => _category = v),
        filtered: _filtered,
      ),
      const _FavoritesTab(),
      const _AboutTab(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore), label: 'Keşfet'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'Favoriler'),
          NavigationDestination(icon: Icon(Icons.info_outline), label: 'Hakkında'),
        ],
      ),
    );
  }
}

class _ExploreTab extends StatelessWidget {
  const _ExploreTab({
    required this.query,
    required this.category,
    required this.onQueryChanged,
    required this.onCategoryChanged,
    required this.filtered,
  });

  final String query;
  final String category;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onCategoryChanged;
  final List<ApiFeature> filtered;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'API ara... (örn. bitcoin, köpek, hava)',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              isDense: true,
            ),
            onChanged: onQueryChanged,
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _CategoryChip(
                label: 'Tümü',
                selected: category == 'Tümü',
                onTap: () => onCategoryChanged('Tümü'),
              ),
              for (final c in kCategories)
                _CategoryChip(
                  label: c,
                  selected: category == c,
                  onTap: () => onCategoryChanged(c),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${filtered.length} API listeleniyor',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Sonuç bulunamadı 🔍'))
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.95,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) => _FeatureTile(feature: filtered[i]),
                ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature});

  final ApiFeature feature;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedBuilder(
      animation: FavoritesStore.instance,
      builder: (context, _) {
        final fav = FavoritesStore.instance.isFav(feature.id);
        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FeatureScreen(feature: feature),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(feature.icon,
                          size: 30, color: theme.colorScheme.primary),
                      InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => FavoritesStore.instance.toggle(feature.id),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            fav ? Icons.favorite : Icons.favorite_border,
                            size: 20,
                            color: fav ? Colors.redAccent : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    feature.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    feature.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: theme.colorScheme.outline),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: FavoritesStore.instance,
      builder: (context, _) {
        final favs = kAllFeatures
            .where((f) => FavoritesStore.instance.isFav(f.id))
            .toList();
        if (favs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.favorite_border, size: 64),
                  SizedBox(height: 12),
                  Text('Henüz favori yok',
                      style: TextStyle(fontSize: 18)),
                  SizedBox(height: 6),
                  Text(
                    'Keşfet sekmesinde kalp simgesine dokunarak favorilerine ekle.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.95,
          ),
          itemCount: favs.length,
          itemBuilder: (context, i) => _FeatureTile(feature: favs[i]),
        );
      },
    );
  }
}

class _AboutTab extends StatelessWidget {
  const _AboutTab();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Icon(Icons.rocket_launch,
                size: 40, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'API Cümbüşü',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text('Sürüm 1.0.0 • ${kAllFeatures.length} ücretsiz API tek uygulamada',
            style: theme.textTheme.labelLarge),
        const SizedBox(height: 20),
        const Text(
          'Bu uygulama, public-apis/public-apis listesindeki ücretsiz ve '
          'API anahtarı gerektirmeyen API’lerin canlı bir vitrinidir. Her karta '
          'dokun ve "Çağrı" düğmesine bas — veri telefonundan doğrudan API’ye '
          'giderek çekilir.',
        ),
        const SizedBox(height: 12),
        const Text(
          'Kaynak liste: https://github.com/public-apis/public-apis\n\n'
          'Notlar:\n'
          '• API’ler üçüncü tarafa aittir; istek limitine takılabilir ya da habersiz kapanabilir.\n'
          '• NASA kartı DEMO_KEY kullanır (sınırlı istek hakkı).\n'
          '• İnternet bağlantısı gerekir; bazı API’ler TR bölgesinden kısıtlı olabilir.\n'
          '• Görüntülenen veriler gerçek zamanlıdır, garanti edilmez.',
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Bu repo aynı zamanda Crybo adlı Binance kripto al-sat botunu içerir '
              '(demo modu ücretsiz deneyilebilir). Mobil uygulama ile bot bağımsız çalışır.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ),
      ],
    );
  }
}
