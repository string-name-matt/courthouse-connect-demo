// lib/features/class_scheduling/providers/schedule_provider.dart

import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parse;
import 'package:http/http.dart' as http;

import '../models/class_detail_model.dart'; // Corrected import
import '../models/class_schedule_item.dart';
import '../models/class_type_model.dart';
import '../models/location_model.dart';
import '../models/schedule_day_model.dart';
import '../models/studio_model.dart';

class ScheduleFilter extends Equatable {
  final int locationId;
  final int studioId;
  final int classId;
  final DateTime date;

  const ScheduleFilter({
    required this.locationId,
    this.studioId = 0,
    this.classId = 0,
    required this.date,
  });

  @override
  List<Object?> get props =>
      [locationId, studioId, classId, date.toIso8601String().substring(0, 10)];
}

final scheduleServiceProvider = Provider((ref) => ScheduleService());

final scheduleFiltersProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(scheduleServiceProvider).fetchAllFilters();
});

final scheduleProvider =
    FutureProvider.family<List<ScheduleDay>, ScheduleFilter>(
        (ref, filter) async {
  final scheduleService = ref.watch(scheduleServiceProvider);
  return scheduleService.fetchSchedule(
    locationId: filter.locationId,
    studioId: filter.studioId,
    classId: filter.classId,
    date: filter.date,
  );
});

final classDetailProvider =
    FutureProvider.family<ClassDetail, int>((ref, eventId) async {
  return ref.watch(scheduleServiceProvider).fetchClassDetail(eventId: eventId);
});

class ScheduleService {
  final String _baseApiUrl =
      'https://ws.motionvibe.com/ScheduleLoaderService.asmx';

  Future<dom.Document> _getScheduleDocument({
    required int locationId,
    int studioId = 0,
    int classId = 0,
    DateTime? date,
  }) async {
    final payload = {
      "n": 558,
      "c": locationId,
      "LocationID": locationId,
      "StudioID": studioId,
      "ClassID": classId,
      "cat": 0,
      "_date": date != null ? '${date.month}/${date.day}/${date.year}' : '',
      "addDays": 0,
      "d": 1,
      "ns": 0,
      "oldD": 1,
    };
    final response = await http.post(
      Uri.parse('$_baseApiUrl/GetNetworkSchedule'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(payload),
    );
    if (response.statusCode == 200) {
      return parse(jsonDecode(response.body)['d']);
    } else {
      throw Exception('Failed to load schedule data');
    }
  }

  Future<Map<String, dynamic>> fetchAllFilters() async {
    final document = await _getScheduleDocument(locationId: 559);
    final locations = _parseSelectOptions<Location>(document,
        '#MVselectLocation', (id, name) => Location(id: id, name: name));
    final studios = _parseSelectOptions<Studio>(
        document, '#selectStudio', (id, name) => Studio(id: id, name: name));
    final classTypes = _parseSelectOptions<ClassType>(document,
        '#selectClasses', (id, name) => ClassType(id: id, name: name));
    return {
      'locations': locations,
      'studios': studios,
      'classTypes': classTypes
    };
  }

  List<T> _parseSelectOptions<T>(dom.Document document, String selector,
      T Function(String id, String name) fromJson) {
    final List<T> items = [];
    final options = document.querySelectorAll('$selector option');
    for (var option in options) {
      final name = option.text.trim();
      final id = option.attributes['value']?.trim();
      if (id != null && name.isNotEmpty) {
        items.add(fromJson(id, name));
      }
    }
    return items;
  }

  Future<List<ScheduleDay>> fetchSchedule({
    required int locationId,
    int studioId = 0,
    int classId = 0,
    required DateTime date,
  }) async {
    final document = await _getScheduleDocument(
        locationId: locationId,
        studioId: studioId,
        classId: classId,
        date: date);
    final List<ScheduleDay> weeklySchedule = [];
    final dayColumns =
        document.querySelectorAll('td[style*="vertical-align:top;"]');

    for (var column in dayColumns) {
      final dayHeader = column.querySelector('.MVbigLabelPlain');
      if (dayHeader == null) continue;

      final date = dayHeader.querySelector('b')?.text.trim() ?? '';
      final dayName = dayHeader.text.replaceFirst(date, '').trim();
      final List<ClassScheduleItem> classes = [];
      final listItems = column.querySelectorAll('.MV_Event > li');

      for (var item in listItems) {
        final time =
            item.querySelector('.MVpop_event + li > div')?.text.trim() ??
                'No Time';
        final className =
            item.querySelector('.MVsmallLabel')?.text.trim() ?? 'No Name';
        final instructor =
            item.querySelector('td[align="center"]')?.text.trim() ?? 'TBA';
        final imageUrl = item.querySelector('img')?.attributes['src'];

        // FIXED: Added the logic to parse the Event ID from the onclick attribute
        final onclickAttr = item.attributes['onclick'] ?? '';
        final eventIdMatch =
            RegExp(r'LoadEvent\((\d+),').firstMatch(onclickAttr);
        final eventId = int.tryParse(eventIdMatch?.group(1) ?? '0') ?? 0;

        if (className != 'No Name' && className.isNotEmpty) {
          classes.add(
            ClassScheduleItem(
              eventId: eventId,
              time: time,
              className: className,
              instructor: instructor.isEmpty ? 'TBA' : instructor,
              imageUrl: imageUrl,
            ),
          );
        }
      }

      if (classes.isNotEmpty) {
        weeklySchedule
            .add(ScheduleDay(dayName: dayName, date: date, classes: classes));
      }
    }
    return weeklySchedule;
  }

  Future<ClassDetail> fetchClassDetail({required int eventId}) async {
    const eventApiUrl =
        'https://ws.motionvibe.com/ScheduleLoaderService.asmx/GetEventsData';
    final payload = {
      'EventID': eventId,
      'Calories': 0,
      'Duration': '',
      'BuyNowLink': ''
    };

    final response = await http.post(
      Uri.parse(eventApiUrl),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      final htmlString = jsonResponse['d'];
      final document = parse(htmlString);

      // --- PARSING LOGIC UPDATED HERE ---
      final timeRange =
          document.querySelector('.MVbigLabelWhite')?.text.trim() ?? 'N/A';
      final dayOfWeek =
          document.querySelector('.MVmediumLabelWhitePlain')?.text.trim() ??
              'N/A';
      final duration =
          document.querySelector('[id*="lblDuration"]')?.text.trim() ?? 'N/A';

      // Get the short description
      final shortDescription =
          document.querySelector('[id*="lblDescription"]')?.text.trim() ??
              'No description available.';

      // Get the full description from the hidden table
      final fullDescription = document
          .querySelector('#tblDescription .MVsmallLabelPlain div')
          ?.text
          .trim();

      // Check if the "View Full Description" link exists and is visible
      final hasFullDescriptionLink =
          document.querySelector('#trDescriptionLink[style*="display:block"]');

      return ClassDetail(
        timeRange: timeRange,
        dayOfWeek: dayOfWeek,
        duration: duration,
        shortDescription: shortDescription,
        // Use the full description if available, otherwise default to the short one
        fullDescription: (fullDescription != null && fullDescription.isNotEmpty)
            ? fullDescription
            : shortDescription,
        // The button should only show if the link was visible AND we found a longer description
        hasFullDescription: hasFullDescriptionLink != null &&
            (fullDescription?.isNotEmpty ?? false),
      );
    } else {
      throw Exception('Failed to load class details');
    }
  }
}
