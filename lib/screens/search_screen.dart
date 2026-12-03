import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/wiki_api.dart';
import 'page_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _starterTopics = <String>[
    'Krishna is God',
    'Bhagavad-gita',
    'Prayers',
    'Meditation',
    'Karma',
    'Soul',
  ];

  final _controller = TextEditingController();
  WikiSite _site = WikiSite.vanipedia;
  SearchScope _scope = SearchScope.text;
  bool _loading = false;
  bool _searched = false;
  String? _error;
  List<SearchHit> _hits = const [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run([String? overrideQuery]) async {
    if (overrideQuery != null) {
      _controller.text = overrideQuery;
    }
    final q = _controller.text.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _searched = true;
    });
    try {
      final hits = await context.read<WikiApi>().search(q, _scope, site: _site);
      if (!mounted) return;
      setState(() => _hits = hits);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _hits = const [];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              decoration: InputDecoration(
                hintText: 'Search ${_site.label}',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _controller.clear();
                    setState(() {
                      _hits = const [];
                      _searched = false;
                      _error = null;
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
            child: Row(
              children: [
                for (final site in WikiSite.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(site.label),
                      selected: _site == site,
                      onSelected: (_) {
                        setState(() => _site = site);
                        if (_controller.text.trim().isNotEmpty) _run();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Wrap(
              spacing: 8,
              children: [
                for (final s in SearchScope.values)
                  ChoiceChip(
                    label: Text(switch (s) {
                      SearchScope.titles => 'Page titles',
                      SearchScope.text => 'Text',
                      SearchScope.categories => 'Categories',
                    }),
                    selected: _scope == s,
                    onSelected: (_) {
                      setState(() => _scope = s);
                      if (_controller.text.trim().isNotEmpty) _run();
                    },
                  ),
              ],
            ),
          ),
          Expanded(child: _results(theme)),
        ],
      ),
    );
  }

  Widget _results(ThemeData theme) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    if (!_searched) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Explore a topic across ${_site.label}',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final topic in _starterTopics)
                ActionChip(
                  avatar: const Icon(Icons.auto_awesome, size: 16),
                  label: Text(topic),
                  onPressed: () => _run(topic),
                ),
            ],
          ),
        ],
      );
    }
    if (_hits.isEmpty) {
      return const Center(child: Text('No results found.'));
    }
    return ListView.separated(
      itemCount: _hits.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final hit = _hits[i];
        return ListTile(
          leading: Icon(
            hit.isCategory ? Icons.folder_outlined : Icons.article_outlined,
          ),
          title: Text(hit.title),
          subtitle: hit.snippet.isEmpty
              ? null
              : Text(hit.snippet, maxLines: 3, overflow: TextOverflow.ellipsis),
          onTap: () => openWikiPage(context, hit.ref),
        );
      },
    );
  }
}
