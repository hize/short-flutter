// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navigationDiscover => 'Discover';

  @override
  String get navigationRecommend => 'Recommend';

  @override
  String get navigationProfile => 'Profile';

  @override
  String get navigationBack => 'Back';

  @override
  String get catalogMoreFailed => 'Could not load more stories. Try again.';

  @override
  String get catalogLoadFailed =>
      'Could not load stories. Check your connection and try again.';

  @override
  String get catalogEmpty => 'No stories available right now.';

  @override
  String get catalogRetry => 'Try again';

  @override
  String get catalogSearchMore => 'Search more stories';

  @override
  String get catalogLoadMore => 'Load more';

  @override
  String libraryEpisodeSelected(int episode) {
    return 'Episode $episode selected';
  }

  @override
  String get libraryEpisodeUnlocked => 'Episode unlocked';

  @override
  String get libraryRemovedFromList => 'Removed from My list';

  @override
  String get libraryAddedToList => 'Added to My list';

  @override
  String get libraryPlaybackPreview => 'Playback preview';

  @override
  String get searchButton => 'Search';

  @override
  String get discoverContinueWatching => 'Continue watching';

  @override
  String get discoverViewAll => 'VIEW ALL';

  @override
  String get discoverFindYourMood => 'Find your mood';

  @override
  String get discoverMadeForYou => 'MADE FOR YOU';

  @override
  String get discoverAllGenres => 'All';

  @override
  String get discoverStoriesForYou => 'Stories for you';

  @override
  String discoverGenreStories(String genre) {
    return '$genre stories';
  }

  @override
  String get discoverCuratedDaily => 'CURATED DAILY';

  @override
  String get discoverEditorsPick => 'EDITOR\'S PICK';

  @override
  String discoverShortEpisodeCount(String genre, int count) {
    return '$genre · $count short episodes';
  }

  @override
  String get discoverStartWatching => 'Start watching';

  @override
  String get discoverTopPick => 'TOP PICK';

  @override
  String discoverEpisodeBadge(int count) {
    return '$count EP';
  }

  @override
  String discoverEpisodeCount(String genre, int count) {
    return '$genre · $count episodes';
  }

  @override
  String get discoverTapToWatch => 'Tap to start watching';

  @override
  String discoverResumeEpisode(int episode) {
    return 'Resume episode $episode';
  }

  @override
  String get searchTitle => 'Discover stories';

  @override
  String get searchTitleOrGenre => 'Search titles or genres';

  @override
  String get searchClear => 'Clear search';

  @override
  String get searchExplore => 'Explore';

  @override
  String get searchResults => 'Search results';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '$count result',
    );
    return '$_temp0';
  }

  @override
  String get searchNoResults => 'No stories found. Try another search.';

  @override
  String get playerFallbackDescription =>
      'One unexpected moment changes everything. Discover the story, one episode at a time.';

  @override
  String get playerPausePreview => 'Pause preview';

  @override
  String get playerPlayPreview => 'Play preview';

  @override
  String get playerPause => 'Pause';

  @override
  String get playerPlay => 'Play';

  @override
  String get playerRetryPlayback => 'Retry playback';

  @override
  String get playerLoadingEpisode => 'Loading episode…';

  @override
  String get playerBack => 'Back';

  @override
  String get playerNowPlaying => 'NOW PLAYING';

  @override
  String get playerEpisodes => 'Episodes';

  @override
  String get playerPreviewProgress => 'Preview progress';

  @override
  String get playerPlaybackProgress => 'Playback progress';

  @override
  String playerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get playerMyList => 'My list';

  @override
  String get playerNext => 'Next';

  @override
  String get playerAllEpisodes => 'All episodes';

  @override
  String playerEpisodeBadge(String number) {
    return 'EPISODE $number';
  }

  @override
  String get playerYourStory => 'YOUR STORY';

  @override
  String playerEpisodeSummary(String title, int count) {
    return '$title · $count episodes';
  }

  @override
  String playerCurrentEpisode(int episode) {
    return 'Current episode $episode';
  }

  @override
  String playerEpisodeCell(int episode) {
    return 'Episode $episode';
  }

  @override
  String playerLockedEpisodeCell(int episode) {
    return 'Episode $episode, locked';
  }

  @override
  String playerFreeEpisodes(int freeEpisodes, int firstAdEpisode) {
    return 'Episodes 1–$freeEpisodes are free. Watch an ad to unlock each episode from $firstAdEpisode onward.';
  }

  @override
  String get playerClose => 'Close';

  @override
  String playerUnlockEpisode(String number) {
    return 'Unlock episode $number';
  }

  @override
  String get playerUnlockDescription =>
      'Watch a short ad to unlock this episode and continue the story.';

  @override
  String get playerPreparingAd => 'Preparing ad…';

  @override
  String get playerWatchAdToUnlock => 'Watch ad to unlock';

  @override
  String get playerAdUnavailable =>
      'Ad unavailable or closed before completion. Try again.';

  @override
  String get profileSpace => 'YOUR SPACE';

  @override
  String get profileTitle => 'Make it yours.';

  @override
  String get profilePlusKicker => 'SHORTFLICK PLUS';

  @override
  String get profilePlusTitle => 'More stories. Less waiting.';

  @override
  String get profilePlusBody =>
      'Explore membership benefits and keep the stories going.';

  @override
  String get profileExplorePlus => 'Explore Plus';

  @override
  String get profileWatchHistory => 'Watch history';

  @override
  String get profileMyList => 'My list';

  @override
  String get profileDarkAppearance => 'Dark appearance';

  @override
  String get profileOn => 'On';

  @override
  String get profileOff => 'Off';

  @override
  String get profileLanguage => 'Language';

  @override
  String get profileRewards => 'Rewards';

  @override
  String get webPageLoadFailed =>
      'Could not load the page. Check your connection and try again.';

  @override
  String get profileClearCache => 'Clear cache';

  @override
  String get profileCacheSize => '24 MB';

  @override
  String get profileCacheCleared => 'Cache cleared · preview';

  @override
  String get profileHelpFeedback => 'Help & feedback';

  @override
  String get profileAbout => 'About';

  @override
  String get profilePlusName => 'ShortFlick Plus';

  @override
  String get profileHeading => 'Profile';

  @override
  String get profileAboutTitle => 'Stories worth a moment.';

  @override
  String get profileAboutBody => 'Short dramas for wherever life takes you.';

  @override
  String get profilePrivacyPolicy => 'Privacy policy';

  @override
  String get profilePrivacyPreview => 'Privacy policy · preview';

  @override
  String get profileTerms => 'Terms of service';

  @override
  String get profileTermsPreview => 'Terms of service · preview';

  @override
  String get profileVersion => 'Version';

  @override
  String get profilePrototype => 'Prototype';

  @override
  String get profileHistoryIntro => 'Pick up right where you left off.';

  @override
  String get profileListIntro => 'Your favorite stories, all in one place.';

  @override
  String get profileHistoryEmpty =>
      'Your watch history is empty. Start a story to see it here.';

  @override
  String get profileListEmpty =>
      'Your list is empty. Save a story while watching to find it here.';

  @override
  String get profilePlanKicker => 'MAKE EVERY MOMENT COUNT';

  @override
  String get profilePlanTitle => 'Your next favorite story awaits.';

  @override
  String get profilePlanBody =>
      'Enjoy more episodes and uninterrupted moments.';

  @override
  String get profileChoosePlan => 'Choose your plan';

  @override
  String get profileWeekly => 'Weekly';

  @override
  String get profileWeeklyDesc => 'Flexible access';

  @override
  String get profileWeeklyPrice => '\$4.99 / week';

  @override
  String get profileMonthly => 'Monthly';

  @override
  String get profileMonthlyDesc => 'More stories, more value';

  @override
  String get profileMonthlyPrice => '\$12.99 / month';

  @override
  String profileContinuePlan(String plan) {
    return 'Continue · $plan';
  }

  @override
  String get profileSubscriptionPreview =>
      'Subscription preview · no purchase made';

  @override
  String get profilePlanDisclaimer =>
      'Example prices and plans for prototype purposes only. No payment is made.';

  @override
  String get profileFeedbackGeneral => 'General feedback';

  @override
  String get profileFeedbackPlayback => 'Playback issue';

  @override
  String get profileFeedbackBilling => 'Subscription & billing';

  @override
  String get profileFeedbackOther => 'Other';

  @override
  String get profileFeedbackToast => 'Preview only · feedback not sent';

  @override
  String get profileFeedbackTitle => 'We’re listening.';

  @override
  String get profileFeedbackIntro => 'Tell us what we can do better.';

  @override
  String get profileFeedbackTopic => 'Topic';

  @override
  String get profileFeedbackBody => 'Your feedback';

  @override
  String get profileFeedbackHint => 'Share your thoughts';

  @override
  String get profileFeedbackRequired => 'Enter your feedback.';

  @override
  String get profileFeedbackEmail => 'Email (optional)';

  @override
  String get profileFeedbackEmailHint => 'For a reply';

  @override
  String get profileFeedbackEmailInvalid => 'Enter a valid email.';

  @override
  String get profileFeedbackSubmit => 'Submit feedback';

  @override
  String get profileFeedbackDisclaimer =>
      'Preview only. Feedback is not sent or saved.';
}
