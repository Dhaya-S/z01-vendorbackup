import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants.dart';

// ─────────────────────────────────────────────────────────────────────────────
// VIEW LISTING SCREEN  –  full product preview
// ─────────────────────────────────────────────────────────────────────────────
class ViewListingScreen extends StatefulWidget {
  final Map<String, dynamic> listing;
  const ViewListingScreen({super.key, required this.listing});

  @override
  State<ViewListingScreen> createState() => _ViewListingScreenState();
}

class _ViewListingScreenState extends State<ViewListingScreen> {
  final PageController _pageCtrl = PageController();
  int _pageIndex = 0;

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  // ─── helpers ───────────────────────────────────────────────────────────────

  List<String> _parseJsonList(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.isNotEmpty) {
      try {
        final d = jsonDecode(raw);
        if (d is List) return d.map((e) => e.toString()).toList();
      } catch (_) {}
    }
    return [];
  }

  Map<String, dynamic> _parseSpecs(dynamic raw) {
    if (raw == null) return {};
    try {
      return jsonDecode(raw.toString()) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  // ─── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;

    final title        = l['listing_title']?.toString() ?? 'Untitled';
    final category     = (l['category'] ?? 'Studio').toString();
    final subCategory  = l['sub_category']?.toString() ?? '';
    final status       = (l['status'] ?? 'draft').toString().toLowerCase();
    final description  = l['description']?.toString() ?? l['short_description']?.toString() ?? '';
    final locationAddr = l['location_address']?.toString() ?? l['street_address']?.toString() ?? '';
    final deposit      = l['deposit_amount']?.toString() ?? '';
    final rating       = l['rating']?.toString() ?? '';
    final totalBk      = l['total_bookings']?.toString() ?? '';

    final isEquip   = category.toLowerCase() == 'equipment';
    final isService = category.toLowerCase() == 'manpower' || category.toLowerCase() == 'service';

    final priceStr = isEquip
        ? (l['price_per_day']?.toString() ?? l['price_per_hour']?.toString() ?? '0')
        : (l['price_per_hour']?.toString() ?? '0');
    final priceSuffix = isEquip ? '/day' : isService ? '/event' : '/hr';

    // Images
    final images = <String>[];
    for (int i = 1; i <= 4; i++) {
      final v = l['image_$i']?.toString() ?? '';
      if (v.isNotEmpty) images.add(v);
    }

    // Status
    final isActive   = status == 'active';
    final statusBg   = isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEF9C3);
    final statusClr  = isActive ? const Color(0xFF16A34A) : const Color(0xFFD97706);

    // Specs JSON
    final specs        = _parseSpecs(l['specifications']);
    final featureTags  = _parseJsonList(l['feature_tags'] ?? specs['featureTags']);
    final amenities    = _parseJsonList(l['amenities']    ?? specs['amenities']);
    final equipments   = _parseJsonList(l['equipments']   ?? specs['equipments']);
    final manpower     = _parseJsonList(l['manpower']     ?? specs['manpower']);
    final workingDays  = _parseJsonList(l['working_days'] ?? specs['workingDays']);
    final accessories  = _parseJsonList(l['included_accessories'] ?? specs['includedAccessories']);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      body: CustomScrollView(
        slivers: [
          // ─── Hero ───────────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: const Color(0xFF1E1B4B),
            leading: _CircleBtn(
              onTap: () => context.pop(),
              child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
            ),
            actions: [
              _CircleBtn(
                onTap: () {},
                child: const Icon(Icons.share_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground],
              background: images.isNotEmpty
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        PageView.builder(
                          controller: _pageCtrl,
                          itemCount: images.length,
                          onPageChanged: (i) => setState(() => _pageIndex = i),
                          itemBuilder: (_, i) => CachedNetworkImage(
                            imageUrl: images[i],
                            fit: BoxFit.cover,
                            placeholder: (_, __) =>
                                Container(color: const Color(0xFF1E1B4B).withOpacity(0.4)),
                            errorWidget: (_, __, ___) => Container(
                              color: const Color(0xFF1E1B4B).withOpacity(0.6),
                              child: const Icon(Icons.broken_image_rounded, color: Colors.white38, size: 48),
                            ),
                          ),
                        ),
                        // dark gradient at bottom
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: Container(
                            height: 80,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Colors.black.withOpacity(0.55), Colors.transparent],
                              ),
                            ),
                          ),
                        ),
                        // Dot indicators
                        if (images.length > 1)
                          Positioned(
                            bottom: 14,
                            left: 0, right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                images.length,
                                (i) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  width: _pageIndex == i ? 20 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _pageIndex == i
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.45),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    )
                  : Container(
                      color: const Color(0xFF1E1B4B).withOpacity(0.85),
                      child: const Center(
                        child: Icon(Icons.image_not_supported_rounded,
                            color: Colors.white38, size: 56),
                      ),
                    ),
            ),
          ),

          // ─── All content ────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([

                // ── Thumbnail strip ──────────────────────────────────────────
                if (images.length > 1) ...[
                  _Card(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      height: 68,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: images.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () {
                            _pageCtrl.animateToPage(i,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 68,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _pageIndex == i
                                    ? kPrimaryColor
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CachedNetworkImage(
                                imageUrl: images[i],
                                fit: BoxFit.cover,
                                placeholder: (_, __) =>
                                    Container(color: Colors.grey.shade200),
                                errorWidget: (_, __, ___) => Container(
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image, size: 20, color: Colors.grey),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // ── Title card ───────────────────────────────────────────────
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Status + category row
                      Row(
                        children: [
                          _StatusPill(label: status.toUpperCase(), bg: statusBg, color: statusClr),
                          const SizedBox(width: 8),
                          _Pill(label: category, color: kPrimaryColor),
                          if (subCategory.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            _Pill(label: subCategory, color: const Color(0xFF6366F1), subtle: true),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Title
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E1B4B),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Price row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹$priceStr',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: kPrimaryColor,
                              height: 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              priceSuffix,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: kTextSecondary),
                            ),
                          ),
                          const Spacer(),
                          if (rating.isNotEmpty)
                            _RatingBadge(rating: rating),
                        ],
                      ),

                      // Deposit
                      if (deposit.isNotEmpty && deposit != '0' && deposit != '0.0') ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFED7AA)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_outline_rounded,
                                  size: 14, color: Color(0xFFEA580C)),
                              const SizedBox(width: 6),
                              Text(
                                '₹$deposit security deposit',
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFEA580C)),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Total bookings
                      if (totalBk.isNotEmpty && totalBk != '0') ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            const Icon(Icons.calendar_month_rounded,
                                size: 14, color: kTextSecondary),
                            const SizedBox(width: 6),
                            Text(
                              '$totalBk booking${totalBk == '1' ? '' : 's'} so far',
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: kTextSecondary),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // ── Location ─────────────────────────────────────────────────
                if (locationAddr.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _Card(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE4E6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.location_on_rounded,
                              size: 18, color: Color(0xFFE11D48)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Location',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: kTextSecondary,
                                      letterSpacing: 0.4)),
                              const SizedBox(height: 3),
                              Text(
                                locationAddr,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E1B4B),
                                    height: 1.45),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── Description ───────────────────────────────────────────────
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Description',
                    icon: Icons.notes_rounded,
                    child: Text(
                      description,
                      style: const TextStyle(
                          fontSize: 14,
                          color: kTextSecondary,
                          height: 1.7),
                    ),
                  ),
                ],

                // ── Feature tags ──────────────────────────────────────────────
                if (featureTags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Feature Tags',
                    icon: Icons.local_offer_rounded,
                    child: _ChipWrap(items: featureTags, color: kPrimaryColor),
                  ),
                ],

                // ── Amenities ─────────────────────────────────────────────────
                if (amenities.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Amenities',
                    icon: Icons.check_circle_outline_rounded,
                    child: _ChipWrap(
                        items: amenities,
                        color: const Color(0xFF10B981),
                        icon: Icons.check_rounded),
                  ),
                ],

                // ── Equipments ─────────────────────────────────────────────────
                if (equipments.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Equipments',
                    icon: Icons.camera_alt_outlined,
                    child: _ChipWrap(
                        items: equipments,
                        color: const Color(0xFF3B82F6),
                        icon: Icons.check_rounded),
                  ),
                ],

                // ── Manpower ─────────────────────────────────────────────────
                if (manpower.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'Manpower',
                    icon: Icons.people_outline_rounded,
                    child: _ChipWrap(
                        items: manpower,
                        color: const Color(0xFFF59E0B),
                        icon: Icons.check_rounded),
                  ),
                ],

                // ── Category-specific sections ────────────────────────────────
                if (!isEquip && !isService)
                  ..._studioSections(l, specs, workingDays),
                if (isEquip)
                  ..._equipmentSections(l, specs, accessories, workingDays),
                if (isService)
                  ..._serviceSections(l, specs, workingDays),

                // ── Policies ──────────────────────────────────────────────────
                ..._policySections(l, specs),

                const SizedBox(height: 8),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Studio sections ──────────────────────────────────────────────────────
  List<Widget> _studioSections(
      Map<String, dynamic> l, Map<String, dynamic> s, List<String> days) {
    final size       = l['studio_size']?.toString()   ?? s['size']?.toString()          ?? '';
    final capacity   = l['capacity']?.toString()       ?? s['capacity']?.toString()       ?? '';
    final lighting   = l['lighting']?.toString()       ?? s['lighting']?.toString()       ?? '';
    final backdrops  = l['backdrops']?.toString()      ?? s['backdrops']?.toString()      ?? '';
    final openTime   = l['opening_time']?.toString()   ?? s['openingTime']?.toString()    ?? '';
    final closeTime  = l['closing_time']?.toString()   ?? s['closingTime']?.toString()    ?? '';
    final slotInt    = l['slot_interval']?.toString()  ?? s['slotInterval']?.toString()   ?? '';
    final minDur     = l['min_duration']?.toString()   ?? s['minDuration']?.toString()    ?? '';
    final maxDur     = l['max_duration']?.toString()   ?? s['maxDuration']?.toString()    ?? '';

    final detailRows = <_RowItem>[];
    if (size.isNotEmpty)     detailRows.add(_RowItem(Icons.straighten_rounded,     const Color(0xFF6366F1), 'Studio Size',  size));
    if (capacity.isNotEmpty) detailRows.add(_RowItem(Icons.people_rounded,          const Color(0xFF10B981), 'Capacity',     capacity));
    if (lighting.isNotEmpty) detailRows.add(_RowItem(Icons.light_mode_rounded,      const Color(0xFFF59E0B), 'Lighting',     lighting));
    if (backdrops.isNotEmpty)detailRows.add(_RowItem(Icons.photo_filter_rounded,    kPrimaryColor,            'Backdrops',    backdrops));

    final availRows = <_RowItem>[];
    if (days.isNotEmpty)              availRows.add(_RowItem(Icons.calendar_today_rounded,  kPrimaryColor,           'Working Days',   days.join(', ')));
    if (openTime.isNotEmpty && closeTime.isNotEmpty)
                                      availRows.add(_RowItem(Icons.schedule_rounded,         const Color(0xFF10B981), 'Hours',          '$openTime – $closeTime'));
    if (slotInt.isNotEmpty)           availRows.add(_RowItem(Icons.timer_outlined,            const Color(0xFF6366F1), 'Slot Interval',  slotInt));
    if (minDur.isNotEmpty)            availRows.add(_RowItem(Icons.hourglass_bottom_rounded,  const Color(0xFFEF4444), 'Min Duration',   minDur));
    if (maxDur.isNotEmpty)            availRows.add(_RowItem(Icons.hourglass_top_rounded,     const Color(0xFF10B981), 'Max Duration',   maxDur));

    return [
      if (detailRows.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Studio Details',
          icon: Icons.dashboard_rounded,
          child: _RowList(rows: detailRows),
        ),
      ],
      if (availRows.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Availability',
          icon: Icons.event_available_rounded,
          child: _RowList(rows: availRows),
        ),
      ],
    ];
  }

  // ─── Equipment sections ────────────────────────────────────────────────────
  List<Widget> _equipmentSections(
      Map<String, dynamic> l, Map<String, dynamic> s,
      List<String> accessories, List<String> days) {
    final brand       = l['brand']?.toString()      ?? s['brand']?.toString()       ?? '';
    final model       = l['model']?.toString()      ?? s['model']?.toString()       ?? '';
    final resolution  = s['resolution']?.toString() ?? '';
    final sensor      = s['sensor']?.toString()     ?? '';
    final battery     = s['battery']?.toString()    ?? '';
    final connectivity= s['connectivity']?.toString()  ?? '';
    final quantity    = l['quantity']?.toString()   ?? s['quantity']?.toString()    ?? '';
    final pickupStart = s['pickupStart']?.toString()   ?? '';
    final pickupEnd   = s['pickupEnd']?.toString()     ?? '';
    final minRental   = s['minRental']?.toString()     ?? '';
    final maxRental   = s['maxRental']?.toString()     ?? '';
    final prepBuffer  = s['prepBuffer']?.toString()    ?? '';

    final detailRows = <_RowItem>[];
    if (brand.isNotEmpty)       detailRows.add(_RowItem(Icons.business_rounded,           kPrimaryColor,            'Brand',        brand));
    if (model.isNotEmpty)       detailRows.add(_RowItem(Icons.memory_rounded,              const Color(0xFF6366F1), 'Model',        model));
    if (resolution.isNotEmpty)  detailRows.add(_RowItem(Icons.hd_rounded,                 const Color(0xFF10B981), 'Resolution',   resolution));
    if (sensor.isNotEmpty)      detailRows.add(_RowItem(Icons.camera_rounded,              const Color(0xFFF59E0B), 'Sensor',       sensor));
    if (battery.isNotEmpty)     detailRows.add(_RowItem(Icons.battery_charging_full_rounded, const Color(0xFF10B981), 'Battery',   battery));
    if (connectivity.isNotEmpty)detailRows.add(_RowItem(Icons.wifi_rounded,                const Color(0xFF6366F1), 'Connectivity', connectivity));
    if (quantity.isNotEmpty)    detailRows.add(_RowItem(Icons.inventory_2_rounded,         kPrimaryColor,            'Qty Available',quantity));

    final availRows = <_RowItem>[];
    if (days.isNotEmpty)                        availRows.add(_RowItem(Icons.calendar_today_rounded,   kPrimaryColor,            'Working Days',   days.join(', ')));
    if (pickupStart.isNotEmpty && pickupEnd.isNotEmpty)
                                                availRows.add(_RowItem(Icons.schedule_rounded,          const Color(0xFF10B981), 'Pickup Window',  '$pickupStart – $pickupEnd'));
    if (minRental.isNotEmpty)                   availRows.add(_RowItem(Icons.hourglass_bottom_rounded,  const Color(0xFFEF4444), 'Min Rental',     minRental));
    if (maxRental.isNotEmpty)                   availRows.add(_RowItem(Icons.hourglass_top_rounded,     const Color(0xFF10B981), 'Max Rental',     maxRental));
    if (prepBuffer.isNotEmpty)                  availRows.add(_RowItem(Icons.timer_outlined,            const Color(0xFF6366F1), 'Prep Buffer',    prepBuffer));

    return [
      if (detailRows.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Equipment Details',
          icon: Icons.camera_alt_rounded,
          child: _RowList(rows: detailRows),
        ),
      ],
      if (accessories.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Included Accessories',
          icon: Icons.add_shopping_cart_rounded,
          child: _ChipWrap(
              items: accessories,
              color: const Color(0xFF10B981),
              icon: Icons.check_rounded),
        ),
      ],
      if (availRows.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Availability & Rental Rules',
          icon: Icons.event_available_rounded,
          child: _RowList(rows: availRows),
        ),
      ],
    ];
  }

  // ─── Service sections ──────────────────────────────────────────────────────
  List<Widget> _serviceSections(
      Map<String, dynamic> l, Map<String, dynamic> s, List<String> days) {
    final experience = l['experience_years']?.toString() ?? s['experienceYears']?.toString() ?? '';
    final teamSize   = l['team_size']?.toString()        ?? s['teamSize']?.toString()        ?? '';
    final travel     = l['travel_range']?.toString()     ?? s['travelRange']?.toString()     ?? '';
    final openTime   = l['opening_time']?.toString()     ?? s['openingTime']?.toString()     ?? '';
    final closeTime  = l['closing_time']?.toString()     ?? s['closingTime']?.toString()     ?? '';

    final rows = <_RowItem>[];
    if (experience.isNotEmpty) rows.add(_RowItem(Icons.workspace_premium_rounded, const Color(0xFFF59E0B), 'Experience', '$experience yrs'));
    if (teamSize.isNotEmpty)   rows.add(_RowItem(Icons.people_rounded,             const Color(0xFF10B981), 'Team Size',  teamSize));
    if (travel.isNotEmpty)     rows.add(_RowItem(Icons.explore_rounded,             const Color(0xFF6366F1), 'Travel Range',travel));

    final availRows = <_RowItem>[];
    if (days.isNotEmpty)                      availRows.add(_RowItem(Icons.calendar_today_rounded, kPrimaryColor,            'Working Days', days.join(', ')));
    if (openTime.isNotEmpty && closeTime.isNotEmpty)
                                              availRows.add(_RowItem(Icons.schedule_rounded,        const Color(0xFF10B981), 'Hours',        '$openTime – $closeTime'));

    return [
      if (rows.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Service Details',
          icon: Icons.people_outline_rounded,
          child: _RowList(rows: rows),
        ),
      ],
      if (availRows.isNotEmpty) ...[
        const SizedBox(height: 12),
        _SectionCard(
          title: 'Availability',
          icon: Icons.event_available_rounded,
          child: _RowList(rows: availRows),
        ),
      ],
    ];
  }

  // ─── Policy sections ───────────────────────────────────────────────────────
  List<Widget> _policySections(
      Map<String, dynamic> l, Map<String, dynamic> s) {
    final cancellation = l['cancellation_policy']?.toString() ?? s['cancellationPolicy']?.toString() ?? '';
    final usageRules   = l['usage_rules']?.toString()         ?? s['usageRules']?.toString()         ?? '';
    final bookingInst  = l['booking_instructions']?.toString()  ?? s['bookingInstructions']?.toString() ?? '';
    final instantBk    = l['instant_booking'] ?? s['instantBooking'];

    final hasPolicies = cancellation.isNotEmpty || usageRules.isNotEmpty
        || bookingInst.isNotEmpty || instantBk != null;
    if (!hasPolicies) return [];

    return [
      const SizedBox(height: 12),
      _SectionCard(
        title: 'Policies & Booking',
        icon: Icons.policy_rounded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (instantBk != null) ...[
              _InstantBookingBanner(isInstant: instantBk == true),
              if (cancellation.isNotEmpty || usageRules.isNotEmpty || bookingInst.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: Color(0xFFF3F4F6)),
                ),
            ],
            if (cancellation.isNotEmpty) ...[
              _PolicyBlock(
                icon: Icons.cancel_outlined,
                color: const Color(0xFFEF4444),
                label: 'Cancellation Policy',
                text: cancellation,
              ),
              if (usageRules.isNotEmpty || bookingInst.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: Color(0xFFF3F4F6)),
                ),
            ],
            if (usageRules.isNotEmpty) ...[
              _PolicyBlock(
                icon: Icons.gavel_rounded,
                color: const Color(0xFF6366F1),
                label: 'Usage Rules',
                text: usageRules,
              ),
              if (bookingInst.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1, color: Color(0xFFF3F4F6)),
                ),
            ],
            if (bookingInst.isNotEmpty)
              _PolicyBlock(
                icon: Icons.info_outline_rounded,
                color: kPrimaryColor,
                label: 'Booking Instructions',
                text: bookingInst,
              ),
          ],
        ),
      ),
    ];
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HELPER WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

