import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../viewmodels/app_viewmodel.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key});
  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _key;
  late final TextEditingController _model;
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppViewModel>();
    _key = TextEditingController(text: app.userKey);
    _model = TextEditingController(text: app.model);
  }

  @override
  void dispose() {
    _key.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final lang = app.lang;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('settings', lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _key,
            obscureText: _hide,
            decoration: InputDecoration(
              labelText: S.t('api_key', lang),
              helperText: S.t('api_hint', lang),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _model,
            decoration: InputDecoration(
              labelText: S.t('model', lang),
              border: const OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S.t('auto_speak', lang)),
            value: app.autoSpeak,
            onChanged: (v) => app.updateSettings(autoSpeak: v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () {
              app.updateSettings(key: _key.text.trim(), model: _model.text.trim());
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(S.t('saved', lang))));
            },
            child: Text(S.t('save', lang)),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: Text(S.t('reset', lang)),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  title: Text(S.t('reset_confirm', lang)),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d, false), child: Text(S.t('no', lang))),
                    TextButton(onPressed: () => Navigator.pop(d, true), child: Text(S.t('yes', lang))),
                  ],
                ),
              );
              if (ok == true) await app.resetProgress();
            },
          ),
        ],
      ),
    );
  }
}
