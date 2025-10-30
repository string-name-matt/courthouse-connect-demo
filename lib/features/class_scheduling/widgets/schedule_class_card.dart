import 'package:flutter/material.dart';

import '../models/class_schedule_item.dart';
import '../dialog/class_schedule_detail_dialog.dart';

/// Card widget showing a single class on the schedule grid.
class ScheduleClassCard extends StatelessWidget {
  const ScheduleClassCard({Key? key, required this.item}) : super(key: key);

  final ClassScheduleItem item;

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.teal,
      Colors.indigo,
      Colors.orange,
      Colors.purple,
      Colors.green,
      Colors.pink,
    ];
    final color = colors[item.className.hashCode % colors.length];

    return InkWell(
      onTap: () => showDialog(
        context: context,
        builder: (_) => ClassDetailDialog(
          eventId: item.eventId,
          className: item.className,
        ),
      ),
      child: Card(
        color: Colors.white.withOpacity(0.95),
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.15),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              stops: const [0.02, 0.02],
              colors: [color, Colors.transparent],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.className,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.instructor,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    item.time,
                    style: TextStyle(
                      color: color.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