// Rounded white card with subtle shadow
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  const _Card({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

// Section card with title + icon header
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: kPrimaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 15, color: kPrimaryColor),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E1B4B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(height: 20, color: Color(0xFFF3F4F6)),
          child,
        ],
      ),
    );
  }
}

// ── Data row list ────────────────────────────────────────────────────────────
class _RowItem {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _RowItem(this.icon, this.color, this.label, this.value);
}

class _RowList extends StatelessWidget {
  final List<_RowItem> rows;
  const _RowList({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(rows.length, (i) {
        final r = rows[i];
        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: r.color.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(r.icon, size: 15, color: r.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.label,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: kTextSecondary,
                            letterSpacing: 0.3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r.value,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E1B4B),
                            height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (i < rows.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: Color(0xFFF3F4F6)),
              ),
          ],
        );
      }),
    );
  }
}

// ── Chip wrap ────────────────────────────────────────────────────────────────
class _ChipWrap extends StatelessWidget {
  final List<String> items;
  final Color color;
  final IconData? icon;
  const _ChipWrap({required this.items, required this.color, this.icon});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items
          .map(
            (item) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: color.withOpacity(0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 12, color: color),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    item,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: color),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

// ── Status pill ───────────────────────────────────────────────────────────────
class _StatusPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color color;
  const _StatusPill({required this.label, required this.bg, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5, height: 5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

// ── Category pill ─────────────────────────────────────────────────────────────
class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool subtle;
  const _Pill({required this.label, required this.color, this.subtle = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: subtle ? const Color(0xFFF3F4F6) : color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
            color: subtle ? const Color(0xFFE5E7EB) : color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: subtle ? kTextSecondary : color),
      ),
    );
  }
}

