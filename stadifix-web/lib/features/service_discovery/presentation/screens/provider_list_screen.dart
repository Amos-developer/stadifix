import 'package:flutter/material.dart';

import '../../../../shared/formatting/money.dart';

import '../../../../shared/localization/app_language.dart';

import '../../data/demo_professionals.dart';
import '../../domain/models/professional.dart';
import '../../domain/models/service_location.dart';
import 'provider_profile_screen.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/app_page_header.dart';

enum _Sort { recommended, price, nearest }

class ProviderListScreen extends StatefulWidget {
  const ProviderListScreen({
    super.key,
    this.category,
    this.city = 'Tanzania',
    this.serviceLocation,
    this.favorites,
    this.pageTitle,
    this.onBack,
  });

  final String? category;
  final String city;
  final ServiceLocation? serviceLocation;
  final Set<String>? favorites;
  final String? pageTitle;
  final VoidCallback? onBack;

  @override
  State<ProviderListScreen> createState() => _ProviderListScreenState();
}

class _ProviderListScreenState extends State<ProviderListScreen> {
  static const _blue = AppColors.primary;
  final _search = TextEditingController();
  late final Set<String> _favorites = widget.favorites ?? <String>{};
  _Sort _sort = _Sort.recommended;
  bool _topRated = false;
  bool _savedOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Professional> get _results {
    final query = _search.text.trim().toLowerCase();
    final results = demoProfessionals
        .where(
          (item) =>
              (widget.category == null || item.service == widget.category) &&
              '${item.name} ${item.service}'.toLowerCase().contains(query) &&
              (!_topRated || item.rating >= 4.8) &&
              (!_savedOnly || _favorites.contains(item.favoriteKey)),
        )
        .toList();
    results.sort(
      (first, second) => switch (_sort) {
        _Sort.recommended => second.rating.compareTo(first.rating),
        _Sort.price => first.hourlyRate.compareTo(second.hourlyRate),
        _Sort.nearest => first.distanceKm.compareTo(second.distanceKm),
      },
    );
    return results;
  }

  void _reset() => setState(() {
    _search.clear();
    _topRated = false;
    _savedOnly = false;
    _sort = _Sort.recommended;
  });

  void _filters() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LocalizedText(
                'Sort professionals',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              for (final option in _Sort.values)
                ListTile(
                  title: LocalizedText(switch (option) {
                    _Sort.recommended => 'Recommended',
                    _Sort.price => 'Price: low to high',
                    _Sort.nearest => 'Nearest first',
                  }),
                  leading: Icon(switch (option) {
                    _Sort.recommended => Icons.star_outline_rounded,
                    _Sort.price => Icons.payments_outlined,
                    _Sort.nearest => Icons.near_me_outlined,
                  }),
                  trailing: _sort == option
                      ? const Icon(Icons.check_circle, color: _blue)
                      : null,
                  onTap: () {
                    setState(() => _sort = option);
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _details(Professional provider) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProviderProfileScreen(
          professional: provider,
          city: widget.city,
          favorites: _favorites,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Widget _card(Professional provider) {
    final saved = _favorites.contains(provider.favoriteKey);
    final role = provider.service == 'Plumbing'
        ? 'Plumber'
        : '${provider.service} specialist';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: const Color(0xFFE8EDF4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060C2850),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.card),
        onTap: () => _details(provider),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    child: SizedBox(
                      width: 76,
                      height: 90,
                      child: provider.name == 'James Mwangi'
                          ? Image.asset(
                              'assets/images/home_professional.png',
                              fit: BoxFit.cover,
                              alignment: const Alignment(0.8, -0.6),
                            )
                          : ColoredBox(
                              color: AppColors.softBlue,
                              child: Center(
                                child: LocalizedText(
                                  provider.name
                                      .split(' ')
                                      .map((part) => part[0])
                                      .join(),
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: _blue,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LocalizedText(
                          provider.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        LocalizedText(
                          role,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: '★ ',
                                style: TextStyle(
                                  color: Color(0xFFFFB514),
                                  fontSize: 17,
                                ),
                              ),
                              TextSpan(
                                text: '${provider.rating}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF24324A),
                                ),
                              ),
                              TextSpan(
                                text: ' (${provider.reviews} reviews)',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ],
                          ),
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 40,
                    height: 48,
                    child: IconButton(
                      tooltip: saved
                          ? 'Unsave ${provider.name}'
                          : 'Save ${provider.name}',
                      onPressed: () => setState(() {
                        if (saved) {
                          _favorites.remove(provider.favoriteKey);
                        } else {
                          _favorites.add(provider.favoriteKey);
                        }
                      }),
                      icon: Icon(
                        saved
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: saved
                            ? const Color(0xFFEF6170)
                            : AppColors.muted,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 13),
                child: Divider(height: 1, color: Color(0xFFF0F3F8)),
              ),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    child: LocalizedText(
                      '${context.tr('Sample distance')}: ${provider.distanceKm.toStringAsFixed(0)} km',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: formatTzs(provider.hourlyRate),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const TextSpan(
                          text: '/hr',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    style: const TextStyle(fontSize: 15),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppPageHeader(
        title: widget.pageTitle ?? widget.category ?? 'Service Professionals',
        onBack: widget.onBack,
        actions: [
          IconButton(
            tooltip: 'Sort and filter',
            onPressed: _filters,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: context.tr('Search by name or service'),
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF8B95A7),
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.muted,
                      ),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close, size: 20),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.control),
                        borderSide: const BorderSide(color: Color(0xFFE5EAF2)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadii.control),
                        borderSide: const BorderSide(color: Color(0xFFE5EAF2)),
                      ),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      FilterChip(
                        label: const LocalizedText('Top rated · 4.8+'),
                        selected: _topRated,
                        onSelected: (value) =>
                            setState(() => _topRated = value),
                      ),
                      const SizedBox(width: 8),
                      FilterChip(
                        label: const LocalizedText('Saved'),
                        selected: _savedOnly,
                        onSelected: (value) =>
                            setState(() => _savedOnly = value),
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        label: LocalizedText(switch (_sort) {
                          _Sort.recommended => 'Recommended',
                          _Sort.price => 'Lowest price',
                          _Sort.nearest => 'Nearest first',
                        }),
                        avatar: const Icon(Icons.swap_vert, size: 18),
                        onPressed: _filters,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: LocalizedText(
                          '${results.length} ${context.tr('Demo professionals')} | ${widget.serviceLocation?.displayName ?? widget.city}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      const LocalizedText(
                        'DEMO',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w700,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: results.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.search_off_rounded,
                                  size: 48,
                                  color: Color(0xFF94A8C5),
                                ),
                                const SizedBox(height: 12),
                                const LocalizedText(
                                  'No professionals found',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const LocalizedText(
                                  'Try another name or clear your filters.',
                                  textAlign: TextAlign.center,
                                ),
                                TextButton(
                                  onPressed: _reset,
                                  child: const LocalizedText('Clear filters'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: results.length + 1,
                          itemBuilder: (context, index) =>
                              index == results.length
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: LocalizedText(
                                    'Sample profiles, prices and distances.\nLive services are not connected yet.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF8B95A7),
                                    ),
                                  ),
                                )
                              : _card(results[index]),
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
