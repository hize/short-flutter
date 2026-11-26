// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'design.dart';
import 'discover.dart';
import 'library.dart';
import 'story.dart';

const plusEnabled = bool.fromEnvironment(
  'STORYFRAME_ENABLE_PLUS',
  defaultValue: false,
);

enum ProfilePage { history, saved, plus, feedback, about }

class Profile extends StatelessWidget {
  const Profile({super.key, required this.library, required this.onPage});
  final Library library;
  final ValueChanged<ProfilePage> onPage;

  @override
  Widget build(BuildContext context) => PageBody(
    storageKey: 'profile',
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Kicker('YOUR SPACE'),
                const SizedBox(height: 6),
                Text('Make it yours.', style: heading(27)),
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
          kicker: 'SHORTFLICK PLUS',
          title: 'More stories. Less waiting.',
          body: 'Explore membership benefits and keep the stories going.',
          action: PrimaryButton('Explore Plus', () => onPage(ProfilePage.plus)),
        ),
        const SizedBox(height: 15),
      ],
      _Group([
        _Row(
          'Watch history',
          icon: Icons.history_rounded,
          onTap: () => onPage(ProfilePage.history),
        ),
        _Row(
          'My list',
          icon: Icons.favorite_border_rounded,
          onTap: () => onPage(ProfilePage.saved),
        ),
      ]),
      const SizedBox(height: 15),
      _Group([
        _Row(
          'Dark appearance',
          icon: Icons.brightness_6_outlined,
          value: library.dark ? 'On' : 'Off',
          onTap: library.toggleTheme,
        ),
        _Row(
          'Clear cache',
          icon: Icons.blur_circular,
          value: '24 MB',
          onTap: () => library.toast('Cache cleared · preview'),
        ),
        _Row(
          'Help & feedback',
          icon: Icons.edit_outlined,
          onTap: () => onPage(ProfilePage.feedback),
        ),
        _Row(
          'About',
          icon: Icons.info_outline_rounded,
          onTap: () => onPage(ProfilePage.about),
        ),
      ]),
    ],
  );
}

class ProfileDetail extends StatelessWidget {
  const ProfileDetail({
    super.key,
    required this.page,
    required this.library,
    required this.onStory,
    required this.onBack,
  });

  final ProfilePage page;
  final Library library;
  final ValueChanged<Story> onStory;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final title = switch (page) {
      ProfilePage.history => 'Watch history',
      ProfilePage.saved => 'My list',
      ProfilePage.plus => plusEnabled ? 'ShortFlick Plus' : 'Profile',
      ProfilePage.feedback => 'Help & feedback',
      ProfilePage.about => 'About',
    };
    final content = switch (page) {
      ProfilePage.history => _collection(true),
      ProfilePage.saved => _collection(false),
      ProfilePage.plus => [if (plusEnabled) _Plans(onToast: library.toast)],
      ProfilePage.feedback => [_Feedback(onToast: library.toast)],
      ProfilePage.about => [
        const _Panel(
          title: 'Stories worth a moment.',
          body: 'Short dramas for wherever life takes you.',
          wordmark: true,
        ),
        const SizedBox(height: 15),
        _Group([
          _Row(
            'Privacy policy',
            onTap: () => library.toast('Privacy policy · preview'),
          ),
          _Row(
            'Terms of service',
            onTap: () => library.toast('Terms of service · preview'),
          ),
          const _Row('Version', value: 'Prototype'),
        ]),
      ],
    };
    return PageBody(
      storageKey: page.name,
      children: [TitleBar(title, onBack), ...content],
    );
  }

  List<Widget> _collection(bool history) {
    final ids = history ? library.history : library.saved;
    return [
      _Fine(
        history
            ? 'Pick up right where you left off.'
            : 'Your favorite stories, all in one place.',
      ),
      const SizedBox(height: 12),
      if (ids.isEmpty)
        _Fine(
          history
              ? 'Your watch history is empty. Start a story to see it here.'
              : 'Your list is empty. Save a story while watching to find it here.',
        ),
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
  final List<_Row> rows;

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
  const _Row(this.label, {this.icon, this.value, this.onTap});
  final String label;
  final IconData? icon;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    return InkWell(
      onTap: onTap,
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
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
            if (value != null)
              Text(
                value!,
                style: TextStyle(fontSize: 12, color: palette.muted),
              ),
            if (onTap != null)
              Icon(Icons.chevron_right, size: 16, color: palette.muted),
          ],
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
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _Panel(
        kicker: 'MAKE EVERY MOMENT COUNT',
        title: 'Your next favorite story awaits.',
        body: 'Enjoy more episodes and uninterrupted moments.',
      ),
      const SectionTitle('Choose your plan'),
      _plan(false, 'Weekly', 'Flexible access', r'$4.99 / week'),
      const SizedBox(height: 9),
      _plan(true, 'Monthly', 'More stories, more value', r'$12.99 / month'),
      const SizedBox(height: 24),
      PrimaryButton(
        'Continue · ${_monthly ? 'Monthly' : 'Weekly'}',
        () => widget.onToast('Subscription preview · no purchase made'),
        wide: true,
      ),
      const SizedBox(height: 10),
      const _Fine(
        'Example prices and plans for prototype purposes only. No payment is made.',
      ),
    ],
  );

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
                Text(
                  price,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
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
  const _Feedback({required this.onToast});
  final ValueChanged<String> onToast;

  @override
  State<_Feedback> createState() => _FeedbackState();
}

class _FeedbackState extends State<_Feedback> {
  final _form = GlobalKey<FormState>();
  static const _topics = [
    'General feedback',
    'Playback issue',
    if (plusEnabled) 'Subscription & billing',
    'Other',
  ];

  void _submit() {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    widget.onToast('Preview only · feedback not sent');
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('We’re listening.', style: heading(20)),
        const SizedBox(height: 8),
        const _Fine('Tell us what we can do better.'),
        const _FieldLabel('Topic'),
        DropdownButtonFormField<String>(
          initialValue: _topics.first,
          isExpanded: true,
          dropdownColor: Palette(context).surface,
          items: [
            for (final topic in _topics)
              DropdownMenuItem(value: topic, child: Text(topic)),
          ],
          onChanged: (_) {},
        ),
        const _FieldLabel('Your feedback'),
        TextFormField(
          minLines: 4,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'Share your thoughts'),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Enter your feedback.'
              : null,
        ),
        const _FieldLabel('Email (optional)'),
        TextFormField(
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: const InputDecoration(hintText: 'For a reply'),
          validator: (value) =>
              value == null ||
                  value.trim().isEmpty ||
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
              ? null
              : 'Enter a valid email.',
        ),
        const SizedBox(height: 20),
        PrimaryButton('Submit feedback', _submit, wide: true),
        const SizedBox(height: 10),
        const _Fine('Preview only. Feedback is not sent or saved.'),
      ],
    ),
  );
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
