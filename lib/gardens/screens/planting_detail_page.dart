// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/gardens/models/plant_journal.dart';
import 'package:urfunfarming_mobile/gardens/models/planting.dart';
import 'package:urfunfarming_mobile/gardens/services/gardens_api.dart';
import 'package:urfunfarming_mobile/gardens/widgets/gardens_card_layout.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/app_button.dart';

class PlantingDetailPage extends StatefulWidget {
  const PlantingDetailPage({
    super.key,
    required this.api,
    required this.planting,
    this.onSessionCheck,
    this.onWriteFirstEntry,
  });

  final GardensApi api;
  final Planting planting;
  final VoidCallback? onSessionCheck;
  final VoidCallback? onWriteFirstEntry;

  @override
  State<PlantingDetailPage> createState() => _PlantingDetailPageState();
}

class _PlantingDetailPageState extends State<PlantingDetailPage> {
  late Future<PlantJournal> _journal;

  @override
  void initState() {
    super.initState();
    _journal = _load();
  }

  @override
  void didUpdateWidget(covariant PlantingDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api ||
        oldWidget.planting.id != widget.planting.id) {
      _journal = _load();
    }
  }

  Future<PlantJournal> _load() async {
    try {
      return await widget.api.plantJournal(widget.planting.id);
    } finally {
      if (mounted) widget.onSessionCheck?.call();
    }
  }

  void _reload() {
    final nextJournal = _load();
    setState(() {
      _journal = nextJournal;
    });
  }

  Future<void> _refresh() async {
    _reload();
    await _journal.then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 640;
                final inset = wide ? 40.0 : 20.0;
                return FutureBuilder<PlantJournal>(
                  future: _journal,
                  builder: (context, snapshot) {
                    final journal =
                        snapshot.connectionState == ConnectionState.done
                            ? snapshot.data
                            : null;
                    final gardenName = journal?.gardenName;
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(inset, 12, inset, 24),
                        children: [
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: () => Navigator.of(context).maybePop(),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.forest,
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(0, 44),
                              ),
                              icon: const Icon(Icons.arrow_back, size: 18),
                              label: Text(gardenName == null
                                  ? 'Back to garden'
                                  : 'Back to $gardenName'),
                            ),
                          ),
                          if (journal != null)
                            ..._detail(journal, wide: wide)
                          else if (snapshot.connectionState ==
                              ConnectionState.done)
                            _error(snapshot.error, wide: wide)
                          else
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(
                                  child: CircularProgressIndicator(
                                      semanticsLabel: 'Loading plant journal')),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _detail(PlantJournal journal, {required bool wide}) {
    final planting = widget.planting;
    final visible = journal.isOwner || journal.isPublic;
    return [
      Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Semantics(
            header: true,
            child: Text(journal.displayName,
                style: AppText.h1.copyWith(fontSize: wide ? 44 : 32)),
          ),
          GardensCardBadge(
            label: 'Day ${journal.dayNumber}',
            background: const Color(0xFFC3EFDC),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 14,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (planting.name.isNotEmpty)
            GardensCardMetadata(icon: Icons.eco_outlined, label: planting.crop),
          GardensCardMetadata(
            icon: Icons.calendar_today_outlined,
            label: 'Planted ${gardenDateLabel(journal.plantingDate)}',
          ),
          GardensCardBadge(
              label: planting.method, background: AppColors.navPressed),
          GardensCardMetadata(
              icon: Icons.place_outlined, label: journal.gardenName),
        ],
      ),
      const SizedBox(height: 28),
      if (!visible)
        _JournalNotice(
          wide: wide,
          icon: Icons.lock_outline,
          title: 'This journal is private',
          message: 'Only the grower can see these entries.',
        )
      else if (journal.entries.isEmpty)
        _JournalNotice(
          wide: wide,
          icon: Icons.menu_book_outlined,
          title: 'No journal yet',
          message: 'This plant has no entries yet.',
          action: journal.isOwner
              ? AppButton(
                  label: 'Write the first entry',
                  onPressed: widget.onWriteFirstEntry)
              : null,
        )
      else
        for (final entry in journal.entries)
          Padding(
            key: ValueKey(entry.id),
            padding: const EdgeInsets.only(bottom: 12),
            child: _JournalEntryCard(entry: entry),
          ),
    ];
  }

  Widget _error(Object? error, {required bool wide}) {
    final failure = error is MarketFailure ? error : null;
    if (failure?.status == 403 || failure?.status == 404) {
      return _JournalNotice(
        wide: wide,
        icon: Icons.lock_outline,
        title: 'Planting unavailable',
        message: 'This planting is private or no longer available.',
      );
    }
    return _JournalNotice(
      wide: wide,
      icon: Icons.menu_book_outlined,
      title: 'Could not load plant journal',
      message: failure?.message ?? 'Try again in a moment.',
      action: AppButton(
          label: 'Retry', onPressed: _reload, style: AppButtonStyle.outline),
    );
  }
}

class _JournalNotice extends StatelessWidget {
  const _JournalNotice({
    required this.wide,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final bool wide;
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SizedBox(
        width: wide ? 412 : double.infinity,
        child: _JournalSurface(
          padding:
              EdgeInsets.symmetric(horizontal: 24, vertical: wide ? 40 : 32),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.gardens,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: SizedBox.square(
                  dimension: 56,
                  child: Icon(icon, color: AppColors.forest),
                ),
              ),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: AppText.h3),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: AppText.small.copyWith(color: AppColors.muted)),
              if (action != null) ...[
                const SizedBox(height: 12),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _JournalEntryCard extends StatelessWidget {
  const _JournalEntryCard({required this.entry});

  final PlantJournalEntry entry;

  @override
  Widget build(BuildContext context) {
    final time =
        entry.time.length > 5 ? entry.time.substring(0, 5) : entry.time;
    final height = entry.heightCm == entry.heightCm.round()
        ? entry.heightCm.round()
        : entry.heightCm;
    return _JournalSurface(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${gardenDateLabel(entry.date)} · $time', style: AppText.h3),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GardensCardBadge(
                  label: '$height cm', background: AppColors.navPressed),
              GardensCardBadge(
                  label: entry.stage, background: AppColors.gardens),
              GardensCardBadge(
                  label: entry.health, background: AppColors.navPressed),
            ],
          ),
          if (entry.observation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(entry.observation,
                style: AppText.body.copyWith(color: AppColors.muted)),
          ],
          if (entry.photoUrls.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final photo in entry.photoUrls)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    child: ColoredBox(
                      color: AppColors.gardens,
                      child: Image.network(
                        photo,
                        width: 96,
                        height: 80,
                        fit: BoxFit.cover,
                        semanticLabel: 'Journal photo',
                        errorBuilder: (_, __, ___) =>
                            const SizedBox(width: 96, height: 80),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _JournalSurface extends StatelessWidget {
  const _JournalSurface({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.navbar,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