// ── Rating badge ──────────────────────────────────────────────────────────────
class _RatingBadge extends StatelessWidget {
  final String rating;
  const _RatingBadge({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 14),
          const SizedBox(width: 4),
          Text(
            rating,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF92400E)),
          ),
        ],
      ),
    );
  }
}

// ── Policy block ──────────────────────────────────────────────────────────────
class _PolicyBlock extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String text;
  const _PolicyBlock(
      {required this.icon,
      required this.color,
      required this.label,
      required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 7),
            Text(label,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
        const SizedBox(height: 7),
        Text(text,
            style: const TextStyle(
                fontSize: 13, color: kTextSecondary, height: 1.6)),
      ],
    );
  }
}

// ── Instant booking banner ────────────────────────────────────────────────────
class _InstantBookingBanner extends StatelessWidget {
  final bool isInstant;
  const _InstantBookingBanner({required this.isInstant});

  @override
  Widget build(BuildContext context) {
    final color = isInstant ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
    final bg    = isInstant ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7);
    final icon  = isInstant ? Icons.bolt_rounded     : Icons.pending_rounded;
    final label = isInstant ? 'Instant Booking Enabled' : 'Manual Approval Required';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          ),
        ],
      ),
    );
  }
}

// ── Circle icon button (appbar) ───────────────────────────────────────────────
class _CircleBtn extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _CircleBtn({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.38),
            shape: BoxShape.circle,
          ),
          child: child,
        ),
      ),
    );
  }
}
