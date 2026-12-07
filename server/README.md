# Snippet Remote Config admin

A small HTTP service for Cloud Run. It reads the live Remote Config template,
changes only the content parameters named in the request, and writes them
back with the template's etag. It does not build the app, upload to Play, or
touch the update-policy parameters.

Nothing in this directory is deployed from the repository. Arthur runs the
commands below from his own machine, with his own `gcloud` login. Do not
commit a service-account key.

## Parameters it can change

`verse_calendar`, `fallback_verse`, `featured_verses`, `announcement`,
`card_styles` (including the existing `marker_text_android` and
`marker_text_ios` conditional values), `invite_message`, `share_caption`,
`app_theme`, `app_logo`, and `festive`.

Payloads are checked with the same parsers the app uses (`packages/rc_contract`).
A bad reference, a weak theme contrast, a logo URL on any other host, or a
card layout the app cannot read is rejected and nothing is published.

## Parameters it will not change

`min_android_build`, `android_update_title`, and `android_update_message`.
Conditions themselves are not created or deleted. A `card_styles` update can
only rewrite conditional values that already exist.

## What this cannot change

The Android launcher icon is baked into the APK. Remote Config cannot swap it.
A later Play build could register an `activity-alias` in `AndroidManifest.xml`
(for example `.Season`) with a different `android:icon`, then enable that
alias and disable the default one with `PackageManager.setComponentEnabledSetting`.
The icons still have to ship inside the APK. This repository does not add that
alias.

## Credentials Arthur provides

1. A `gcloud` login that can create a service account and deploy Cloud Run
   in the Firebase project (`snippet-79ab2`, from `firebase.json`).
2. His Google account, granted `roles/run.invoker` on the service. Calls use
   that account's identity token. There is no shared secret in the service.

The Cloud Run runtime service account is separate. It needs
`roles/firebaseremoteconfig.admin` and nothing else.

## One-time IAM

```bash
PROJECT_ID=snippet-79ab2
REGION=us-central1
SA=snippet-rc-admin

gcloud iam service-accounts create "$SA" \
  --project "$PROJECT_ID" \
  --display-name "Snippet Remote Config admin"

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member "serviceAccount:${SA}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role "roles/firebaseremoteconfig.admin"
```

## Build and deploy

From the repository root, so the image can see `packages/rc_contract`:

```bash
PROJECT_ID=snippet-79ab2
REGION=us-central1
IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/snippet/rc-admin"

gcloud artifacts repositories create snippet \
  --project "$PROJECT_ID" \
  --repository-format docker \
  --location "$REGION"

gcloud auth configure-docker "${REGION}-docker.pkg.dev"
docker build -f server/Dockerfile -t "$IMAGE" .
docker push "$IMAGE"

gcloud run deploy snippet-rc-admin \
  --project "$PROJECT_ID" \
  --region "$REGION" \
  --image "$IMAGE" \
  --no-allow-unauthenticated \
  --service-account "snippet-rc-admin@${PROJECT_ID}.iam.gserviceaccount.com"

SERVICE_URL=$(gcloud run services describe snippet-rc-admin \
  --project "$PROJECT_ID" --region "$REGION" --format='value(status.url)')

gcloud run services update snippet-rc-admin \
  --project "$PROJECT_ID" \
  --region "$REGION" \
  --update-env-vars "RC_AUDIENCE=${SERVICE_URL},RC_PROJECT_ID=${PROJECT_ID}"

gcloud run services add-iam-policy-binding snippet-rc-admin \
  --project "$PROJECT_ID" \
  --region "$REGION" \
  --member "user:asasiraarthur@gmail.com" \
  --role "roles/run.invoker"
```

`--no-allow-unauthenticated` is what makes Cloud Run check Google identity
before the request reaches the container. The process also checks the ID
token's audience against `RC_AUDIENCE`. Leave that variable set to the
service URL.

## Call it

Dry-run first. The response `backup` is the whole template before any change.
Save it. `etag` is the value the publish will send as `If-Match`.

```bash
TOKEN=$(gcloud auth print-identity-token --audiences="$SERVICE_URL")

curl -sS -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"dryRun":true,"parameters":{"announcement":"Peace to you this Christmas. A verse each day through 6 January."}}' \
  "$SERVICE_URL/v1/remote-config"
```

Publish the same body with `"dryRun": false`. You can also pass `"ifMatch"`
from an earlier GET. If the template changed in between, the service returns
412 and does not write. A second attempt fetches the new etag.

`GET /v1/remote-config` returns the current etag and template without writing.

Before a real publish, take the backup from the dry-run (or from GET) and
keep it. The service also writes that backup to stdout, which Cloud Logging
retains, immediately before the `If-Match` update.

To publish the file in the repo instead of one key, use the Firebase CLI from
this machine. That replaces the whole template, so download the live one first:

```bash
firebase remoteconfig:get -o remoteconfig.backup.json
# compare, then:
firebase deploy --only remoteconfig
```

`firebase deploy --only remoteconfig` does not use this service. Either path
is enough. Do not run both at once.

## Seasonal content to clear by hand

`app_theme` and `festive` stop on their own on 7 January 2027 (`end` is
exclusive). `announcement`, `featured_verses`, and the Holly, Starlight,
Cranberry, and Ivy colourways do not. Clear or replace those on 7 January 2027.
`share_caption` was left as `{reference_line}` because a Christmas line would
be attached to every card someone shares.
