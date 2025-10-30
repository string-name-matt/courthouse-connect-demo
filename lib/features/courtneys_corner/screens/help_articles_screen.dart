// help_articles_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../dialogs/add_help_article_dialog.dart';
import '../models/help_article_model.dart';
import '../providers/bulk_edit_provider.dart';
import '../providers/help_article_provider.dart';
import '../services/article_embedding_service.dart';
import '../widgets/bulk_action_bar.dart';
import '../widgets/help_articles/help_articles_search.dart';
import '../widgets/help_articles_sidebar.dart';
import 'article_management_screen.dart';
import 'help_article_view.dart';

class HelpArticlesScreen extends ConsumerStatefulWidget {
  const HelpArticlesScreen({super.key});

  @override
  ConsumerState<HelpArticlesScreen> createState() => _HelpArticlesScreenState();
}

class _HelpArticlesScreenState extends ConsumerState<HelpArticlesScreen> {
  bool _showSidebar = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isMobile = MediaQuery.of(context).size.width < 700;
    if (!isMobile) {
      // Always show sidebar on desktop
      _showSidebar = true;
    } else {
      // Collapse by default on mobile
      _showSidebar = false;
    }
  }

  void _toggleSidebar() {
    setState(() => _showSidebar = !_showSidebar);
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    final selectedArticleId = ref.watch(selectedArticleProvider);
    final helpArticlesAsync = ref.watch(helpArticlesCachedProvider);
    final bulkEditState = ref.watch(bulkEditProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final isDeveloper = ref.watch(isDeveloperProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor:
            bulkEditState.isEnabled ? Colors.blue.shade50 : Colors.white,
        title: Row(
          children: [
            const Text("Courtney's Corner"),
            const SizedBox(width: 12),

            // Show bulk edit mode indicator
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: bulkEditState.isEnabled
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox(),
              secondChild: Chip(
                label: Text(
                  'BULK EDIT',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade700,
                  ),
                ),
                backgroundColor: Colors.blue.shade100,
                avatar: const Icon(Icons.edit, color: Colors.blue),
              ),
            ),
          ],
        ),
        leading: isMobile
            ? IconButton(
                icon: const Icon(Icons.menu_book_outlined),
                color: Colors.blueGrey,
                onPressed: _toggleSidebar,
              )
            : null,
        actions: [
          if (isDeveloper)
            IconButton(
              icon: const Icon(Icons.auto_fix_high),
              tooltip: "Embed All Help Articles",
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text("Run Embedding?"),
                    content: const Text(
                        "This will embed all help articles for AI search. Continue?"),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text("Cancel"),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text("Continue"),
                      ),
                    ],
                  ),
                );

                if (confirm != true) return;

                final embeddingService = ArticleEmbeddingService(
                  openAiApiKey: dotenv.get('OPENAI_API_KEY'),
                );

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Embedding started...")),
                );

                await embeddingService.generateAndStoreAllEmbeddings();

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("✅ Embedding complete.")),
                );
              },
            ),
          if (isAdmin) ...[
            // Display a small "ADMIN" chip (smaller on mobile)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 4 : 8),
              child: Chip(
                label: Text(
                  'ADMIN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: isMobile ? 11 : 14,
                  ),
                ),
                backgroundColor: Colors.yellow.shade100,
                avatar: Icon(
                  Icons.star,
                  color: Colors.orange,
                  size: isMobile ? 16 : 20,
                ),
                padding: EdgeInsets.all(isMobile ? 2 : 4),
                visualDensity: isMobile
                    ? VisualDensity.compact
                    : VisualDensity.standard,
              ),
            ),

            // The Article Management icon
            IconButton(
              icon: const Icon(Icons.dashboard_customize),
              color: Colors.blueGrey,
              tooltip: "Article Management",
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ArticleManagementScreen(),
                  ),
                );
              },
            ),

            // The "Add Article" icon
            IconButton(
              color: Colors.blueGrey,
              icon: const Icon(Icons.add),
              tooltip: "Add Article",
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const AddHelpArticleDialog(),
              ),
            ),
          ],
        ],
      ),
      body: isMobile
          ? Stack(
              children: [
                // Main Content
                Positioned.fill(
                  child:
                      _buildMainContent(helpArticlesAsync, selectedArticleId),
                ),

                // Dimmed Background
                if (_showSidebar)
                  GestureDetector(
                    onTap: _toggleSidebar,
                    child: Container(
                      color: Colors.black.withOpacity(0.2),
                    ),
                  ),

                // Sidebar
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 250),
                  left: _showSidebar ? 0 : -280,
                  top: 0,
                  bottom: 0,
                  width: 280,
                  child: const Material(
                    elevation: 8,
                    color: Colors.white,
                    child: HelpArticlesSidebar(),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                const SizedBox(
                  width: 280,
                  child: HelpArticlesSidebar(),
                ),
                Expanded(
                  child:
                      _buildMainContent(helpArticlesAsync, selectedArticleId),
                ),
              ],
            ),
    );
  }

  Widget _buildMainContent(
    AsyncValue<List<HelpArticle>> helpArticlesAsync,
    String? selectedArticleId,
  ) {
    final bulkEditState = ref.watch(bulkEditProvider);

    return Column(
      children: [
        Expanded(
          child: helpArticlesAsync.when(
            data: (articles) {
              final article = articles.firstWhere(
                (a) => a.id == selectedArticleId,
                orElse: () => HelpArticle.empty(),
              );
              final isSearchView = article.id.isEmpty;

              return Container(
                color: bulkEditState.isEnabled
                    ? Colors.blue.shade50
                    : (isSearchView ? Colors.transparent : Colors.white),
                child: _buildMainContentBody(article, selectedArticleId),
              );
            },
            loading: () => Container(
              color: bulkEditState.isEnabled
                  ? Colors.blue.shade50
                  : Colors.transparent,
              child: _buildMainContentBody(null, selectedArticleId),
            ),
            error: (err, _) => Center(child: Text("Error: $err")),
          ),
        ),
        const BulkActionBar(),
      ],
    );
  }

  Widget _buildMainContentBody(HelpArticle? article, String? selectedArticleId) {
    // When loading or in search view
    if (article == null || article.id.isEmpty) {
      return HelpArticlesSearch(
        onArticleSelected: (selectedArticle, controller) {
          ref
              .read(selectedArticleProvider.notifier)
              .selectArticle(selectedArticle.id);
        },
      );
    }

    // When article is selected
    final doc = quill.Document.fromJson(article.content);
    final controller = quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );

    return HelpArticleView(
      key: ValueKey(article.id),
      article: article,
      quillController: controller,
      onBack: () {
        ref.read(selectedArticleProvider.notifier).selectArticle(null);
      },
    );
  }
}
