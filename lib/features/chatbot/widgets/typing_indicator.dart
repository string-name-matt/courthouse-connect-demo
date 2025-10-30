import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class TypingIndicator extends StatelessWidget {
  const TypingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
      child: Row(
        children: [
          Text('Courtney is typing...'),
          SizedBox(width: 10),
          SpinKitThreeBounce(
            color: Colors.grey,
            size: 10.0,
          ),
        ],
      ),
    );
  }
}
