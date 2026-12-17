# 10 Sec Rush Android releases

Run workflows from the reviewed main branch. Protect main and review any changes to workflows and scripts before granting access to a shared Play publisher. Never paste a key, an access token, or a JSON credential into a repository or log.

## WIF and Google Play

1. Check the GitHub OIDC provider maps google.subject to assertion.sub. Keep any existing provider conditions. Bind roles/iam.workloadIdentityUser on the publisher service account to the exact Rush main subject. The subject below assumes default GitHub OIDC subjects without an environment. If the organization uses customized or immutable subjects, use the actual mapped subject.
2. Grant the publisher access to com.kirtagapps.tensecrush in Play Console, with app visibility and release to testing tracks. Do not grant production release rights for this task. Other apps need no changes. A shared account can carry permissions beyond this app. An isolated publisher with the same federation provider and app-scoped Play grants is safer where available.
3. Run [Check Rush Play access](https://github.com/ozgurkirtag/ten_sec_rush/actions/workflows/play-check.yml). It obtains a short-lived Android Publisher token, creates a temporary edit, lists tracks and bundles and discards it. Do not run while someone is editing this game's Play release. Reading tracks does not prove write permission.
4. A 403 on iam.serviceAccounts.getAccessToken is a Cloud IAM grant or subject issue. A subsequent Android Publisher 403 requires checking the API and the app-specific Play grant. Never widen the pool to all repositories.

Authorized account administrators can add the main subject with this single Cloud Shell command when the mapping matches.

```sh
gcloud iam service-accounts add-iam-policy-binding kirtag-play-publisher@kirtag-apps.iam.gserviceaccount.com \
  --project=kirtag-apps --role=roles/iam.workloadIdentityUser \
  --member='principal://iam.googleapis.com/projects/886880840300/locations/global/workloadIdentityPools/github-pool/subject/repo:ozgurkirtag/ten_sec_rush:ref:refs/heads/main'
```

## Build and internal distribution

Use [Android Release Build](https://github.com/ozgurkirtag/ten_sec_rush/actions/workflows/android-release.yml) with mode build for an ad-free artifact, internal for ad-free internal distribution, or production-candidate for a signed file with live ad configuration. The latter has no Play upload job. No workflow edits store listings, data safety or production. Keep the existing upload key secrets. Only the upload job can request an OIDC token in this workflow.

The version name comes from pubspec.yaml. Each new dispatch uses 13 plus the release workflow run number, or the specified higher minimum. Re-running a failed job retains the original version code. If a higher code was used elsewhere, set minimum_code above the highest code and maintain that floor on subsequent runs until the counter catches up. The Play script rejects stale codes, validates the returned version, updates only internal, commits the internal edit using Play’s automatic review behavior and discards failed edits. Inspect Play before retrying a timed-out commit.

Do not promote an ad-free test build expecting ads. Review the signed candidate and obtain explicit approval before any production distribution. Test ad behavior only with designated test devices and test units. Existing Android app ID ends in 6664355549, banner 6547815794, interstitial 3454748591. Home banner only. Returning from results via Home after at least five sessions and three minutes is the only interstitial trigger. No rewarded ad, no gameplay interstitial.

## Checks

Run flutter test, python3 -B -m unittest discover -s tools and the Android gameplay workflow. Run bash tools/store.sh from a Linux checkout with ImageMagick and Python 3 to prepare build/play. Keep the promo MP4 local until video hosting is approved. The policy and disclosure checklist are in store/DATA-SAFETY.md. Live store changes require separate approval.
