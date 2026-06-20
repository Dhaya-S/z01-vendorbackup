import 'package:flutter/material.dart';
import '../../core/constants.dart';
import '../../core/vendor_service.dart';
import 'view_listing_screen.dart';

/// Reviews & Reputation Screen.
/// Overview stats, recent reviews, and response actions.
class ReviewsScreen extends StatefulWidget {
  final Map<String, dynamic>? vendor;
  final List<Map<String, dynamic>> reviews;
  final List<Map<String, dynamic>> listings;

  const ReviewsScreen({super.key, this.vendor, required this.reviews, this.listings = const []});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  List<Map<String, dynamic>> _localReviews = [];
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    _localReviews = List<Map<String, dynamic>>.from(widget.reviews);
  }

  void _showReplyDialog(BuildContext context, String reviewId) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Reply to Review', style: TextStyle(fontWeight: FontWeight.bold)),
          content: TextField(
            controller: textController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Enter your response...',
              border: OutlineInputBorder(),
              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: kPrimaryColor)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final replyText = textController.text.trim();
                if (replyText.isEmpty) return;
                
                Navigator.pop(dialogContext); // close dialog
                
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sending reply...')),
                );
                
                try {
                  await VendorService().replyToReview(reviewId, replyText);
                  
                  // Update local reviews list
                  setState(() {
                    final idx = _localReviews.indexWhere((r) => r['id']?.toString() == reviewId);
                    if (idx != -1) {
                      _localReviews[idx] = {
                        ..._localReviews[idx],
                        'vendor_reply': replyText,
                      };
                    }
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Reply submitted successfully!')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to submit reply: $e')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
              child: const Text('Send', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // Helper to capitalize first letter
  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  int get totalReviews => _localReviews.length;

  double get averageRating {
    if (_localReviews.isEmpty) {
      return double.tryParse(widget.vendor?['average_rating']?.toString() ?? widget.vendor?['averageRating']?.toString() ?? '5.0') ?? 5.0;
    }
    double sum = _localReviews.fold(0.0, (acc, r) => acc + (double.tryParse(r['rating']?.toString() ?? '5') ?? 5.0));
    return sum / _localReviews.length;
  }

  int getCount(int star) {
    return _localReviews.where((r) => (double.tryParse(r['rating']?.toString() ?? '0') ?? 0.0).round() == star).length;
  }

  double getPct(int star) {
    if (totalReviews == 0) return 0.0;
    return getCount(star) / totalReviews;
  }

  List<String> getMostPraised() {
    final Set<String> tags = {};
    for (var r in _localReviews) {
      final comment = (r['review_text'] ?? r['comment'] ?? '').toString().toLowerCase();
      final ratingVal = double.tryParse(r['rating']?.toString() ?? '0') ?? 0.0;
      if (ratingVal >= 4) {
        if (comment.contains('setup') || comment.contains('space') || comment.contains('lighting') || comment.contains('immaculate') || comment.contains('studio')) {
          tags.add('Professional setup');
        }
        if (comment.contains('communication') || comment.contains('friendly') || comment.contains('responsive') || comment.contains('helpful') || comment.contains('behavior')) {
          tags.add('Smooth communication');
        }
        if (comment.contains('quality') || comment.contains('equipment') || comment.contains('gear') || comment.contains('camera') || comment.contains('lens')) {
          tags.add('Equipment quality');
        }
        if (comment.contains('delivery') || comment.contains('time') || comment.contains('fast') || comment.contains('punctual')) {
          tags.add('Timely delivery');
        }
      }
    }
    if (tags.length < 2) {
      tags.addAll(['Professional setup', 'Smooth communication', 'Equipment quality', 'Timely delivery']);
    }
    return tags.toList();
  }

  List<String> getImprovementAreas() {
    final Set<String> tags = {};
    for (var r in _localReviews) {
      final comment = (r['review_text'] ?? r['comment'] ?? '').toString().toLowerCase();
      final ratingVal = double.tryParse(r['rating']?.toString() ?? '0') ?? 0.0;
      if (ratingVal <= 3) {
        if (comment.contains('ac') || comment.contains('air') || comment.contains('hot') || comment.contains('cooling')) {
          tags.add('AC maintenance');
        }
        if (comment.contains('park') || comment.contains('parking') || comment.contains('car') || comment.contains('vehicle')) {
          tags.add('Parking access');
        }
        if (comment.contains('slow') || comment.contains('delay') || comment.contains('late') || comment.contains('wait') || comment.contains('time')) {
          tags.add('Response time');
        }
        if (comment.contains('clean') || comment.contains('dirty') || comment.contains('dust') || comment.contains('smell') || comment.contains('mess')) {
          tags.add('Cleanliness');
        }
      }
    }
    
    final hasLowRating = _localReviews.any((r) => (double.tryParse(r['rating']?.toString() ?? '5') ?? 5.0) <= 3.0);
    if (hasLowRating && tags.isEmpty) {
      tags.addAll(['AC maintenance', 'Parking access']);
    }
    return tags.toList();
  }

  Map<String, dynamic> calculateTrend() {
    if (_localReviews.length < 2) {
      return {'text': 'Stable ratings', 'value': '+0.0', 'isPositive': true};
    }
    final half = (_localReviews.length / 2).floor();
    final newReviews = _localReviews.sublist(0, half);
    final oldReviews = _localReviews.sublist(half);
    
    final newAvg = newReviews.map((r) => double.tryParse(r['rating']?.toString() ?? '5') ?? 5.0).reduce((a, b) => a + b) / newReviews.length;
    final oldAvg = oldReviews.map((r) => double.tryParse(r['rating']?.toString() ?? '5') ?? 5.0).reduce((a, b) => a + b) / oldReviews.length;
    
    final diff = newAvg - oldAvg;
    final diffStr = (diff >= 0 ? '+' : '') + diff.toStringAsFixed(1);
    
    String trendText;
    if (diff > 0.1) {
      trendText = 'Ratings improving steadily';
    } else if (diff < -0.1) {
      trendText = 'Ratings showing slight decline';
    } else {
      if (newAvg >= 4.5) {
        trendText = 'Consistent excellent ratings';
      } else {
        trendText = 'Ratings holding steady';
      }
    }
    
    return {
      'text': trendText,
      'value': diffStr,
      'isPositive': diff >= 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final filteredReviews = _selectedCategory == 'All'
        ? _localReviews
        : _localReviews.where((r) => (r['listing_category']?.toString() ?? '') == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: Column(
        children: [
          _buildAppBar(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                _buildOverallRatingCard(),
                const SizedBox(height: 20),
                _buildFilterChips(),
                const SizedBox(height: 20),
                _buildRatingBreakdownCard(),
                const SizedBox(height: 20),
                _buildReviewInsightsCard(),
                const SizedBox(height: 20),
                _buildRecentReviewsSection(filteredReviews),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: const Color(0xFFF9FAFB),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 16, color: kTextPrimary),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Reviews',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: kTextPrimary,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Icon(
                Icons.search_rounded,
                size: 20,
                color: kTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallRatingCard() {
    final double avgRating = averageRating;
    final int total = totalReviews;
    final trend = calculateTrend();
    final String trendVal = trend['value'] ?? '+0.0';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: kPrimaryColor.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Overall Rating',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                avgRating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Based on $total reviews',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < avgRating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 16,
                    color: const Color(0xFFFBBF24),
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trendVal,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'this month',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final Set<String> rawCats = _localReviews
        .map((r) => r['listing_category']?.toString() ?? '')
        .where((c) => c.isNotEmpty)
        .toSet();
    final categories = ['All', ...rawCats];

    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedCategory = cat;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? kPrimaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? kPrimaryColor : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Text(
                  _capitalize(cat),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? Colors.white : kTextSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRatingBreakdownCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rating Breakdown',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: kTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          _ratingBreakdownRow(5),
          const SizedBox(height: 6),
          _ratingBreakdownRow(4),
          const SizedBox(height: 6),
          _ratingBreakdownRow(3),
          const SizedBox(height: 6),
          _ratingBreakdownRow(2),
          const SizedBox(height: 6),
          _ratingBreakdownRow(1),
        ],
      ),
    );
  }

  Widget _ratingBreakdownRow(int star) {
    final count = getCount(star);
    final pct = getPct(star);

    return Row(
      children: [
        Text(
          '$star',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: kTextPrimary,
          ),
        ),
        const SizedBox(width: 4),
        const Icon(
          Icons.star_rounded,
          size: 14,
          color: Color(0xFFFBBF24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: const Color(0xFFF3F4F6),
              valueColor: const AlwaysStoppedAnimation<Color>(kPrimaryColor),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 30,
          child: Text(
            '$count',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: kTextSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewInsightsCard() {
    final praised = getMostPraised();
    final improvements = getImprovementAreas();
    final trend = calculateTrend();
    final trendVal = trend['value'] ?? '+0.0';
    final trendText = trend['text'] ?? 'Ratings holding steady';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'REVIEW INSIGHTS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: kTextSecondary,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'MOST PRAISED',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF10B981),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: praised.map((tag) => _insightChip(tag, const Color(0xFFECFDF5), const Color(0xFF10B981))).toList(),
          ),
          const SizedBox(height: 14),
          const Text(
            'IMPROVEMENT AREAS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFFF59E0B),
            ),
          ),
          const SizedBox(height: 8),
          if (improvements.isEmpty)
            const Text(
              'No major improvement areas identified! 🎉',
              style: TextStyle(fontSize: 12, color: kTextSecondary, fontStyle: FontStyle.italic),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: improvements.map((tag) => _insightChip(tag, const Color(0xFFFFFBEB), const Color(0xFFF59E0B))).toList(),
            ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFF3F4F6), height: 1),
          const SizedBox(height: 14),
          const Text(
            'RECENT TREND',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: kPrimaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  trendText,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kTextPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kPrimaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      size: 14,
                      color: kPrimaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trendVal,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: kPrimaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _insightChip(String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildRecentReviewsSection(List<Map<String, dynamic>> filteredReviews) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'RECENT REVIEWS',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: kTextSecondary,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 12),
        if (filteredReviews.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 40),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF3F4F6)),
            ),
            child: Column(
              children: const [
                Icon(Icons.star_border_rounded, size: 32, color: Color(0xFFD1D5DB)),
                SizedBox(height: 12),
                Text('No reviews in this category', style: TextStyle(fontWeight: FontWeight.bold, color: kTextPrimary)),
              ],
            ),
          )
        else
          ...filteredReviews.map((r) {
            final userName = (r['user_name'] ?? 'User').toString();
            final cat = (r['listing_category'] ?? 'Listing').toString();
            final text = (r['review_text'] ?? '').toString();
            final ratingVal = int.tryParse(r['rating']?.toString() ?? '5') ?? 5;
            final images = r['images'] as List<dynamic>?;
            final vendorReply = r['vendor_reply']?.toString();
            final listingTitle = (r['listing_title'] ?? 'Listing Item').toString();

            // Simple static date to match mockup for now
            final date = 'May 18, 2026';

            return _ReviewCard(
              name: userName,
              date: date,
              rating: ratingVal,
              review: text,
              category: cat,
              images: images,
              listingTitle: listingTitle,
              vendorReply: vendorReply,
              onReplyTap: () {
                _showReplyDialog(context, r['id']?.toString() ?? '');
              },
              onTap: () {
                final listingId = r['listing_id']?.toString();
                if (listingId != null) {
                  final listing = widget.listings.cast<Map<String, dynamic>?>().firstWhere(
                    (l) => l?['id']?.toString() == listingId,
                    orElse: () => null,
                  );
                  if (listing != null) {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ViewListingScreen(listing: listing)));
                  }
                }
              },
            );
          }).toList(),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String name;
  final String date;
  final int rating;
  final String review;
  final String category;
  final List<dynamic>? images;
  final String listingTitle;
  final String? vendorReply;
  final VoidCallback? onReplyTap;
  final VoidCallback? onTap;

  const _ReviewCard({
    required this.name,
    required this.date,
    required this.rating,
    required this.review,
    required this.category,
    required this.listingTitle,
    this.images,
    this.vendorReply,
    this.onReplyTap,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasReply = vendorReply != null && vendorReply!.isNotEmpty;
    final initials = name.isNotEmpty
        ? name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join().toUpperCase()
        : 'U';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF3F4F6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: kPrimaryLight,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: kPrimaryColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: kTextPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: kPrimaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              category,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: kPrimaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Row(
                                children: List.generate(
                                  5,
                                  (i) => Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: i < rating
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFFE5E7EB),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                rating.toDouble().toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: kTextSecondary,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            date,
                            style: const TextStyle(
                              fontSize: 11,
                              color: kTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              listingTitle,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: kTextSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              review,
              style: const TextStyle(
                fontSize: 13,
                color: kTextPrimary,
                height: 1.4,
              ),
            ),
            if (images != null && images!.isNotEmpty) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: images!.length,
                  itemBuilder: (context, idx) {
                    final imgUrl = images![idx].toString();
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imgUrl,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              width: 60,
                              height: 60,
                              color: const Color(0xFFF3F4F6),
                              child: const Icon(Icons.image_not_supported, size: 20, color: Colors.grey),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (hasReply)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF5FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF3E8FF)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.reply_rounded, size: 14, color: kPrimaryColor),
                        SizedBox(width: 6),
                        Text('Your Response', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kPrimaryColor)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(vendorReply!, style: const TextStyle(fontSize: 12, color: kTextPrimary, height: 1.4)),
                  ],
                ),
              )
            else ...[
              const SizedBox(height: 12),
              GestureDetector(
                onTap: onReplyTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kPrimaryColor),
                  ),
                  child: const Text(
                    'Reply',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: kPrimaryColor,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
