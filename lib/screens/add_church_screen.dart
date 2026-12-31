import 'package:material_ui/material_ui.dart';

import '../models/match_profile.dart';
import '../repositories/doctrine_repository.dart';

class AddChurchScreen extends StatefulWidget {
  const AddChurchScreen({
    super.key,
    required this.repository,
    this.existingChurches = const [],
  });

  final DoctrineRepository repository;
  final List<MatchProfile> existingChurches;

  @override
  State<AddChurchScreen> createState() => _AddChurchScreenState();
}

class _AddChurchScreenState extends State<AddChurchScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _bioController = TextEditingController();

  bool _affiliateCreator = true;
  bool _isSubmitting = false;
  List<MatchProfile> _similarChurches = const [];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_checkForSimilarChurches);
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_checkForSimilarChurches)
      ..dispose();
    _subtitleController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _checkForSimilarChurches() {
    final query = _nameController.text.trim().toLowerCase();
    if (query.length < 3) {
      if (_similarChurches.isNotEmpty) {
        setState(() => _similarChurches = const []);
      }
      return;
    }

    final matches = widget.existingChurches
        .where((c) => c.name.toLowerCase().contains(query))
        .take(3)
        .toList();
    setState(() => _similarChurches = matches);
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final created = await widget.repository.createChurch(
        name: _nameController.text.trim(),
        subtitle: _subtitleController.text.trim(),
        bio: _bioController.text.trim(),
        affiliateCreator: _affiliateCreator,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _affiliateCreator
                ? 'Added "${created.name}" and affiliated your profile with it!'
                : 'Added "${created.name}" to the church directory!',
          ),
        ),
      );
      Navigator.pop(context, created);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not add the church right now. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add a Church'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Add a Local Church',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'New churches start as Unverified, automatically become Community Verified once 3+ members affiliate, and can later be Claimed by church staff.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Church Name',
                        hintText: 'e.g. Trinity Bible Church',
                        prefixIcon: Icon(Icons.church_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Please enter the church name (at least 3 characters).';
                        }
                        return null;
                      },
                    ),
                    if (_similarChurches.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Card(
                        elevation: 0,
                        color: theme.colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Similar churches already listed:',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSecondaryContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              for (final church in _similarChurches)
                                Text(
                                  '• ${church.name} (${church.subtitle})',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSecondaryContainer,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _subtitleController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Location & Tradition',
                        hintText: 'e.g. Austin, TX · Reformed Baptist',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a city/state (and optional tradition).';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _bioController,
                      maxLines: 3,
                      minLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Short Description (optional)',
                        hintText:
                            'e.g. Neighborhood church focused on Scripture, prayer, and community.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _affiliateCreator,
                      onChanged: _isSubmitting
                          ? null
                          : (value) {
                              setState(() {
                                _affiliateCreator = value ?? true;
                              });
                            },
                      title: const Text('Affiliate my profile with this church'),
                      subtitle: const Text(
                        'Your answered questions will immediately contribute to this church\'s compiled member score.',
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      icon: const Icon(Icons.add_business_outlined),
                      label: Text(_isSubmitting ? 'Adding...' : 'Add Church'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
