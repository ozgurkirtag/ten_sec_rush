See [Release 45](store/v4/RELEASE45.md) for the production submission and resolved SDK check. Earlier records below are historical.

# 4.0.0+43 · published to internal only

Signed 4f233ce. Verified main-only dispatch 7b2b681, run 53066136921. Play readback internal PUBLISHED 43, production PUBLISHED 41. See store/v4/QA.md for evidence and limitations. Do not promote the sample ads bundle. Blockers are device performance and motion controls plus unconfirmed SDK reward completion. Further release requires live units and a new build number above the highest Play code. No production submission.

## Archived 42 record

# 4.0.0+42 · internal only
Branch rush-v4, rollback backup/pre-4-b527583. Production and internal last verified 41. Play delivery pending signed build and device smoke checks. Never promote this sample-ad build. No production or listing changes.
Five classic games, Shuffle, dual Relax games, 50 tilt routes, wallet and tutorials in lib/main.dart, playfield.dart, relax.dart. Previous arcade engine retained only for historical test coverage. Local focused checks passed including physical route simulations across 50 layouts, random inputs and virtual endurance. Physical device, heat, actual ad display and user signoff pending.

## Validation update
Source 7a192c0. The first build was withheld before Play upload because a cross-mode test detected duplicate course credit. Fixed in cc9c11e. New run 53001585880 is the only candidate for internal testing. Code 42 was unused before this build. Production remains out of scope.
Local commands: flutter test, flutter test test/wallet4_test.dart, dart tools/relax_probe.dart. The probe simulated 216,000 physics steps, 3,563 board restores and verified the 11,375 point first-clear total across 50 courses. Store frames are Flutter test captures with scripted input. No physical phone or live ad traffic.

## Signed checks complete, upload pending
See store/v4/QA.md. Build 53001585880 (artifact 18345851318) is signed with test ad units. Android gameplay 53000950374 passed. Device job 164112976296 passed on run 53002803241. Its internal job was denied WIF service account credentials before upload. Play remains 41 on both tracks. No main edits authorized. Use only the verified 42 artifact for internal testing. No production submission. No re-build needed.
