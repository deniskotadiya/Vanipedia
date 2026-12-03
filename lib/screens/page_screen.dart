import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:html/dom.dart' as dom;
import 'package:provider/provider.dart';

import '../core/launch.dart';
import '../core/wiki_links.dart';
import '../models/models.dart';
import '../services/wiki_api.dart';
import '../state/audio_controller.dart';
import '../state/library_controller.dart';
import '../state/settings_controller.dart';
import '../widgets/audio_sheet.dart';
import '../widgets/mini_audio_bar.dart';

/// Opens any Vanipedia or sister-wiki page inside the app.
void openWikiPage(
  BuildContext context,
  WikiPageRef ref, {
  String? fallbackSearch,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PageScreen(ref: ref, fallbackSearch: fallbackSearch),
    ),
  );
}

class PageScreen extends StatefulWidget {
  const PageScreen({
    super.key,
    required this.ref,
    this.fallbackSearch,
  });

  final WikiPageRef ref;
  final String? fallbackSearch;

  @override
  State<PageScreen> createState() => _PageScreenState();
}

class _PageScreenState extends State<PageScreen> {
  final _scrollController = ScrollController();
  late Future<WikiPage> _future;
  late WikiPageRef _resolvedRef;
  List<SearchHit>? _fallbackHits;
  List<String> _extraSubcategories = [];
  List<String> _extraMembers = [];
  String? _nextContinue;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _resolvedRef = widget.ref;
    _future = _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<WikiPage> _load({bool refresh = false}) async {
    final api = context.read<WikiApi>();
    final library = context.read<LibraryController>();
    try {
      final page = await api.fetchPage(widget.ref, forceRefresh: refresh);
      _resolvedRef = page.ref;
      _fallbackHits = null;
      _extraSubcategories = [];
      _extraMembers = [];
      _nextContinue = page.categoryContinue;
      await library.addHistory(page.ref);
      return page;
    } catch (e) {
      if (widget.fallbackSearch != null && widget.fallbackSearch!.isNotEmpty) {
        final hits = await api.search(
          widget.fallbackSearch!,
          SearchScope.text,
          site: widget.ref.site,
        );
        if (hits.isNotEmpty) {
          _fallbackHits = hits;
          return WikiPage(
            ref: widget.ref,
            title: widget.fallbackSearch!,
            html: '',
          );
        }
      }
      rethrow;
    }
  }

  void _reload() => setState(() => _future = _load(refresh: true));

