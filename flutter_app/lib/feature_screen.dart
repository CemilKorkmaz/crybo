/// Tek bir API özelliğinin çalışma ekranı: açıklama + endpoint + canlı çağrı.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'favorites.dart';
import 'models.dart';

class FeatureScreen extends StatefulWidget {
  const FeatureScreen({super.key, required this.feature});

  final ApiFeature feature;

  @override
  State<FeatureScreen> createState() => _FeatureScreenState();
}

class _FeatureScreenState extends State<FeatureScreen> {
  String? _result;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.feature.run();
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final feature = widget.feature;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(feature.name),
        actions: [
          AnimatedBuilder(
            animation: FavoritesStore.instance,
            builder: (context, _) {
              final fav = FavoritesStore.instance.isFav(feature.id);
              return IconButton(
                tooltip: fav ? 'Favorilerden çıkar' : 'Favorilere ekle',
                icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
                onPressed: () => FavoritesStore.instance.toggle(feature.id),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(feature.description, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),

          // Endpoint kartı + kopyala
          Card(
            color: theme.colorScheme.surfaceContainerHighest,
            child: ListTile(
              leading: const Icon(Icons.link),
              title: Text(
                feature.endpoint,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                ),
              ),
              subtitle: Text(feature.category,
                  style: const TextStyle(fontSize: 11)),
              trailing: IconButton(
                tooltip: 'Endpoint’i kopyala',
                icon: const Icon(Icons.copy),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: feature.endpoint));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Endpoint panoya kopyalandı')),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _run,
              icon: const Icon(Icons.bolt),
              label: const Text('Çağrıyı Tekrar Yap'),
            ),
          ),
          const SizedBox(height: 16),

          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            Card(
              color: theme.colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.error_outline),
                        SizedBox(width: 8),
                        Text('Çağrı başarısız'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(_error!,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 12)),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _run,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Tekrar dene'),
                    ),
                  ],
                ),
              ),
            )
          else if (_result != null)
            _ResultView(feature: feature, result: _result!),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.feature, required this.result});

  final ApiFeature feature;
  final String result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (feature.kind == FeatureKind.image) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            SizedBox(
              height: 260,
              width: double.infinity,
              child: Image.network(
                result,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(child: CircularProgressIndicator());
                },
                errorBuilder: (_, __, ___) => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Görsel yüklenemedi (link geçerli olabilir)'),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                result,
                style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 200),
            child: SelectableText(
              result,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
