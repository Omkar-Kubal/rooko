import 'package:flutter/material.dart';

import '../../core/design_system/app_colors.dart';
import '../../core/design_system/app_icons.dart';
import '../../core/design_system/app_typography.dart';
import '../../core/models/youtube_destination.dart';
import 'focus_tool_accent.dart';
import 'focus_tool_sheet_header.dart';
import 'youtube_destination_repository.dart';

typedef YoutubeDestinationOpener = Future<bool> Function(String url);
typedef YoutubeSearchOpener = Future<bool> Function(String query);
typedef YoutubeAppOpener = Future<bool> Function();
typedef YoutubeBrowserOpener = Future<bool> Function(Uri uri);

class YoutubeDestinationScreen extends StatefulWidget {
  const YoutubeDestinationScreen({
    super.key,
    required this.openYoutubeDestination,
    required this.openYoutubeSearch,
    required this.openYoutubeApp,
    this.repository,
    this.openInBrowser,
    this.onSuccessfulLaunch,
    this.inBottomSheet = false,
  });

  final YoutubeDestinationRepository? repository;
  final YoutubeDestinationOpener openYoutubeDestination;
  final YoutubeSearchOpener openYoutubeSearch;
  final YoutubeAppOpener openYoutubeApp;
  final YoutubeBrowserOpener? openInBrowser;
  final VoidCallback? onSuccessfulLaunch;
  final bool inBottomSheet;

  @override
  State<YoutubeDestinationScreen> createState() =>
      _YoutubeDestinationScreenState();
}

class _YoutubeDestinationScreenState extends State<YoutubeDestinationScreen> {
  late final YoutubeDestinationRepository _repository =
      widget.repository ?? YoutubeDestinationRepository();
  late final TextEditingController _searchController = TextEditingController();
  List<YoutubeDestination> _destinations = const [];
  bool _loading = true;
  bool _loadFailed = false;
  bool _searchFailed = false;
  bool _searching = false;
  bool _browserUnavailable = false;
  String? _failedQuery;

