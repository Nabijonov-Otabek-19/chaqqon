import '../game/character.dart';
import '../game/city.dart';
import '../l10n/app_localizations.dart';

/// Personaj va shaharlarning tanlangan tildagi nomi va ta'rifi.
extension Names on AppLocalizations {
  ({String title, String species, String about}) character(
    CharacterKind kind,
  ) => switch (kind) {
    CharacterKind.chaqqon => (
      title: chaqqonName,
      species: chaqqonSpecies,
      about: chaqqonAbout,
    ),
    CharacterKind.zarina => (
      title: zarinaName,
      species: zarinaSpecies,
      about: zarinaAbout,
    ),
    CharacterKind.toshvoy => (
      title: toshvoyName,
      species: toshvoySpecies,
      about: toshvoyAbout,
    ),
  };

  ({String title, String season, String about}) city(CityKind kind) =>
      switch (kind) {
        CityKind.karvon => (
          title: karvonName,
          season: karvonSeason,
          about: karvonAbout,
        ),
        CityKind.qorli => (
          title: qorliName,
          season: qorliSeason,
          about: qorliAbout,
        ),
        CityKind.gulobod => (
          title: gulobodName,
          season: gulobodSeason,
          about: gulobodAbout,
        ),
      };
}
