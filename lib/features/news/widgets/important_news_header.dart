import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import 'article_management_buttons.dart';

class ImportantNewsHeader extends ConsumerWidget {
  const ImportantNewsHeader({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    final mobile = isMobile(context); // using your utility

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'COURTHOUSE ',
                    style: TextStyle(
                      fontWeight: FontWeight.normal,
                      color: Colors.blueGrey[800],
                      fontSize: mobile ? 18 : 26,
                    ),
                  ),
                  TextSpan(
                    text: 'CONNECT',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey[500],
                      fontSize: mobile ? 18 : 26,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            // Admin Controls
            const ArticleManagementButtons(
              allowAdmin: true,
              allowClubDirectors: false,
              allowCorporateDirectors: false,
            ),
          ],
        ),
        const SizedBox(height: 1),
        Divider(
          color: Colors.blueGrey[200],
          thickness: 1,
        ),
      ],
    );
  }
}
