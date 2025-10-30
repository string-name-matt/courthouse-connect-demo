import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../utils/utils.dart';
import '../../providers/help_article_provider.dart';

class SearchField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final VoidCallback onClear;
  final String firstName;

  const SearchField({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.onClear,
    required this.firstName,
  });

  @override
  ConsumerState<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<SearchField> {
  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);
    final searchState = ref.watch(searchResultsProvider);

    return TextField(
      controller: widget.controller,
      onSubmitted: (_) => widget.onSubmit(),
      decoration: InputDecoration(
        hintText: "Search...",
        hintStyle: TextStyle(fontSize: mobile ? 14 : 16),
        prefixIcon: searchState.isLoading
            ? Container(
                width: 20,
                height: 20,
                padding: const EdgeInsets.all(12),
                child: const CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.search),
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.controller.text.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.clear),
                onPressed: widget.onClear,
              ),
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: searchState.isLoading ? null : widget.onSubmit,
            ),
          ],
        ),
      ),
    );
  }
}
