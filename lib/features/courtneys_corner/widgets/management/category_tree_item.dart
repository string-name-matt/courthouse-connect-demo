// category_tree_item.dart
import 'package:flutter/material.dart';

import '../../models/help_category_model.dart';
import '../../services/category_admin_service.dart';

/// Individual category item in the management tree with inline editing
class CategoryTreeItem extends StatefulWidget {
  final HelpCategory category;
  final int articleCount;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onRefresh;

  const CategoryTreeItem({
    super.key,
    required this.category,
    required this.articleCount,
    required this.isSelected,
    required this.onTap,
    required this.onRefresh,
  });

  @override
  State<CategoryTreeItem> createState() => _CategoryTreeItemState();
}

class _CategoryTreeItemState extends State<CategoryTreeItem> {
  bool _isEditing = false;
  late TextEditingController _editController;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.category.name);
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      elevation: widget.isSelected ? 2 : 0,
      color: widget.isSelected ? Colors.blue.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: widget.isSelected ? Colors.blue : Colors.grey.shade300,
          width: widget.isSelected ? 2 : 1,
        ),
      ),
      child: ListTile(
        leading: Icon(
          Icons.folder,
          color: widget.isSelected ? Colors.blue : Colors.orange,
        ),
        title: _isEditing ? _buildEditField() : _buildTitle(),
        subtitle: _buildSubtitle(),
        trailing: _buildActions(),
        onTap: widget.onTap,
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      widget.category.name,
      style: TextStyle(
        fontWeight: widget.isSelected ? FontWeight.bold : FontWeight.w500,
        color: widget.isSelected ? Colors.blue.shade900 : Colors.black87,
      ),
    );
  }

  Widget _buildEditField() {
    return TextField(
      controller: _editController,
      autofocus: true,
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        border: OutlineInputBorder(),
      ),
      onSubmitted: (_) => _saveEdit(),
    );
  }

  Widget _buildSubtitle() {
    return Text(
      '${widget.articleCount} article${widget.articleCount != 1 ? 's' : ''}',
      style: TextStyle(
        fontSize: 12,
        color: Colors.grey.shade600,
      ),
    );
  }

  Widget _buildActions() {
    if (_isEditing) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.check, color: Colors.green, size: 20),
            onPressed: _saveEdit,
            tooltip: 'Save',
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.grey, size: 20),
            onPressed: _cancelEdit,
            tooltip: 'Cancel',
          ),
        ],
      );
    }

    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 20),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit, size: 18),
              SizedBox(width: 8),
              Text('Rename'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, size: 18, color: Colors.red),
              SizedBox(width: 8),
              Text('Delete', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'edit') {
          setState(() => _isEditing = true);
        } else if (value == 'delete') {
          _confirmDelete();
        }
      },
    );
  }

  Future<void> _saveEdit() async {
    final newName = _editController.text.trim();
    if (newName.isEmpty || newName == widget.category.name) {
      _cancelEdit();
      return;
    }

    try {
      await CategoryAdminService.updateCategoryName(
        'courthouse_club_fitness',
        widget.category.id,
        newName,
      );

      if (mounted) {
        setState(() => _isEditing = false);
        widget.onRefresh();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Category renamed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error renaming category: $e')),
        );
      }
    }
  }

  void _cancelEdit() {
    setState(() {
      _isEditing = false;
      _editController.text = widget.category.name;
    });
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Category'),
        content: Text(
          'Delete "${widget.category.name}"?\n\n'
          'This will affect ${widget.articleCount} article(s) in this category.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await CategoryAdminService.deleteCategory(
          'courthouse_club_fitness',
          widget.category.id,
        );

        if (mounted) {
          widget.onRefresh();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Category deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting category: $e')),
          );
        }
      }
    }
  }
}
