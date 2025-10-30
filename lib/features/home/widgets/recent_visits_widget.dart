// lib/features/home/widgets/recent_visits_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../utils/utils.dart';
import '../models/recent_visit_model.dart';
import '../providers/recent_visits_provider.dart';

class RecentVisitsWidget extends ConsumerWidget {
  final Function(int) onVisitTapped;

  const RecentVisitsWidget({
    Key? key,
    required this.onVisitTapped,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentVisits = ref.watch(recentVisitsProvider);

    if (recentVisits.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recently Visited',
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.w600,
            color: Colors.blueGrey[700],
            fontSize: isMobile(context) ? 14 : 16,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: isMobile(context) 
            ? _buildMobileLayout(recentVisits, context)
            : _buildDesktopLayout(recentVisits, context),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(List<RecentVisit> visits, BuildContext context) {
    return Column(
      children: visits.take(2).map((visit) => _buildVisitTile(visit, context, true)).toList(),
    );
  }

  Widget _buildDesktopLayout(List<RecentVisit> visits, BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: visits.map((visit) => SizedBox(
        width: 80,
        height: 70,
        child: _buildVisitTile(visit, context, false),
      )).toList(),
    );
  }

  Widget _buildVisitTile(RecentVisit visit, BuildContext context, bool isMobileLayout) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onVisitTapped(visit.screenIndex),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: isMobileLayout ? null : double.infinity,
          height: isMobileLayout ? null : double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isMobileLayout ? 12 : 8,
            vertical: isMobileLayout ? 8 : 6,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey[300]!),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withValues(alpha: 0.1),
                spreadRadius: 1,
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: isMobileLayout 
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    visit.icon,
                    size: 18,
                    color: Colors.blueGrey[600],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      visit.title,
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.blueGrey[700],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    visit.icon,
                    size: 18,
                    color: Colors.blueGrey[600],
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: Text(
                      visit.title,
                      style: GoogleFonts.roboto(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: Colors.blueGrey[700],
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
        ),
      ),
    );
  }
}