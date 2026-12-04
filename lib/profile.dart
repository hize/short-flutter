// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'app_cache.dart';
import 'app_language.dart';
import 'app_version.dart';
import 'design.dart';
import 'discover.dart';
import 'l10n/app_localizations.dart';
import 'legal_web_page.dart';
import 'library.dart';
import 'reporting.dart';
import 'story.dart';

const plusEnabled = bool.fromEnvironment(
  'STORYFRAME_ENABLE_PLUS',
  defaultValue: false,
);

enum ProfilePage { history, saved, plus, language, feedback, about }

final _appCache = AppCache();

class Profile extends StatefulWidget {
  const Profile({super.key, required this.library, required this.onPage});
  final Library library;
  final ValueChanged<ProfilePage> onPage;

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  late Future<int?> _cacheSize = _readCacheSize();
  bool _clearing = false;

  static Future<int?> _readCacheSize() async {
    try {
      return await _appCache.size();
    } on Exception {
      return null;
    }
  }

  Future<void> _clearCache() async {
    if (_clearing) return;
    setState(() => _clearing = true);

    var cleared = false;
    try {
      await _appCache.clear();
      cleared = true;
    } on Exception {
      // Refresh the measured size even if only some entries were removed.
    }
    if (!mounted) return;

    setState(() {
      _cacheSize = _readCacheSize();
      _clearing = false;
    });
    final strings = AppLocalizations.of(context);
    widget.library.toast(
      cleared ? strings.profileCacheCleared : strings.profileCacheClearFailed,
    );
  }

  static String _formatCacheSize(int bytes, String locale) {
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var unit = 0;
    while (size >= 1024 && unit < units.length - 1) {
      size /= 1024;
      unit++;
    }
    final format = NumberFormat.decimalPattern(locale)
      ..maximumFractionDigits = 1;
    return '${format.format(size)} ${units[unit]}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final library = widget.library;
    final onPage = widget.onPage;
    return PageBody(
      storageKey: 'profile',
      topPadding: 28,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Kicker(strings.profileSpace),
                  const SizedBox(height: 6),
                  Text(strings.profileTitle, style: heading(27)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            CircleAvatar(
              radius: 19,
              backgroundColor: Palette(context).control,
              foregroundColor: Palette(context).text,
              child: const Icon(Icons.auto_awesome, size: 17),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (plusEnabled) ...[
          _Panel(
            kicker: strings.profilePlusKicker,
            title: strings.profilePlusTitle,
            body: strings.profilePlusBody,
            action: PrimaryButton(
              strings.profileExplorePlus,
              () => onPage(ProfilePage.plus),
            ),
          ),
          const SizedBox(height: 15),
        ],
        _Group([
          _Row(
            strings.profileWatchHistory,
            icon: Icons.history_rounded,
            onTap: () => onPage(ProfilePage.history),
          ),
          _Row(
            strings.profileMyList,
            icon: Icons.favorite_border_rounded,
            onTap: () => onPage(ProfilePage.saved),
          ),
        ]),
        const SizedBox(height: 15),
        _Group([
          _Row(
            strings.profileLanguage,
            icon: Icons.language_rounded,
            value: library.language.nativeName,
            onTap: () => onPage(ProfilePage.language),
          ),
          _Row(
            strings.profileDarkAppearance,
            icon: Icons.brightness_6_outlined,
            value: library.dark ? strings.profileOn : strings.profileOff,
            onTap: library.toggleTheme,
          ),
          FutureBuilder<int?>(
            future: _cacheSize,
            builder: (context, snapshot) {
              final size = snapshot.connectionState == ConnectionState.done
                  ? snapshot.data
                  : null;
              return _Row(
                strings.profileClearCache,
                icon: Icons.blur_circular,
                value: _clearing
                    ? strings.profileCacheClearing
                    : size == null
                    ? '—'
                    : _formatCacheSize(size, strings.localeName),
                onTap: _clearCache,
                enabled: !_clearing,
              );
            },
          ),
          _Row(
            strings.profileHelpFeedback,
            icon: Icons.edit_outlined,
            onTap: () => onPage(ProfilePage.feedback),
          ),
          _Row(
            strings.profileAbout,
            icon: Icons.info_outline_rounded,
            onTap: () => onPage(ProfilePage.about),
          ),
        ]),
      ],
    );
  }
}

class ProfileDetail extends StatelessWidget {
  const ProfileDetail({
    super.key,
    required this.page,
    required this.library,
    required this.onStory,
    required this.onBack,
    this.reporting,
  });

