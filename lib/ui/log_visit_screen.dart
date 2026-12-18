import 'package:flutter/material.dart';

import '../models/visit.dart';
import '../state/visit_controller.dart';

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key, required this.controller});

  final VisitController controller;

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopName = TextEditingController();
  final _note = TextEditingController();
  VisitOutcome _outcome = VisitOutcome.followUp;
  bool _saving = false;

  @override
  void dispose() {
    _shopName.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    // Returns as soon as the visit is on the phone; syncing happens after.
    await widget.controller.addVisit(
      shopName: _shopName.text,
      outcome: _outcome,
      note: _note.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log a visit')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _shopName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Shop name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Enter the shop name'
                  : null,
            ),
            const SizedBox(height: 24),
            Text('Outcome', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final outcome in VisitOutcome.values)
                  ChoiceChip(
                    label: Text(outcome.label),
                    selected: _outcome == outcome,
                    onSelected: (_) => setState(() => _outcome = outcome),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _note,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Save visit'),
            ),
          ],
        ),
      ),
    );
  }
}
