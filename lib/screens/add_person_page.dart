import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';

import '../models/person.dart';
import '../services/notification_service.dart';
import '../services/person_store.dart';
import '../services/widget_service.dart';
import '../utils/app_localizations.dart';
import '../utils/occasion_utils.dart';
import '../utils/relationship_utils.dart';
import 'people_list_page.dart';
import 'settings_page.dart';

class AddPersonPage extends StatefulWidget {
  const AddPersonPage({super.key, this.person});

  final Person? person;

  bool get isEditing => person != null;

  @override
  State<AddPersonPage> createState() => _AddPersonPageState();
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.t});
  final AppLocalizations t;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.15),
            scheme.secondary.withValues(alpha: 0.12),
            scheme.tertiaryContainer.withValues(alpha: 0.18),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.auto_awesome, color: scheme.onPrimary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.newPersonHeader,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  t.newPersonSubtitle,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 18, color: scheme.primary),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AddPersonPageState extends State<AddPersonPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneDigitsController = TextEditingController();

  DateTime? _birthday;
  String _occasion = OccasionUtils.birthday;
  String _relationship = RelationshipUtils.friend;
  bool _actionCall = true;
  bool _actionMessage = true;
  bool _remindDayBefore = true;
  bool _remindHourBefore = true;
  String _customMessage = '';

  final _baseRelationships = RelationshipUtils.baseKeys;
  final _baseOccasions = OccasionUtils.baseKeys;

  @override
  void initState() {
    super.initState();
    final person = widget.person;
    if (person != null) {
      _nameController.text = person.name;
      _phoneDigitsController.text = _normalizeToDigits(person.phone);
      _birthday = person.birthday;
      _occasion = person.occasion;
      _relationship = RelationshipUtils.normalize(person.relationship);
      _actionCall = person.actionCall;
      _actionMessage = person.actionMessage;
      _remindDayBefore = person.remindDayBefore;
      _remindHourBefore = person.remindHourBefore;
      _customMessage = person.customMessage ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneDigitsController.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final initial = _birthday ?? DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null) {
      setState(() {
        _birthday = picked;
      });
    }
  }

  Future<void> _savePerson() async {
    final t = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_birthday == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.birthdayRequired)),
      );
      return;
    }

    final existing = widget.person;
    final phoneDigits = _phoneDigitsController.text.trim();
    if (phoneDigits.length != 8) {
      _showSnackBar(t.phoneFormatError);
      return;
    }
    final person = Person(
      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch,
      name: _nameController.text.trim(),
      phone: '+993$phoneDigits',
      birthday: _birthday!,
      occasion: _occasion,
      relationship: _relationship,
      actionCall: _actionCall,
      actionMessage: _actionMessage,
      remindDayBefore: _remindDayBefore,
      remindHourBefore: _remindHourBefore,
      customMessage: _customMessage.isEmpty ? null : _customMessage,
      createdAt: existing?.createdAt,
    );

    try {
      await PersonStore.ensureOpen();
      await PersonStore.upsert(person);
      await WidgetService.updateUpcomingWidget();
    } catch (error, stackTrace) {
      debugPrint('Save person failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      final errorText =
          widget.isEditing ? t.saveUpdatedReminderFail : t.saveCreatedReminderFail;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorText)),
      );
      return;
    }

    var reminderScheduled = true;
    try {
      await NotificationService.instance.scheduleForPerson(person);
    } catch (error, stackTrace) {
      reminderScheduled = false;
      debugPrint('Schedule reminder failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    if (!mounted) return;
    final message = reminderScheduled
        ? (widget.isEditing
            ? t.saveUpdatedWithReminders
            : t.saveCreatedWithReminders)
        : (widget.isEditing
            ? t.saveUpdatedReminderFail
            : t.saveCreatedReminderFail);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );

    if (widget.isEditing) {
      Navigator.of(context).pop();
      return;
    }

    setState(() {
      _nameController.clear();
      _phoneDigitsController.clear();
      _birthday = null;
      _occasion = OccasionUtils.birthday;
      _relationship = RelationshipUtils.friend;
      _actionCall = true;
      _actionMessage = true;
      _remindDayBefore = true;
      _remindHourBefore = true;
    });
  }

  Future<void> _pickFromContacts() async {
    final t = AppLocalizations.of(context);
    if (!_contactsSupported) {
      _showSnackBar(t.contactsNotSupported);
      return;
    }

    final status =
        await FlutterContacts.permissions.request(PermissionType.read);
    if (status != PermissionStatus.granted) {
      _showSnackBar(t.contactsPermissionDenied);
      return;
    }

    final pickedId = await FlutterContacts.native.showPicker();
    if (pickedId == null) return;

    final contact = await FlutterContacts.get(
      pickedId,
      properties: {ContactProperty.name, ContactProperty.phone},
    );
    if (contact == null) {
      _showSnackBar(t.contactNotFound);
      return;
    }

    final name = _contactDisplayName(contact);
    final phone = contact.phones.isNotEmpty ? contact.phones.first.number : '';
    if (name.isEmpty && phone.isEmpty) {
      _showSnackBar(t.contactMissingData);
      return;
    }

    setState(() {
      if (name.isNotEmpty) {
        _nameController.text = name;
      }
      if (phone.isNotEmpty) {
        _phoneDigitsController.text = _normalizeToDigits(phone);
      }
    });
  }

  String _contactDisplayName(Contact contact) {
    final displayName = (contact.displayName ?? '').trim();
    if (displayName.isNotEmpty) return displayName;

    final name = contact.name;
    if (name == null) return '';

    final parts = <String?>[
      name.prefix,
      name.first,
      name.middle,
      name.last,
      name.suffix,
    ];
    final filtered =
        parts.where((part) => part != null && part.trim().isNotEmpty).cast<String>();
    return filtered.join(' ').trim();
  }

  /// Only keep digits and clip to the last 8 digits for TM format.
  String _normalizeToDigits(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length >= 8) {
      return digits.substring(digits.length - 8);
    }
    return digits;
  }

  bool get _contactsSupported {
    if (kIsWeb) return false;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return true;
      case TargetPlatform.fuchsia:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
        return false;
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final dateLocale = DateFormat.localeExists(locale.toLanguageTag())
        ? locale.toLanguageTag()
        : 'en';
    final birthdayText = _birthday == null
        ? t.pickBirthdayHint
        : DateFormat.yMMMMd(dateLocale).format(_birthday!);
    final relationships = _buildRelationshipOptions();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? t.editPersonTitle : t.addPersonTitle),
        actions: [
          IconButton(
            tooltip: t.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsPage()),
              );
            },
          ),
          IconButton(
            tooltip: t.peopleListTooltip,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PeopleListPage()),
              );
            },
            icon: const Icon(Icons.list_alt),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeroCard(t: t),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: _pickFromContacts,
                  icon: const Icon(Icons.contacts),
                  label: Text(t.pickFromContacts),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 20),
                _SectionLabel(icon: Icons.badge, label: t.personDetails),
                Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: t.name,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return t.nameRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneDigitsController,
                          decoration: InputDecoration(
                            labelText: t.phone,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.phone_outlined),
                            prefixText: '+993 ',
                            counterText: '',
                          ),
                          keyboardType: TextInputType.number,
                          maxLength: 8,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(8),
                          ],
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return t.phoneRequired;
                            }
                            if (value.trim().length != 8) {
                              return t.phoneFormatError;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: _pickBirthday,
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: t.birthday,
                              border: const OutlineInputBorder(),
                              prefixIcon: const Icon(Icons.calendar_month),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(birthdayText),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _occasion,
                          decoration: InputDecoration(
                            labelText: t.occasion,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.cake_outlined),
                          ),
                          items: _buildOccasionOptions()
                              .map(
                                (o) => DropdownMenuItem(
                                  value: o,
                                  child: Text(OccasionUtils.label(o, t)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _occasion = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _relationship,
                          decoration: InputDecoration(
                            labelText: t.relationship,
                            border: const OutlineInputBorder(),
                            prefixIcon: const Icon(Icons.group_outlined),
                          ),
                          items: relationships
                              .map(
                                (rel) => DropdownMenuItem(
                                  value: rel,
                                  child: Text(
                                    RelationshipUtils.label(rel, t),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _relationship = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _SectionLabel(icon: Icons.event_available, label: t.actionsOnBirthday),
                Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        CheckboxListTile(
                          value: _actionCall,
                          title: Text(t.actionCall),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _actionCall = value;
                            });
                          },
                        ),
                        CheckboxListTile(
                          value: _actionMessage,
                          title: Text(t.actionMessage),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _actionMessage = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _SectionLabel(icon: Icons.notifications_active, label: t.reminders),
                Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.customMessageLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.customMessageHelper,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          initialValue: _customMessage,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText: t.customMessageHint,
                            border: const OutlineInputBorder(),
                            suffixIcon: _customMessage.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.clear),
                                    tooltip: t.clear,
                                    onPressed: () {
                                      setState(() {
                                        _customMessage = '';
                                      });
                                    },
                                  ),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _customMessage = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        CheckboxListTile(
                          value: _remindDayBefore,
                          title: Text(t.remindDayBefore),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _remindDayBefore = value;
                            });
                          },
                        ),
                        CheckboxListTile(
                          value: _remindHourBefore,
                          title: Text(t.remindHourBefore),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() {
                              _remindHourBefore = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _savePerson,
                  icon: Icon(
                    widget.isEditing
                        ? Icons.check_circle_outline
                        : Icons.save_outlined,
                  ),
                  label: Text(
                    widget.isEditing ? t.saveChanges : t.savePerson,
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<String> _buildRelationshipOptions() {
    final options = List<String>.from(_baseRelationships);
    if (!options.contains(_relationship)) {
      options.add(_relationship);
    }
    return options;
  }

  List<String> _buildOccasionOptions() {
    final options = List<String>.from(_baseOccasions);
    if (!options.contains(_occasion)) {
      options.add(_occasion);
    }
    return options;
  }
}