  @override
  void initState() {
    super.initState();
    _loadDestinations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDestinations() async {
    try {
      final destinations = await _repository.load();
      if (!mounted) return;
      setState(() {
        _destinations = destinations;
        _loading = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _openEditor({YoutubeDestination? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _YoutubeDestinationEditorDialog(
        existing: existing,
        onSave: (url, label) async {
          final wasSaved = existing == null
              ? await _repository.add(url, label: label)
              : await _repository.replace(existing.url, url, label: label);
          if (!wasSaved) {
            throw const FormatException(
              'That YouTube destination is already saved.',
            );
          }
        },
      ),
    );
    if (saved == true) await _loadDestinations();
  }

  Future<void> _removeDestination(YoutubeDestination destination) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove destination?'),
        content: Text('${destination.label} will be removed from your list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('youtube-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.remove(destination.url);
      await _loadDestinations();
    } catch (_) {
      _showMessage('Couldn’t remove this destination. Try again.');
    }
  }

  Future<void> _openDestination(YoutubeDestination destination) async {
    var opened = false;
    try {
      opened = await widget.openYoutubeDestination(destination.url);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (opened) {
      _successfulLaunch();
    } else {
      await _showDestinationFallback(destination);
    }
  }

  Future<void> _showDestinationFallback(YoutubeDestination destination) async {
    final uri = Uri.parse(destination.url);
    var browserUnavailable = false;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              AppSpacing.x2,
              AppSpacing.x4,
              AppSpacing.x6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YouTube couldn’t open this destination',
                  style: AppTypography.sectionTitle,
                ),
                const SizedBox(height: AppSpacing.x2),
                SelectableText(
                  uri.toString(),
                  key: const ValueKey('youtube-destination-link'),
                  style: AppTypography.body,
                ),
                if (browserUnavailable) ...[
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'No browser could open this link.',
                    style: AppTypography.supporting,
                  ),
                ],
                const SizedBox(height: AppSpacing.x3),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('youtube-destination-open-browser'),
                    onPressed: () async {
                      final opened = await _openInBrowser(uri);
                      if (!sheetContext.mounted) return;
                      if (opened) {
                        Navigator.pop(sheetContext);
                        _successfulLaunch();
                      } else {
                        setSheetState(() => browserUnavailable = true);
                      }
                    },
                    child: const Text('Open in browser'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _startSearch({String? query}) async {
    final rawQuery = query ?? _searchController.text;
    late final Uri searchUri;
    try {
      searchUri = YoutubeDestination.searchUriFor(rawQuery);
    } on FormatException catch (error) {
      _showMessage(error.message);
      return;
    }
    final normalizedQuery = searchUri.queryParameters['search_query']!;
    setState(() {
      _searching = true;
      _searchFailed = false;
      _browserUnavailable = false;
      _failedQuery = normalizedQuery;
    });
    var opened = false;
    try {
      opened = await widget.openYoutubeSearch(normalizedQuery);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    setState(() {
      _searching = false;
      _searchFailed = !opened;
    });
    if (opened) _successfulLaunch();
  }

  Future<void> _openFailedSearchInBrowser() async {
    final query = _failedQuery;
    if (query == null) return;
    final uri = YoutubeDestination.searchUriFor(query);
    final opened = await _openInBrowser(uri);
    if (!mounted) return;
    if (opened) {
      _successfulLaunch();
    } else {
      setState(() => _browserUnavailable = true);
    }
  }

  Future<void> _openNormally() async {
    var opened = false;
    try {
      opened = await widget.openYoutubeApp();
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (opened) {
      _successfulLaunch();
    } else {
      _showMessage('YouTube couldn’t open. Try again.');
    }
  }

  Future<bool> _openInBrowser(Uri uri) async {
    try {
      return widget.openInBrowser == null
          ? false
          : await widget.openInBrowser!(uri);
    } catch (_) {
      return false;
    }
  }

  void _successfulLaunch() {
    if (mounted) widget.onSuccessfulLaunch?.call();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = _loading
        ? const Center(
            heightFactor: 1,
            child: CircularProgressIndicator(
              semanticsLabel: 'Loading saved YouTube destinations',
            ),
          )
        : _loadFailed
        ? Center(
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.x6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Saved YouTube destinations are unavailable right now.',
                    style: AppTypography.body,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.x3),
                  FilledButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _loadDestinations();
                    },
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          )
        : ListView(
            shrinkWrap: widget.inBottomSheet,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.x4,
              AppSpacing.x3,
              AppSpacing.x4,
              AppSpacing.x8,
            ),
            children: [
              Text(
                'Choose a saved video, playlist, or channel, or search YouTube.',
                style: AppTypography.body.copyWith(
                  color: FocusToolAccentStyle.text(
                    context,
                    FocusToolAccent.youtube,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.x2),
              Text(
                'YouTube controls search results and later browsing. Results may include Shorts.',
                style: AppTypography.supporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.x3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  key: const ValueKey('youtube-add-destination'),
                  style: FocusToolAccentStyle.primaryButton(
                    context,
                    FocusToolAccent.youtube,
                  ),
                  onPressed: () => _openEditor(),
                  icon: const AppIcon(icon: AppIcons.add),
                  label: const Text('Add destination'),
                ),
              ),
              if (_destinations.isEmpty) ...[
                const SizedBox(height: AppSpacing.x3),
                Card(
                  color: colors.surfaceContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.x6),
                    child: Column(
                      children: [
                        const AppIcon(
                          icon: AppIcons.externalLink,
                          size: AppIconSizes.large,
                        ),
                        const SizedBox(height: AppSpacing.x3),
                        Text(
                          'No destinations saved yet.',
                          style: AppTypography.cardTitle,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: AppSpacing.x3),
                Card(
                  color: colors.surfaceContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                  ),
                  child: Column(
                    children: [
                      for (var index = 0; index < _destinations.length; index++)
                        Column(
                          children: [
                            if (index > 0) const Divider(height: 1, indent: 72),
                            _destinationTile(_destinations[index], index),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.x4),
              TextField(
                key: const ValueKey('youtube-search-field'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Search YouTube',
                  hintText: 'Search videos, channels, or playlists',
                  counterText: '',
                ),
                onChanged: (_) {
                  if (_searchFailed || _browserUnavailable) {
                    setState(() {
                      _searchFailed = false;
                      _browserUnavailable = false;
                      _failedQuery = null;
                    });
                  }
                },
                onSubmitted: (_) => _startSearch(),
              ),
              const SizedBox(height: AppSpacing.x2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  key: const ValueKey('youtube-search-button'),
                  style: FocusToolAccentStyle.primaryButton(
                    context,
                    FocusToolAccent.youtube,
                  ),
                  onPressed: _searching ? null : () => _startSearch(),
                  icon: _searching
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const AppIcon(icon: AppIcons.externalLink),
                  label: Text(_searching ? 'Opening…' : 'Search YouTube'),
                ),
              ),
              if (_searchFailed) ...[
                const SizedBox(height: AppSpacing.x3),
                Text(
                  'YouTube couldn’t open this search.',
                  style: AppTypography.body,
                ),
                if (_browserUnavailable) ...[
                  const SizedBox(height: AppSpacing.x2),
                  Text(
                    'No browser could open this search.',
                    style: AppTypography.supporting.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.x2),
                Wrap(
                  spacing: AppSpacing.x2,
                  runSpacing: AppSpacing.x1,
                  children: [
                    OutlinedButton(
                      key: const ValueKey('youtube-search-retry'),
                      onPressed: _searching
                          ? null
                          : () => _startSearch(query: _failedQuery),
                      child: const Text('Retry'),
                    ),
                    OutlinedButton(
                      key: const ValueKey('youtube-search-open-browser'),
                      onPressed: _openFailedSearchInBrowser,
                      child: const Text('Open in browser'),
                    ),
                    TextButton(
                      key: const ValueKey('youtube-search-open-app'),
                      onPressed: _openNormally,
                      child: const Text('Open YouTube normally'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.x3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('youtube-open-app'),
                  onPressed: _openNormally,
                  icon: const AppIcon(icon: AppIcons.externalLink),
                  label: const Text('Open YouTube normally'),
                ),
              ),
            ],
          );

    if (widget.inBottomSheet) {
      return Material(
        color: colors.surface,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FocusToolSheetHeader(
                title: 'YouTube shelf',
                accent: FocusToolAccent.youtube,
              ),
              Flexible(fit: FlexFit.loose, child: content),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.maybePop(context),
          icon: const AppIcon(
            icon: AppIcons.back,
            semanticLabel: 'Back',
            size: AppIconSizes.large,
          ),
        ),
        title: Text(
          'YouTube shelf',
          style: AppTypography.pageTitle.copyWith(
            color: FocusToolAccentStyle.text(context, FocusToolAccent.youtube),
          ),
        ),
      ),
      body: SafeArea(child: content),
    );
  }

  Widget _destinationTile(YoutubeDestination destination, int index) =>
      ListTile(
        key: ValueKey('youtube-destination-open-$index'),
        contentPadding: const EdgeInsetsDirectional.only(
          start: AppSpacing.x4,
          end: AppSpacing.x1,
        ),
        onTap: () => _openDestination(destination),
        leading: const AppIcon(icon: AppIcons.externalLink),
        title: Text(
          destination.label,
          style: AppTypography.cardTitle.copyWith(
            color: FocusToolAccentStyle.text(context, FocusToolAccent.youtube),
          ),
        ),
        subtitle: Text(_kindLabel(destination.kind)),
        trailing: PopupMenuButton<_DestinationAction>(
          key: ValueKey('youtube-destination-options-$index'),
          tooltip: 'Options for ${destination.label}',
          icon: const AppIcon(icon: AppIcons.more),
          onSelected: (action) {
            switch (action) {
              case _DestinationAction.edit:
                _openEditor(existing: destination);
              case _DestinationAction.remove:
                _removeDestination(destination);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              key: ValueKey('youtube-destination-edit'),
              value: _DestinationAction.edit,
              child: Text('Edit'),
            ),
            PopupMenuItem(
              key: ValueKey('youtube-destination-remove'),
              value: _DestinationAction.remove,
              child: Text('Remove'),
            ),
          ],
        ),
      );

  String _kindLabel(YoutubeDestinationKind kind) => switch (kind) {
    YoutubeDestinationKind.video => 'YouTube video',
    YoutubeDestinationKind.playlist => 'YouTube playlist',
    YoutubeDestinationKind.channel => 'YouTube channel',
  };
}

enum _DestinationAction { edit, remove }

class _YoutubeDestinationEditorDialog extends StatefulWidget {
  const _YoutubeDestinationEditorDialog({required this.onSave, this.existing});

  final YoutubeDestination? existing;
  final Future<void> Function(String url, String? label) onSave;

  @override
  State<_YoutubeDestinationEditorDialog> createState() =>
      _YoutubeDestinationEditorDialogState();
}

class _YoutubeDestinationEditorDialogState
    extends State<_YoutubeDestinationEditorDialog> {
  late final TextEditingController _urlController = TextEditingController(
    text: widget.existing?.url ?? '',
  );
  late final TextEditingController _labelController = TextEditingController(
    text: widget.existing?.label ?? '',
  );
  String? _errorMessage;
  bool _saving = false;

  @override
  void dispose() {
    _urlController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      YoutubeDestination.parse(
        _urlController.text,
        label: _labelController.text.isEmpty ? null : _labelController.text,
      );
    } on FormatException catch (error) {
      setState(() => _errorMessage = error.message);
      return;
    }
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      await widget.onSave(
        _urlController.text,
        _labelController.text.isEmpty ? null : _labelController.text,
      );
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _saving = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Couldn’t save this destination. Try again.';
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.existing == null ? 'Add destination' : 'Edit destination',
      style: AppTypography.sectionTitle,
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('youtube-destination-url-field'),
            controller: _urlController,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'YouTube video, playlist, or channel link',
              hintText: 'https://www.youtube.com/watch?v=…',
              errorText: _errorMessage,
            ),
          ),
          const SizedBox(height: AppSpacing.x2),
          TextField(
            key: const ValueKey('youtube-destination-label-field'),
            controller: _labelController,
            maxLength: 60,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Name (optional)',
              counterText: '',
            ),
            onSubmitted: (_) {
              if (!_saving) _save();
            },
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const ValueKey('youtube-destination-save'),
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save'),
      ),
    ],
  );
}
