# 4.0.0+42 · internal only
Branch rush-v4, rollback backup/pre-4-b527583. Production and internal last verified 41. Play delivery pending signed build and device smoke checks. Never promote this sample-ad build. No production or listing changes.
Five classic games, Shuffle, dual Relax games, 50 tilt routes, wallet and tutorials in lib/main.dart, playfield.dart, relax.dart. Previous arcade engine retained only for historical test coverage. Local focused checks passed including physical route simulations across 50 layouts, random inputs and virtual endurance. Physical device, heat, actual ad display and user signoff pending.

## Validation update
Source 7a192c0. The first build was withheld before Play upload because a cross-mode test detected duplicate course credit. Fixed in cc9c11e. New run 53001585880 is the only candidate for internal testing. Code 42 was unused before this build. Production remains out of scope.
Local commands: flutter test, flutter test test/wallet4_test.dart, dart tools/relax_probe.dart. The probe simulated 216,000 physics steps, 3,563 board restores and verified the 11,375 point first-clear total across 50 courses. Store frames are Flutter test captures with scripted input. No physical phone or live ad traffic.