  final ProfilePage page;
  final Library library;
  final ValueChanged<Story> onStory;
  final VoidCallback onBack;
  final AppReporting? reporting;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final title = switch (page) {
      ProfilePage.history => strings.profileWatchHistory,
      ProfilePage.saved => strings.profileMyList,
      ProfilePage.plus =>
        plusEnabled ? strings.profilePlusName : strings.profileHeading,
      ProfilePage.language => strings.profileLanguage,
      ProfilePage.feedback => strings.profileHelpFeedback,
      ProfilePage.about => strings.profileAbout,
    };
    final content = switch (page) {
      ProfilePage.history => _collection(strings, true),
      ProfilePage.saved => _collection(strings, false),
      ProfilePage.plus => [if (plusEnabled) _Plans(onToast: library.toast)],
      ProfilePage.language => [
        _Group([
          for (final language in AppLanguage.values)
            _Row(
              language.nativeName,
              selected: library.language == language,
              onTap: () => library.setLanguage(language),
            ),
        ]),
      ],
      ProfilePage.feedback => [
        _Feedback(onToast: library.toast, reporting: reporting),
      ],
      ProfilePage.about => [
        _Panel(
          title: strings.profileAboutTitle,
          body: strings.profileAboutBody,
          wordmark: true,
        ),
        const SizedBox(height: 15),
        _Group([
          _Row(
            strings.profilePrivacyPolicy,
            onTap: () => LegalDocument.privacy.open(context),
          ),
          _Row(
            strings.profileTerms,
            onTap: () => LegalDocument.terms.open(context),
          ),
          _Row(strings.profileVersion, value: '$appVersion ($appBuildNumber)'),
        ]),
      ],
    };
    return PageBody(
      storageKey: page.name,
      children: [TitleBar(title, onBack), ...content],
    );
  }

  List<Widget> _collection(AppLocalizations strings, bool history) {
    final ids = history ? library.history : library.saved;
    return [
      _Fine(history ? strings.profileHistoryIntro : strings.profileListIntro),
      const SizedBox(height: 12),
      if (ids.isEmpty)
        _Fine(history ? strings.profileHistoryEmpty : strings.profileListEmpty),
      for (final id in ids)
        if (library.storyFor(id) case final story?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: StoryTile(
              story,
              onTap: () => onStory(story),
              episode: history || library.episodeFor(id) > 1
                  ? library.episodeFor(id)
                  : null,
            ),
          ),
    ];
  }
}

