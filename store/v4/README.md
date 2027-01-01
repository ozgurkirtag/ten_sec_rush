# 10 Sec Rush 4 · store drafts only

Eight 1080 × 1920 Flutter captures per language. The session uses seeded local progress, scripted input, test fonts with a symbol fallback and no ad inventory. The silent 720 × 1280 clip runs for 24.75 s at 20 fps. It shows real game logic in a Flutter rendering test, not an Android performance sample. Do not publish this folder or change the production Play listing until the owner approves. Do not promote sample-ad builds. Privacy and Data Safety files are drafts.

Use test/store_capture.dart with CAPTURE=1 and optionally FILM=1. Provide FONT_DIR with Roboto Regular, Bold and MaterialIcons-Regular.otf and suitable heart and check glyph coverage. Prepare /tmp/film43. Encode numbered frames starting at zero with ffmpeg -framerate 20. Capture ad slots separately using test/slot_capture.dart with TEST_ADS enabled and /tmp/slots4 prepared. The label shows the slot only, with SDK traffic disabled by the test harness.
