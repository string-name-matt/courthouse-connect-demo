import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/class_schedule_item.dart';
import '../models/schedule_day_model.dart';
import 'schedule_class_card.dart';

const double _dayColumnWidth = 250.0;
const double _timeRulerWidth = 80.0;
const double _hourHeight = 120.0;
const int _startHour = 5;
const int _endHour = 22;

/// Scrollable grid view displaying scheduled classes for a week.
class ScheduleGrid extends StatelessWidget {
  const ScheduleGrid({Key? key, required this.dailySchedule, required this.weekStartDate})
      : super(key: key);

  final List<ScheduleDay> dailySchedule;
  final DateTime weekStartDate;

  @override
  Widget build(BuildContext context) {
    final scheduleMap = {
      for (var day in dailySchedule)
        '${day.dayName.toUpperCase().trim()} ${day.date.trim()}': day,
    };

    final weekDays =
        List.generate(7, (index) => weekStartDate.add(Duration(days: index)));

    return CustomScrollView(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _ScheduleHeaderDelegate(weekDays: weekDays),
        ),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _TimeRuler(),
                ...weekDays.map((date) {
                  final dayKey =
                      '${DateFormat('EEE').format(date).toUpperCase()} ${date.day}';
                  final dayData = scheduleMap[dayKey];
                  return _DayColumn(day: dayData);
                }).toList(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ScheduleHeaderDelegate extends SliverPersistentHeaderDelegate {
  final List<DateTime> weekDays;

  const _ScheduleHeaderDelegate({required this.weekDays});

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.grey.shade100,
      child: Row(
        children: [
          const SizedBox(width: _timeRulerWidth),
          ...weekDays.map((date) => _DayHeader(date: date)).toList(),
        ],
      ),
    );
  }

  @override
  double get maxExtent => 65.0;

  @override
  double get minExtent => 65.0;

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}

class _TimeRuler extends StatelessWidget {
  const _TimeRuler({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate((_endHour - _startHour) * 2, (index) {
        final hour = _startHour + index ~/ 2;
        final isHalfHour = index % 2 == 1;
        return Container(
          width: _timeRulerWidth,
          height: _hourHeight / 2,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isHalfHour ? Colors.grey.shade200 : Colors.grey.shade300,
              ),
            ),
          ),
          padding: const EdgeInsets.only(top: 4, right: 8),
          alignment: Alignment.topRight,
          child: isHalfHour
              ? null
              : Text(
                  DateFormat.j().format(DateTime(2025, 1, 1, hour)),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        );
      }),
    );
  }
}

class _EventLayoutInfo {
  final ClassScheduleItem item;
  final int startMinutes;
  final int endMinutes;
  int columnIndex = 0;

  _EventLayoutInfo({
    required this.item,
    required this.startMinutes,
    required this.endMinutes,
  });

  double get top => ((startMinutes / 60.0) - _startHour) * _hourHeight;

  double get height => ((endMinutes - startMinutes) / 60.0) * _hourHeight;

  bool overlaps(_EventLayoutInfo other) {
    return endMinutes > other.startMinutes && startMinutes < other.endMinutes;
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({Key? key, this.day}) : super(key: key);

  final ScheduleDay? day;

  int _timeToMinutes(String time) {
    try {
      final format = DateFormat('h:mm a');
      final dateTime = format.parse(time.toUpperCase());
      return dateTime.hour * 60 + dateTime.minute;
    } catch (e) {
      return -1;
    }
  }

  int _durationToMinutes(ClassScheduleItem item) {
    final className = item.className.toLowerCase();
    int duration = 60;
    if (className.contains('30')) duration = 30;
    if (className.contains('45')) duration = 45;
    if (className.contains('55')) duration = 55;
    if (className.contains('2 hr')) duration = 120;
    if (className.contains('4 hr')) duration = 240;
    return math.max(30, duration);
  }

  List<_EventLayoutInfo> _calculateLayouts(List<ClassScheduleItem> classes) {
    if (classes.isEmpty) return [];

    final events = classes
        .map((item) {
          final start = _timeToMinutes(item.time);
          if (start < 0) return null;
          final duration = _durationToMinutes(item);
          return _EventLayoutInfo(
            item: item,
            startMinutes: start,
            endMinutes: start + duration,
          );
        })
        .where((e) => e != null)
        .cast<_EventLayoutInfo>()
        .toList();

    events.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    for (int i = 0; i < events.length; i++) {
      final currentEvent = events[i];
      int maxConcurrent = 0;
      for (int j = 0; j < i; j++) {
        final previousEvent = events[j];
        if (currentEvent.overlaps(previousEvent)) {
          maxConcurrent = math.max(maxConcurrent, previousEvent.columnIndex + 1);
        }
      }
      currentEvent.columnIndex = maxConcurrent;
    }
    return events;
  }

  @override
  Widget build(BuildContext context) {
    final classes = day?.classes ?? [];
    final layouts = _calculateLayouts(classes);

    return Container(
      width: _dayColumnWidth,
      height: (_endHour - _startHour) * _hourHeight,
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Stack(
        children: [
          ...layouts.map((layout) {
            final indent = layout.columnIndex * 25.0;
            final cardWidth = _dayColumnWidth - indent;

            return Positioned(
              key: ValueKey(layout.item.eventId),
              top: layout.top,
              left: indent,
              width: cardWidth,
              height: layout.height,
              child: Padding(
                padding: const EdgeInsets.only(right: 4.0, bottom: 2.0),
                child: ScheduleClassCard(item: layout.item),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({Key? key, required this.date}) : super(key: key);

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(date, DateTime.now());
    return Container(
      width: _dayColumnWidth,
      height: 65,
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: Colors.grey.shade200),
          bottom: BorderSide(color: Colors.grey.shade300, width: 2),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            DateFormat('EEE').format(date).toUpperCase(),
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          CircleAvatar(
            radius: 14,
            backgroundColor:
                isToday ? Theme.of(context).primaryColor : Colors.transparent,
            child: Text(
              '${date.day}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isToday ? Colors.white : Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridLines extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate((_endHour - _startHour), (index) {
        return Container(
          height: _hourHeight,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
          ),
        );
      }),
    );
  }
}