class _Fine extends StatelessWidget {
  const _Fine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(fontSize: 11, color: Palette(context).muted, height: 1.5),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({
    this.kicker,
    required this.title,
    required this.body,
    this.action,
    this.wordmark = false,
  });
  final String? kicker;
  final String title;
  final String body;
  final Widget? action;
  final bool wordmark;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: night,
      borderRadius: BorderRadius.circular(17),
    ),
    padding: const EdgeInsets.all(20),
    width: double.infinity,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (wordmark) const Wordmark(onDark: true),
        if (kicker != null) Kicker(kicker!, color: lime),
        const SizedBox(height: 6),
        Text(title, style: heading(20).copyWith(color: Colors.white)),
        const SizedBox(height: 10),
        Text(
          body,
          style: const TextStyle(color: Color(0xffc2ccd1), fontSize: 12),
        ),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ],
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group(this.rows);
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: palette.line),
        borderRadius: BorderRadius.circular(15),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < rows.length; index++) ...[
            if (index != 0) Divider(height: 1, color: palette.line),
            rows[index],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(
    this.label, {
    this.icon,
    this.value,
    this.selected,
    this.onTap,
    this.enabled = true,
  });
  final String label;
  final IconData? icon;
  final String? value;
  final bool? selected;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    return Semantics(
      button: onTap != null,
      selected: selected,
      enabled: onTap == null ? null : enabled,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
          child: Row(
            spacing: 12,
            children: [
              if (icon != null)
                SizedBox(
                  width: 23,
                  child: Icon(icon, size: 18, color: palette.accent),
                ),
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 13)),
              ),
              if (value != null)
                Expanded(
                  child: Text(
                    value!,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                ),
              if (selected == true)
                Icon(Icons.check_rounded, size: 16, color: palette.accent)
              else if (selected == false)
                const SizedBox(width: 16)
              else if (onTap != null)
                Icon(Icons.chevron_right, size: 16, color: palette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _Plans extends StatefulWidget {
  const _Plans({required this.onToast});
  final ValueChanged<String> onToast;

  @override
  State<_Plans> createState() => _PlansState();
}

class _PlansState extends State<_Plans> {
  bool _monthly = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Panel(
          kicker: strings.profilePlanKicker,
          title: strings.profilePlanTitle,
          body: strings.profilePlanBody,
        ),
        SectionTitle(strings.profileChoosePlan),
        _plan(
          false,
          strings.profileWeekly,
          strings.profileWeeklyDesc,
          strings.profileWeeklyPrice,
        ),
        const SizedBox(height: 9),
        _plan(
          true,
          strings.profileMonthly,
          strings.profileMonthlyDesc,
          strings.profileMonthlyPrice,
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          strings.profileContinuePlan(
            _monthly ? strings.profileMonthly : strings.profileWeekly,
          ),
          () => widget.onToast(strings.profileSubscriptionPreview),
          wide: true,
        ),
        const SizedBox(height: 10),
        _Fine(strings.profilePlanDisclaimer),
      ],
    );
  }

  Widget _plan(bool monthly, String name, String description, String price) {
    final palette = Palette(context);
    final selected = _monthly == monthly;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? const Color(0xff879e36) : palette.line,
            width: selected ? 2 : 1,
          ),
        ),
        color: selected
            ? (palette.dark ? const Color(0xff293522) : const Color(0xfff7faec))
            : palette.surface,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _monthly = monthly),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(fontSize: 12, color: palette.muted),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: Text(
                    price,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatefulWidget {
  const _Feedback({required this.onToast, required this.reporting});
  final ValueChanged<String> onToast;
  final AppReporting? reporting;

  @override
  State<_Feedback> createState() => _FeedbackState();
}

enum _FeedbackTopic { general, playback, billing, other }

class _FeedbackState extends State<_Feedback> {
  final _form = GlobalKey<FormState>();
  final _content = TextEditingController();
  final _email = TextEditingController();
  static const _topics = [
    _FeedbackTopic.general,
    _FeedbackTopic.playback,
    if (plusEnabled) _FeedbackTopic.billing,
    _FeedbackTopic.other,
  ];
  _FeedbackTopic _topic = _topics.first;

  @override
  void dispose() {
    _content.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    final form = _form.currentState;
    if (form == null || !form.validate()) return;
    final strings = AppLocalizations.of(context);
    final accepted = widget.reporting?.submitFeedback(
      topic: _topic.name,
      content: _content.text,
      email: _email.text,
    );
    if (accepted != true) {
      widget.onToast(strings.profileFeedbackFailed);
      return;
    }

    FocusScope.of(context).unfocus();
    form.reset();
    _topic = _topics.first;
    _content.clear();
    _email.clear();
    widget.onToast(strings.profileFeedbackToast);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    String topicName(_FeedbackTopic topic) => switch (topic) {
      _FeedbackTopic.general => strings.profileFeedbackGeneral,
      _FeedbackTopic.playback => strings.profileFeedbackPlayback,
      _FeedbackTopic.billing => strings.profileFeedbackBilling,
      _FeedbackTopic.other => strings.profileFeedbackOther,
    };

    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.profileFeedbackTitle, style: heading(20)),
          const SizedBox(height: 8),
          _Fine(strings.profileFeedbackIntro),
          _FieldLabel(strings.profileFeedbackTopic),
          DropdownButtonFormField<_FeedbackTopic>(
            initialValue: _topics.first,
            isExpanded: true,
            dropdownColor: Palette(context).surface,
            items: [
              for (final topic in _topics)
                DropdownMenuItem(value: topic, child: Text(topicName(topic))),
            ],
            onChanged: (topic) => _topic = topic ?? _topics.first,
          ),
          _FieldLabel(strings.profileFeedbackBody),
          TextFormField(
            controller: _content,
            minLines: 4,
            maxLines: 6,
            decoration: InputDecoration(hintText: strings.profileFeedbackHint),
            validator: (value) => value == null || value.trim().isEmpty
                ? strings.profileFeedbackRequired
                : null,
          ),
          _FieldLabel(strings.profileFeedbackEmail),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: InputDecoration(
              hintText: strings.profileFeedbackEmailHint,
            ),
            validator: (value) =>
                value == null ||
                    value.trim().isEmpty ||
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
                ? null
                : strings.profileFeedbackEmailInvalid,
          ),
          const SizedBox(height: 20),
          PrimaryButton(strings.profileFeedbackSubmit, _submit, wide: true),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}
