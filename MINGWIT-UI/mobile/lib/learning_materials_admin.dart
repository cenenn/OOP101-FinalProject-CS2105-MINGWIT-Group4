import 'package:flutter/material.dart';
import 'store.dart';

class LearningMaterialsAdminPage extends StatefulWidget {
  final CoastStore store;

  const LearningMaterialsAdminPage(this.store, {super.key});

  @override
  State<LearningMaterialsAdminPage> createState() =>
      _LearningMaterialsAdminPageState();
}

class _LearningMaterialsAdminPageState
    extends State<LearningMaterialsAdminPage> {
  bool loading = true;
  String? error;

  CoastStore get d => widget.store;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      await d.loadLearningMaterials(includeUnpublished: true);
    } catch (e) {
      error = e.toString();
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> _edit([Json? existing]) async {
    final data = await showDialog<Json>(
      context: context,
      builder: (_) => _LearningMaterialDialog(existing: existing),
    );

    if (data == null || !mounted) return;

    try {
      await d.saveLearningMaterial(data);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Learning material saved.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save failed: $e')),
        );
      }
    }
  }

  Future<void> _delete(Json material) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete learning material?'),
        content: Text('Delete "${material['title']}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await d.deleteLearningMaterial(material['id'].toString());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Learning material deleted.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!d.admin || d.demo) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage Learning Materials')),
        body: const Center(
          child: Text('A real administrator login is required.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Learning Materials'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Add material'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text('Could not load materials: $error'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListenableBuilder(
                    listenable: d,
                    builder: (context, _) {
                      if (d.learningMaterials.isEmpty) {
                        return ListView(
                          children: const [
                            SizedBox(height: 120),
                            Center(child: Text('No learning materials yet.')),
                          ],
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: d.learningMaterials.length,
                        itemBuilder: (context, index) {
                          final material = d.learningMaterials[index];
                          final isPublished =
                              material['published'] == true;

                          return Card(
                            child: ListTile(
                              title: Text(
                                material['title']?.toString() ?? '',
                              ),
                              subtitle: Text(
                                '${isPublished ? 'Published' : 'Draft'}'
                                '${material['description'] == null || material['description'].toString().isEmpty ? '' : '\n${material['description']}'}',
                              ),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _edit(material);
                                  }

                                  if (action == 'delete') {
                                    _delete(material);
                                  }

                                  if (action == 'publish') {
                                    d.saveLearningMaterial({
                                      'id': material['id'],
                                      'title': material['title'],
                                      'description':
                                          material['description'] ?? '',
                                      'content': material['content'],
                                      'published': !isPublished,
                                    }).catchError((e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content:
                                                Text('Update failed: $e'),
                                          ),
                                        );
                                      }
                                    });
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  PopupMenuItem(
                                    value: 'publish',
                                    child: Text(
                                      isPublished ? 'Unpublish' : 'Publish',
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
    );
  }
}

class _LearningMaterialDialog extends StatefulWidget {
  final Json? existing;

  const _LearningMaterialDialog({this.existing});

  @override
  State<_LearningMaterialDialog> createState() =>
      _LearningMaterialDialogState();
}


class _LearningMaterialDialogState
    extends State<_LearningMaterialDialog> {
  late final TextEditingController title;
  late final TextEditingController description;
  late final TextEditingController content;

  final formKey = GlobalKey<FormState>();
  late bool published;

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;

    title = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    description = TextEditingController(
      text: existing?['description']?.toString() ?? '',
    );
    content = TextEditingController(
      text: existing?['content']?.toString() ?? '',
    );

    published = existing?['published'] == true;
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    content.dispose();
    super.dispose();
  }

  InputDecoration _fieldDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      alignLabelWithHint: true,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 20,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    final screenWidth = MediaQuery.of(context).size.width;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 24,
      ),
      titlePadding: const EdgeInsets.fromLTRB(28, 28, 28, 12),
      contentPadding: const EdgeInsets.fromLTRB(28, 12, 28, 8),
      actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      title: Text(
        existing == null
            ? 'Add learning material'
            : 'Edit learning material',
      ),
      content: SizedBox(
        width: screenWidth > 600 ? 520 : screenWidth,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: title,
                  decoration: _fieldDecoration(
                    'Title',
                    'Enter the learning material title',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (v) =>
                      v == null || v.trim().isEmpty
                          ? 'Title is required'
                          : null,
                ),

                const SizedBox(height: 22),

                TextFormField(
                  controller: description,
                  decoration: _fieldDecoration(
                    'Description',
                    'Write a short introduction or summary',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 3,
                  maxLines: 4,
                ),

                const SizedBox(height: 22),

                TextFormField(
                  controller: content,
                  decoration: _fieldDecoration(
                    'Learning content',
                    'Write the complete learning material here...',
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 8,
                  maxLines: 14,
                  validator: (v) =>
                      v == null || v.trim().isEmpty
                          ? 'Content is required'
                          : null,
                ),

                const SizedBox(height: 20),

                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CheckboxListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    title: const Text(
                      'Published',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Visible to ordinary users',
                    ),
                    value: published,
                    onChanged: (v) {
                      setState(() => published = v ?? false);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;

            Navigator.pop(context, {
              if (existing?['id'] != null) 'id': existing!['id'],
              'title': title.text.trim(),
              'description': description.text.trim(),
              'content': content.text.trim(),
              'published': published,
            });
          },
          icon: const Icon(Icons.save_outlined),
          label: const Text('Save'),
        ),
      ],
    );
  }
}