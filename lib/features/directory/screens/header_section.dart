import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../utils/utils.dart';

class HeaderSection extends StatelessWidget {
  const HeaderSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);

    return Container(
      width: double.infinity,
      padding: mobile
          ? const EdgeInsets.symmetric(vertical: 20.0, horizontal: 20)
          : const EdgeInsets.symmetric(vertical: 20.0, horizontal: 60),
      decoration: BoxDecoration(
        color: Colors.blueGrey[50],
        border: Border(
          bottom: BorderSide(
            color: Colors.blueGrey.shade200,
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.group,
            size: mobile ? 20 : 60,
            color: Colors.blueGrey[800],
          ),
          const SizedBox(width: 12),
          Text(
            'Employee Directory',
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w800,
              color: Colors.blueGrey[800],
              fontSize: mobile ? 18 : 20,
            ),
          ),
        ],
      ),
    );
  }
}