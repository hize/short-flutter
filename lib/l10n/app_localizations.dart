// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('pt'),
  ];

  /// No description provided for @navigationDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get navigationDiscover;

  /// No description provided for @navigationRecommend.
  ///
  /// In en, this message translates to:
  /// **'Recommend'**
  String get navigationRecommend;

  /// No description provided for @navigationProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navigationProfile;

  /// No description provided for @navigationBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get navigationBack;

  /// No description provided for @catalogMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load more stories. Try again.'**
  String get catalogMoreFailed;

  /// No description provided for @catalogLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load stories. Check your connection and try again.'**
  String get catalogLoadFailed;

  /// No description provided for @catalogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No stories available right now.'**
  String get catalogEmpty;

  /// No description provided for @catalogRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get catalogRetry;

  /// No description provided for @catalogSearchMore.
  ///
  /// In en, this message translates to:
  /// **'Search more stories'**
  String get catalogSearchMore;

  /// No description provided for @catalogLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get catalogLoadMore;

  /// No description provided for @libraryEpisodeSelected.
  ///
  /// In en, this message translates to:
  /// **'Episode {episode} selected'**
  String libraryEpisodeSelected(int episode);

  /// No description provided for @libraryEpisodeUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Episode unlocked'**
  String get libraryEpisodeUnlocked;

  /// No description provided for @libraryRemovedFromList.
  ///
  /// In en, this message translates to:
  /// **'Removed from My list'**
  String get libraryRemovedFromList;

  /// No description provided for @libraryAddedToList.
  ///
  /// In en, this message translates to:
  /// **'Added to My list'**
  String get libraryAddedToList;

  /// No description provided for @libraryPlaybackPreview.
  ///
  /// In en, this message translates to:
  /// **'Playback preview'**
  String get libraryPlaybackPreview;

  /// No description provided for @searchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchButton;

  /// No description provided for @discoverContinueWatching.
  ///
  /// In en, this message translates to:
  /// **'Continue watching'**
  String get discoverContinueWatching;

  /// No description provided for @discoverViewAll.
  ///
  /// In en, this message translates to:
  /// **'VIEW ALL'**
  String get discoverViewAll;

  /// No description provided for @discoverFindYourMood.
  ///
  /// In en, this message translates to:
  /// **'Find your mood'**
  String get discoverFindYourMood;

  /// No description provided for @discoverMadeForYou.
  ///
  /// In en, this message translates to:
  /// **'MADE FOR YOU'**
  String get discoverMadeForYou;

  /// No description provided for @discoverAllGenres.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get discoverAllGenres;

  /// No description provided for @discoverStoriesForYou.
  ///
  /// In en, this message translates to:
  /// **'Stories for you'**
  String get discoverStoriesForYou;

  /// No description provided for @discoverGenreStories.
  ///
  /// In en, this message translates to:
  /// **'{genre} stories'**
  String discoverGenreStories(String genre);

  /// No description provided for @discoverCuratedDaily.
  ///
  /// In en, this message translates to:
  /// **'CURATED DAILY'**
  String get discoverCuratedDaily;

  /// No description provided for @discoverEditorsPick.
  ///
  /// In en, this message translates to:
  /// **'EDITOR\'S PICK'**
  String get discoverEditorsPick;

  /// No description provided for @discoverShortEpisodeCount.
  ///
  /// In en, this message translates to:
  /// **'{genre} · {count} short episodes'**
  String discoverShortEpisodeCount(String genre, int count);

  /// No description provided for @discoverStartWatching.
  ///
  /// In en, this message translates to:
  /// **'Start watching'**
  String get discoverStartWatching;

  /// No description provided for @discoverTopPick.
  ///
  /// In en, this message translates to:
  /// **'TOP PICK'**
  String get discoverTopPick;

  /// No description provided for @discoverEpisodeBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} EP'**
  String discoverEpisodeBadge(int count);

  /// No description provided for @discoverEpisodeCount.
  ///
  /// In en, this message translates to:
  /// **'{genre} · {count} episodes'**
  String discoverEpisodeCount(String genre, int count);

  /// No description provided for @discoverTapToWatch.
  ///
  /// In en, this message translates to:
  /// **'Tap to start watching'**
  String get discoverTapToWatch;

  /// No description provided for @discoverResumeEpisode.
  ///
  /// In en, this message translates to:
  /// **'Resume episode {episode}'**
  String discoverResumeEpisode(int episode);

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Discover stories'**
  String get searchTitle;

  /// No description provided for @searchTitleOrGenre.
  ///
  /// In en, this message translates to:
  /// **'Search titles or genres'**
  String get searchTitleOrGenre;

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// No description provided for @searchExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get searchExplore;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'Search results'**
  String get searchResults;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} result} other{{count} results}}'**
  String searchResultCount(int count);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No stories found. Try another search.'**
  String get searchNoResults;

  /// No description provided for @playerFallbackDescription.
  ///
  /// In en, this message translates to:
  /// **'One unexpected moment changes everything. Discover the story, one episode at a time.'**
  String get playerFallbackDescription;

  /// No description provided for @playerPausePreview.
  ///
  /// In en, this message translates to:
  /// **'Pause preview'**
  String get playerPausePreview;

  /// No description provided for @playerPlayPreview.
  ///
  /// In en, this message translates to:
  /// **'Play preview'**
  String get playerPlayPreview;

  /// No description provided for @playerPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get playerPause;

  /// No description provided for @playerPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playerPlay;

  /// No description provided for @playerRetryPlayback.
  ///
  /// In en, this message translates to:
  /// **'Retry playback'**
  String get playerRetryPlayback;

  /// No description provided for @playerLoadingEpisode.
  ///
  /// In en, this message translates to:
  /// **'Loading episode…'**
  String get playerLoadingEpisode;

  /// No description provided for @playerBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get playerBack;

  /// No description provided for @playerNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'NOW PLAYING'**
  String get playerNowPlaying;

  /// No description provided for @playerEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes'**
  String get playerEpisodes;

  /// No description provided for @playerPreviewProgress.
  ///
  /// In en, this message translates to:
  /// **'Preview progress'**
  String get playerPreviewProgress;

  /// No description provided for @playerPlaybackProgress.
  ///
  /// In en, this message translates to:
  /// **'Playback progress'**
  String get playerPlaybackProgress;

  /// No description provided for @playerProgressPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String playerProgressPercent(int percent);

  /// No description provided for @playerMyList.
  ///
  /// In en, this message translates to:
  /// **'My list'**
  String get playerMyList;

  /// No description provided for @playerNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get playerNext;

  /// No description provided for @playerAllEpisodes.
  ///
  /// In en, this message translates to:
  /// **'All episodes'**
  String get playerAllEpisodes;

  /// No description provided for @playerEpisodeBadge.
  ///
  /// In en, this message translates to:
  /// **'EPISODE {number}'**
  String playerEpisodeBadge(String number);

  /// No description provided for @playerYourStory.
  ///
  /// In en, this message translates to:
  /// **'YOUR STORY'**
  String get playerYourStory;

  /// No description provided for @playerEpisodeSummary.
  ///
  /// In en, this message translates to:
  /// **'{title} · {count} episodes'**
  String playerEpisodeSummary(String title, int count);

  /// No description provided for @playerCurrentEpisode.
  ///
  /// In en, this message translates to:
  /// **'Current episode {episode}'**
  String playerCurrentEpisode(int episode);

  /// No description provided for @playerEpisodeCell.
  ///
  /// In en, this message translates to:
  /// **'Episode {episode}'**
  String playerEpisodeCell(int episode);

  /// No description provided for @playerLockedEpisodeCell.
  ///
  /// In en, this message translates to:
  /// **'Episode {episode}, locked'**
  String playerLockedEpisodeCell(int episode);

  /// No description provided for @playerFreeEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes 1–{freeEpisodes} are free. Watch an ad to unlock each episode from {firstAdEpisode} onward.'**
  String playerFreeEpisodes(int freeEpisodes, int firstAdEpisode);

  /// No description provided for @playerClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get playerClose;

  /// No description provided for @playerUnlockEpisode.
  ///
  /// In en, this message translates to:
  /// **'Unlock episode {number}'**
  String playerUnlockEpisode(String number);

  /// No description provided for @playerUnlockDescription.
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to unlock this episode and continue the story.'**
  String get playerUnlockDescription;

  /// No description provided for @playerPreparingAd.
  ///
  /// In en, this message translates to:
  /// **'Preparing ad…'**
  String get playerPreparingAd;

  /// No description provided for @playerWatchAdToUnlock.
  ///
  /// In en, this message translates to:
  /// **'Watch ad to unlock'**
  String get playerWatchAdToUnlock;

  /// No description provided for @playerAdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Ad unavailable or closed before completion. Try again.'**
  String get playerAdUnavailable;

  /// No description provided for @profileSpace.
  ///
  /// In en, this message translates to:
  /// **'YOUR SPACE'**
  String get profileSpace;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Make it yours.'**
  String get profileTitle;

  /// No description provided for @profilePlusKicker.
  ///
  /// In en, this message translates to:
  /// **'SHORTFLICK PLUS'**
  String get profilePlusKicker;

  /// No description provided for @profilePlusTitle.
  ///
  /// In en, this message translates to:
  /// **'More stories. Less waiting.'**
  String get profilePlusTitle;

  /// No description provided for @profilePlusBody.
  ///
  /// In en, this message translates to:
  /// **'Explore membership benefits and keep the stories going.'**
  String get profilePlusBody;

  /// No description provided for @profileExplorePlus.
  ///
  /// In en, this message translates to:
  /// **'Explore Plus'**
  String get profileExplorePlus;

  /// No description provided for @profileWatchHistory.
  ///
  /// In en, this message translates to:
  /// **'Watch history'**
  String get profileWatchHistory;

  /// No description provided for @profileMyList.
  ///
  /// In en, this message translates to:
  /// **'My list'**
  String get profileMyList;

  /// No description provided for @profileDarkAppearance.
  ///
  /// In en, this message translates to:
  /// **'Dark appearance'**
  String get profileDarkAppearance;

  /// No description provided for @profileOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get profileOn;

  /// No description provided for @profileOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get profileOff;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileLanguage;

  /// No description provided for @profileRewards.
  ///
  /// In en, this message translates to:
  /// **'Rewards'**
  String get profileRewards;

  /// No description provided for @webPageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the page. Check your connection and try again.'**
  String get webPageLoadFailed;

  /// No description provided for @profileClearCache.
  ///
  /// In en, this message translates to:
  /// **'Clear cache'**
  String get profileClearCache;

  /// No description provided for @profileCacheSize.
  ///
  /// In en, this message translates to:
  /// **'24 MB'**
  String get profileCacheSize;

  /// No description provided for @profileCacheCleared.
  ///
  /// In en, this message translates to:
  /// **'Cache cleared · preview'**
  String get profileCacheCleared;

  /// No description provided for @profileHelpFeedback.
  ///
  /// In en, this message translates to:
  /// **'Help & feedback'**
  String get profileHelpFeedback;

  /// No description provided for @profileAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get profileAbout;

  /// No description provided for @profilePlusName.
  ///
  /// In en, this message translates to:
  /// **'ShortFlick Plus'**
  String get profilePlusName;

  /// No description provided for @profileHeading.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileHeading;

  /// No description provided for @profileAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'Stories worth a moment.'**
  String get profileAboutTitle;

  /// No description provided for @profileAboutBody.
  ///
  /// In en, this message translates to:
  /// **'Short dramas for wherever life takes you.'**
  String get profileAboutBody;

  /// No description provided for @profilePrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get profilePrivacyPolicy;

  /// No description provided for @profilePrivacyPreview.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy · preview'**
  String get profilePrivacyPreview;

  /// No description provided for @profileTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get profileTerms;

  /// No description provided for @profileTermsPreview.
  ///
  /// In en, this message translates to:
  /// **'Terms of service · preview'**
  String get profileTermsPreview;

  /// No description provided for @profileVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get profileVersion;

  /// No description provided for @profilePrototype.
  ///
  /// In en, this message translates to:
  /// **'Prototype'**
  String get profilePrototype;

  /// No description provided for @profileHistoryIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick up right where you left off.'**
  String get profileHistoryIntro;

  /// No description provided for @profileListIntro.
  ///
  /// In en, this message translates to:
  /// **'Your favorite stories, all in one place.'**
  String get profileListIntro;

  /// No description provided for @profileHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your watch history is empty. Start a story to see it here.'**
  String get profileHistoryEmpty;

  /// No description provided for @profileListEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your list is empty. Save a story while watching to find it here.'**
  String get profileListEmpty;

  /// No description provided for @profilePlanKicker.
  ///
  /// In en, this message translates to:
  /// **'MAKE EVERY MOMENT COUNT'**
  String get profilePlanKicker;

  /// No description provided for @profilePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Your next favorite story awaits.'**
  String get profilePlanTitle;

  /// No description provided for @profilePlanBody.
  ///
  /// In en, this message translates to:
  /// **'Enjoy more episodes and uninterrupted moments.'**
  String get profilePlanBody;

  /// No description provided for @profileChoosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose your plan'**
  String get profileChoosePlan;

  /// No description provided for @profileWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get profileWeekly;

  /// No description provided for @profileWeeklyDesc.
  ///
  /// In en, this message translates to:
  /// **'Flexible access'**
  String get profileWeeklyDesc;

  /// No description provided for @profileWeeklyPrice.
  ///
  /// In en, this message translates to:
  /// **'\$4.99 / week'**
  String get profileWeeklyPrice;

  /// No description provided for @profileMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get profileMonthly;

  /// No description provided for @profileMonthlyDesc.
  ///
  /// In en, this message translates to:
  /// **'More stories, more value'**
  String get profileMonthlyDesc;

  /// No description provided for @profileMonthlyPrice.
  ///
  /// In en, this message translates to:
  /// **'\$12.99 / month'**
  String get profileMonthlyPrice;

  /// Confirmation action for the selected Plus preview plan.
  ///
  /// In en, this message translates to:
  /// **'Continue · {plan}'**
  String profileContinuePlan(String plan);

  /// No description provided for @profileSubscriptionPreview.
  ///
  /// In en, this message translates to:
  /// **'Subscription preview · no purchase made'**
  String get profileSubscriptionPreview;

  /// No description provided for @profilePlanDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Example prices and plans for prototype purposes only. No payment is made.'**
  String get profilePlanDisclaimer;

  /// No description provided for @profileFeedbackGeneral.
  ///
  /// In en, this message translates to:
  /// **'General feedback'**
  String get profileFeedbackGeneral;

  /// No description provided for @profileFeedbackPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback issue'**
  String get profileFeedbackPlayback;

  /// No description provided for @profileFeedbackBilling.
  ///
  /// In en, this message translates to:
  /// **'Subscription & billing'**
  String get profileFeedbackBilling;

  /// No description provided for @profileFeedbackOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get profileFeedbackOther;

  /// No description provided for @profileFeedbackToast.
  ///
  /// In en, this message translates to:
  /// **'Preview only · feedback not sent'**
  String get profileFeedbackToast;

  /// No description provided for @profileFeedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'We’re listening.'**
  String get profileFeedbackTitle;

  /// No description provided for @profileFeedbackIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what we can do better.'**
  String get profileFeedbackIntro;

  /// No description provided for @profileFeedbackTopic.
  ///
  /// In en, this message translates to:
  /// **'Topic'**
  String get profileFeedbackTopic;

  /// No description provided for @profileFeedbackBody.
  ///
  /// In en, this message translates to:
  /// **'Your feedback'**
  String get profileFeedbackBody;

  /// No description provided for @profileFeedbackHint.
  ///
  /// In en, this message translates to:
  /// **'Share your thoughts'**
  String get profileFeedbackHint;

  /// No description provided for @profileFeedbackRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your feedback.'**
  String get profileFeedbackRequired;

  /// No description provided for @profileFeedbackEmail.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get profileFeedbackEmail;

  /// No description provided for @profileFeedbackEmailHint.
  ///
  /// In en, this message translates to:
  /// **'For a reply'**
  String get profileFeedbackEmailHint;

  /// No description provided for @profileFeedbackEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get profileFeedbackEmailInvalid;

  /// No description provided for @profileFeedbackSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit feedback'**
  String get profileFeedbackSubmit;

  /// No description provided for @profileFeedbackDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Preview only. Feedback is not sent or saved.'**
  String get profileFeedbackDisclaimer;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
