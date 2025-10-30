import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../shared/side_tooltip.dart';
import '../../../shared/widgets/show_stacked_article_dialog.dart';
import 'courtney_generate_article_flow.dart';

class PostAsArticleMenu extends StatelessWidget {
  final Map<String, dynamic> request;

  const PostAsArticleMenu({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Post as club news article',
      icon:
          const Icon(Icons.article_outlined, size: 30, color: Colors.blueGrey),
      onSelected: (value) {
        if (value == 'custom') {
          _openCustomArticle(context, request);
        } else if (value == 'courtney') {
          handleCourtneyArticleFlow(context, request);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'custom',
          child: SideTooltip(
            message: "Create your own article",
            child: Row(
              children: [
                Icon(Icons.edit_note, size: 40, color: Colors.blueGrey),
                SizedBox(width: 10),
                Text('Custom Article'),
              ],
            ),
          ),
        ),
        PopupMenuItem<String>(
          value: 'courtney',
          child: SideTooltip(
            message:
                "Let Courtney generate a Club News article from the request.\n(You can edit it before posting)",
            child: Padding(
              padding: const EdgeInsets.only(top: 10.0),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/images/courtney_solution_small.svg',
                    width: 40,
                    height: 50,
                  ),
                  const SizedBox(width: 10),
                  const Text('Let Courtney Do It'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _openCustomArticle(BuildContext context, Map<String, dynamic> request) {
    final club = request['responses']?['0'] ?? '';
    showStackedArticleDialog(
      context: context,
      request: request,
      selectedClub: club,
      shouldGenerateImage: false,
    );
  }
}
