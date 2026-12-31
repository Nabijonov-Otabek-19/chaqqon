import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';
import 'app_localizations_uz.dart';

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
    Locale('ru'),
    Locale('uz'),
  ];

  /// No description provided for @startGame.
  ///
  /// In uz, this message translates to:
  /// **'O\'yinni boshlash'**
  String get startGame;

  /// No description provided for @tapToStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash uchun ekranni bosing'**
  String get tapToStart;

  /// No description provided for @controlLane.
  ///
  /// In uz, this message translates to:
  /// **'yo\'lak'**
  String get controlLane;

  /// No description provided for @controlJump.
  ///
  /// In uz, this message translates to:
  /// **'sakrash'**
  String get controlJump;

  /// No description provided for @controlSlide.
  ///
  /// In uz, this message translates to:
  /// **'sirpanish'**
  String get controlSlide;

  /// No description provided for @record.
  ///
  /// In uz, this message translates to:
  /// **'Rekord'**
  String get record;

  /// No description provided for @meters.
  ///
  /// In uz, this message translates to:
  /// **'{count} m'**
  String meters(int count);

  /// No description provided for @chooseCharacter.
  ///
  /// In uz, this message translates to:
  /// **'Personaj tanlash'**
  String get chooseCharacter;

  /// No description provided for @chooseCity.
  ///
  /// In uz, this message translates to:
  /// **'Shahar tanlash'**
  String get chooseCity;

  /// No description provided for @choose.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash'**
  String get choose;

  /// No description provided for @settings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settings;

  /// No description provided for @sound.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz'**
  String get sound;

  /// No description provided for @language.
  ///
  /// In uz, this message translates to:
  /// **'Til'**
  String get language;

  /// No description provided for @done.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get done;

  /// No description provided for @pause.
  ///
  /// In uz, this message translates to:
  /// **'Pauza'**
  String get pause;

  /// No description provided for @pauseGame.
  ///
  /// In uz, this message translates to:
  /// **'Pauza qilish'**
  String get pauseGame;

  /// No description provided for @resume.
  ///
  /// In uz, this message translates to:
  /// **'Davom etish'**
  String get resume;

  /// No description provided for @restart.
  ///
  /// In uz, this message translates to:
  /// **'Boshidan boshlash'**
  String get restart;

  /// No description provided for @home.
  ///
  /// In uz, this message translates to:
  /// **'Bosh oyna'**
  String get home;

  /// No description provided for @newRecord.
  ///
  /// In uz, this message translates to:
  /// **'Yangi rekord!'**
  String get newRecord;

  /// No description provided for @caught.
  ///
  /// In uz, this message translates to:
  /// **'Mirshab tutdi!'**
  String get caught;

  /// No description provided for @coinsCollected.
  ///
  /// In uz, this message translates to:
  /// **'Yig\'ilgan coin'**
  String get coinsCollected;

  /// No description provided for @distance.
  ///
  /// In uz, this message translates to:
  /// **'Masofa'**
  String get distance;

  /// No description provided for @coinsTotal.
  ///
  /// In uz, this message translates to:
  /// **'Jami coin'**
  String get coinsTotal;

  /// No description provided for @runAgain.
  ///
  /// In uz, this message translates to:
  /// **'Yana yugurish'**
  String get runAgain;

  /// No description provided for @loadFailed.
  ///
  /// In uz, this message translates to:
  /// **'O\'yinni yuklab bo\'lmadi:'**
  String get loadFailed;

  /// No description provided for @chaqqonName.
  ///
  /// In uz, this message translates to:
  /// **'Chaqqon'**
  String get chaqqonName;

  /// No description provided for @chaqqonSpecies.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'shoyoq'**
  String get chaqqonSpecies;

  /// No description provided for @chaqqonAbout.
  ///
  /// In uz, this message translates to:
  /// **'Cho\'lning eng epchil sakrovchisi'**
  String get chaqqonAbout;

  /// No description provided for @zarinaName.
  ///
  /// In uz, this message translates to:
  /// **'Zarina'**
  String get zarinaName;

  /// No description provided for @zarinaSpecies.
  ///
  /// In uz, this message translates to:
  /// **'Tulki'**
  String get zarinaSpecies;

  /// No description provided for @zarinaAbout.
  ///
  /// In uz, this message translates to:
  /// **'Atlas ko\'ylakli ayyor tulki'**
  String get zarinaAbout;

  /// No description provided for @toshvoyName.
  ///
  /// In uz, this message translates to:
  /// **'Toshvoy'**
  String get toshvoyName;

  /// No description provided for @toshvoySpecies.
  ///
  /// In uz, this message translates to:
  /// **'Toshbaqa'**
  String get toshvoySpecies;

  /// No description provided for @toshvoyAbout.
  ///
  /// In uz, this message translates to:
  /// **'Kosasi koshinli gumbazga teng'**
  String get toshvoyAbout;

  /// No description provided for @karvonName.
  ///
  /// In uz, this message translates to:
  /// **'Karvon yo\'li'**
  String get karvonName;

  /// No description provided for @karvonSeason.
  ///
  /// In uz, this message translates to:
  /// **'Yoz'**
  String get karvonSeason;

  /// No description provided for @karvonAbout.
  ///
  /// In uz, this message translates to:
  /// **'Qumli ko\'cha va moviy gumbazlar'**
  String get karvonAbout;

  /// No description provided for @qorliName.
  ///
  /// In uz, this message translates to:
  /// **'Qorli ko\'cha'**
  String get qorliName;

  /// No description provided for @qorliSeason.
  ///
  /// In uz, this message translates to:
  /// **'Qish'**
  String get qorliSeason;

  /// No description provided for @qorliAbout.
  ///
  /// In uz, this message translates to:
  /// **'Karvon yo\'liga qalin qor yog\'gan kun'**
  String get qorliAbout;

  /// No description provided for @gulobodName.
  ///
  /// In uz, this message translates to:
  /// **'Gulobod'**
  String get gulobodName;

  /// No description provided for @gulobodSeason.
  ///
  /// In uz, this message translates to:
  /// **'Bahor'**
  String get gulobodSeason;

  /// No description provided for @gulobodAbout.
  ///
  /// In uz, this message translates to:
  /// **'Bog\'lari gullagan yashil shahar'**
  String get gulobodAbout;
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
      <String>['en', 'ru', 'uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
