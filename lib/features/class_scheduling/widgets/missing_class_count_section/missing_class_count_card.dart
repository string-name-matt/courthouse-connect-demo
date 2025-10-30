import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';

import '../../models/class_instance_model.dart';
import '../../models/class_model.dart';

class MissingClassCountCard extends StatefulWidget {
  final ClassInstanceModel instance;
  final List<ClassModel> classes;
  final VoidCallback onCountSubmitted;

  const MissingClassCountCard({
    Key? key,
    required this.instance,
    required this.classes,
    required this.onCountSubmitted,
  }) : super(key: key);

  @override
  _MissingClassCountCardState createState() => _MissingClassCountCardState();
}

class _MissingClassCountCardState extends State<MissingClassCountCard> {
  final TextEditingController _countController = TextEditingController();

  @override
  void dispose() {
    _countController.dispose();
    super.dispose();
  }

  void _submitCount() async {
    final count = int.tryParse(_countController.text);
    if (count != null && count >= 0) {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('class_instances')
          .doc(widget.instance.id)
          .update({
        'classCount': count,
        'status': 'completed',
      });
      widget.onCountSubmitted();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Class count submitted successfully!'),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid number of attendees.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, yyyy');
    final shortDateFormat = DateFormat('M/d/yy');
    final dayFormat = DateFormat('EEEE');
    final timeFormat = DateFormat('h:mm a');

    final classModel = widget.classes.firstWhere(
      (cls) => cls.id == widget.instance.classId,
      orElse: () => ClassModel(
        id: '',
        name: 'Unknown Class',
        description: '',
        locations: [],
        instructors: [],
        classLogoUrl: '',
        subRequested: false,
        attendanceTracking: [],
      ),
    );

    return SizedBox(
      width: 290,
      height: 280, // Increased height to fit input field and button
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(top: 10, left: 10.0, bottom: 10.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.red.withOpacity(0.2), width: 1),
        ),
        elevation: 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Class Picture Background
            Positioned.fill(
              child: Opacity(
                opacity: 0.65,
                child: CachedNetworkImage(
                  imageUrl: classModel.classLogoUrl.isNotEmpty
                      ? classModel.classLogoUrl
                      : 'assets/images/ch_logo_main.png',
                  fit: BoxFit.contain,
                  errorWidget: (context, url, error) {
                    print('Image loading error: $error for URL: $url');
                    return Container(color: Colors.grey[200]);
                  },
                  placeholder: (context, url) => Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(color: Colors.grey[200]),
                  ),
                ),
              ),
            ),
            // Overlay with a subtle red tint
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withOpacity(0.9),
                    Colors.red[50]!.withOpacity(0.9),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Class Details
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          classModel.name,
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Colors.black26,
                                offset: Offset(1.0, 1.0),
                                blurRadius: 1.0,
                              ),
                            ],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.location_on,
                                size: 14, color: Colors.blueGrey[700]),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                widget.instance.location ?? 'Unknown Location',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.blueGrey[700],
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.calendar_today,
                                size: 14, color: Colors.blueGrey[600]),
                            const SizedBox(width: 4),
                            Text(
                              widget.instance.startTime != null
                                  ? '${dayFormat.format(widget.instance.startTime!)} - ${shortDateFormat.format(widget.instance.startTime!)}'
                                  : 'No Date',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.blueGrey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 14, color: Colors.blueGrey[600]),
                            const SizedBox(width: 4),
                            Text(
                              widget.instance.startTime != null &&
                                      widget.instance.endTime != null
                                  ? '${timeFormat.format(widget.instance.startTime!)} - ${timeFormat.format(widget.instance.endTime!)}'
                                  : 'No Time',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.blueGrey[600],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
                    ),
                    // Input Field and Submit Button
                    Column(
                      children: [
                        TextField(
                          controller: _countController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Class Count',
                            border: const OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 10),
                            labelStyle: const TextStyle(fontSize: 12),
                            isDense: true,
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: Colors.grey[400]!),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide:
                                  BorderSide(color: Colors.blueGrey[700]!),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          style: const TextStyle(fontSize: 12),
                          onSubmitted: (value) => _submitCount(),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: _submitCount,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red[400],
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                            ),
                            child: const Text(
                              'Submit',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