  Future<void> _loadMoreCategory() async {
    final token = _nextContinue;
    if (token == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final more = await context
          .read<WikiApi>()
          .fetchCategoryMore(_resolvedRef, token);
      if (!mounted) return;
      setState(() {
        _extraSubcategories.addAll(more.subcategories);
        _extraMembers.addAll(more.members);
        _nextContinue = more.nextContinue;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load more category pages.')),
      );
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<bool> _onTapUrl(String url) async {
    var uri = Uri.tryParse(url);
    if (uri == null) return false;
    if (!uri.hasScheme) {
      uri = Uri.parse(widget.ref.site.baseUrl).resolveUri(uri);
    }

    if (WikiLinks.isDirectAudio(uri)) {
      final name =
          uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'Audio';
      final track = AudioTrack(
        id: uri.toString(),
        title: Uri.decodeComponent(name),
        url: uri.toString(),
        site: widget.ref.site,
        sourcePage: widget.ref,
      );
      if (mounted) {
        await context.read<AudioController>().playTrack(track);
        if (mounted) await AudioSheet.show(context);
      }
      return true;
    }

    final audioFile = WikiLinks.audioFileTitleFromUri(
      uri,
      defaultSite: widget.ref.site,
    );
    if (audioFile != null) {
      final site = (uri.hasScheme && uri.host.isNotEmpty)
          ? (WikiSite.fromHost(uri.host) ?? widget.ref.site)
          : widget.ref.site;
      final track = AudioTrack(
        id: '${site.id}|$audioFile',
        title: audioFile.replaceFirst('File:', '').replaceAll('_', ' '),
        url: audioFile,
        isWikiFile: true,
        site: site,
        sourcePage: widget.ref,
      );
      if (mounted) {
        await context.read<AudioController>().playTrack(track);
        if (mounted) await AudioSheet.show(context);
      }
      return true;
    }

    final targetRef = WikiLinks.pageRefFromUri(
      uri,
      defaultSite: widget.ref.site,
    );
    if (targetRef != null) {
      if (mounted) openWikiPage(context, targetRef);
      return true;
    }

    await openExternal(uri.toString());
    return true;
  }

  Map<String, String>? _styles(dom.Element e) {
    const hidden = {'mw-editsection', 'printfooter', 'catlinks', 'toc'};
    if (e.classes.any(hidden.contains) || e.id == 'toc') {
      return {'display': 'none'};
    }
    if (e.localName == 'blockquote') {
      return {
        'margin': '12px 0',
        'padding': '10px 14px',
        'border-left': '3px solid #C25922',
        'font-style': 'italic',
      };
    }
    if (e.localName == 'table') {
      return {'margin': '10px 0'};
    }
    if (e.localName == 'h2' || e.localName == 'h3') {
      return {'margin-top': '18px', 'margin-bottom': '6px'};
    }
    return null;
  }

  void _showToc(List<WikiSection> sections) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: sections.length,
          itemBuilder: (_, i) {
            final sec = sections[i];
            final indent = ((sec.level - 1).clamp(0, 3)) * 14.0;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.fromLTRB(16 + indent, 0, 16, 0),
              title: Text(sec.line),
              onTap: () {
                Navigator.of(ctx).pop();
                if (_scrollController.hasClients) {
                  final max = _scrollController.position.maxScrollExtent;
                  final ratio = (i + 1) / (sections.length + 1);
                  _scrollController.animateTo(
                    max * ratio,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOut,
                  );
                }
              },
            );
          },
        ),
      ),
    );
  }

  void _showReadingControls() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Consumer<SettingsController>(
            builder: (_, s, __) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reading appearance', style: Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final c in AppThemeChoice.values)
                        ChoiceChip(
                          label: Text(switch (c) {
                            AppThemeChoice.system => 'System',
                            AppThemeChoice.light => 'Light',
                            AppThemeChoice.dark => 'Dark',
                            AppThemeChoice.sepia => 'Sepia',
                          }),
                          selected: s.choice == c,
                          onSelected: (_) => s.setChoice(c),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Text size (${(s.fontScale * 100).round()}%)'),
                  Slider(
                    value: s.fontScale,
                    min: 0.8,
                    max: 1.8,
                    divisions: 10,
                    onChanged: s.setFontScale,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookmarked =
        context.watch<LibraryController>().isBookmarked(widget.ref);
    final scale = context.watch<SettingsController>().fontScale;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.ref.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (widget.ref.site != WikiSite.vanipedia)
              Text(
                widget.ref.site.label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Text & theme',
            icon: const Icon(Icons.text_fields),
            onPressed: _showReadingControls,
          ),
          IconButton(
            tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
            icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () =>
                context.read<LibraryController>().toggleBookmark(widget.ref),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'refresh') _reload();
              if (v == 'browser') openExternal(widget.ref.webUrl);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'refresh', child: Text('Refresh')),
              PopupMenuItem(value: 'browser', child: Text('Open in browser')),
            ],
          ),
        ],
      ),
      bottomNavigationBar: const MiniAudioBar(safeBottom: true),
      body: FutureBuilder<WikiPage>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _ErrorView(
              message: snap.error.toString(),
              onRetry: _reload,
            );
          }

          if (_fallbackHits != null) {
            return _FallbackSearchView(
              query: widget.fallbackSearch!,
              hits: _fallbackHits!,
            );
          }

          final page = snap.data!;
          final allSubcategories = [
            ...page.subcategories,
            ..._extraSubcategories,
          ];
          final allMembers = [...page.categoryMembers, ..._extraMembers];

          return Column(
            children: [
              if (page.isOfflineCopy)
                Container(
                  width: double.infinity,
                  color: theme.colorScheme.secondaryContainer,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: const Text('Offline copy – could not reach the server'),
                ),
              if (page.audioTracks.isNotEmpty || page.sections.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: Row(
                    children: [
                      if (page.audioTracks.isNotEmpty)
                        ActionChip(
                          avatar: const Icon(Icons.play_arrow, size: 18),
                          label: Text('Listen (${page.audioTracks.length})'),
                          onPressed: () {
                            context.read<AudioController>().playTrack(
                                  page.audioTracks.first,
                                  queue: page.audioTracks,
                                );
                            AudioSheet.show(context);
                          },
                        ),
                      if (page.audioTracks.isNotEmpty &&
                          page.sections.isNotEmpty)
                        const SizedBox(width: 8),
                      if (page.sections.isNotEmpty)
                        ActionChip(
                          avatar: const Icon(Icons.toc, size: 18),
                          label: const Text('Contents'),
                          onPressed: () => _showToc(page.sections),
                        ),
                    ],
                  ),
                ),
              Expanded(
                child: SelectionArea(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (page.html.trim().isNotEmpty)
                          HtmlWidget(
                            page.html,
                            baseUrl: Uri.parse(page.ref.site.baseUrl),
                            renderMode: RenderMode.column,
                            textStyle: TextStyle(
                              fontSize: 16 * scale,
                              height: 1.55,
                            ),
                            customStylesBuilder: _styles,
                            onTapUrl: _onTapUrl,
                          ),
                        if (allSubcategories.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text('Subcategories', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final sub in allSubcategories)
                                ActionChip(
                                  avatar: const Icon(Icons.folder_outlined, size: 18),
                                  label: Text(sub.replaceFirst('Category:', '')),
                                  onPressed: () => openWikiPage(
                                    context,
                                    WikiPageRef(page.ref.site, sub),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (allMembers.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text(
                            'Pages in this category',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Card(
                            child: Column(
                              children: [
                                for (var i = 0; i < allMembers.length; i++) ...[
                                  if (i > 0) const Divider(height: 1),
                                  ListTile(
                                    leading: const Icon(Icons.article_outlined),
                                    title: Text(allMembers[i]),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => openWikiPage(
                                      context,
                                      WikiPageRef(page.ref.site, allMembers[i]),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (_nextContinue != null) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: OutlinedButton(
                                onPressed: _loadingMore ? null : _loadMoreCategory,
                                child: Text(
                                  _loadingMore ? 'Loading...' : 'Load more pages',
                                ),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FallbackSearchView extends StatelessWidget {
  const _FallbackSearchView({required this.query, required this.hits});

  final String query;
  final List<SearchHit> hits;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: hits.length + 1,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Related results for "$query"',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          );
        }
        final hit = hits[i - 1];
        return ListTile(
          leading: Icon(
            hit.isCategory ? Icons.folder_outlined : Icons.article_outlined,
          ),
          title: Text(hit.title),
          subtitle: hit.snippet.isEmpty
              ? null
              : Text(hit.snippet, maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => openWikiPage(context, hit.ref),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
