# Snippet Privacy Policy

_Last updated: 2026-12-07_

Snippet ("the app") lets you browse Bible verses, turn them into shareable
cards, and save them. This policy explains what data the app handles.

## What we collect

**Nothing, if you stay signed out.** Without an account, your settings and
saved cards stay on your device.

**"Keep cards on this phone only"** (optional). Firebase Authentication
creates an anonymous account ID so you can link Google or Apple later. Your cards stay
on your device; we receive no name, email address or cards.

**If you sign in with Google or with Apple** (optional), Firebase
Authentication receives the account ID, name and email address from that
provider, and from Google a profile photo link. Apple may give you a private
relay address instead of your real email. We use them only to identify your
account and show your name in the app. On iPhone, Sign in with Apple is
offered alongside Google. Email and password is also optional.

**Saved cards.** Cards you save while signed in (the verse text and
reference, the card style you chose, and a save timestamp) are stored in
Google Cloud Firestore under your account, so they sync across devices. Cards
you kept on this phone move to your account when you link Google or Apple.
Only you can read or change them.

**Remote Config.** The app fetches the verse of the day, announcements, and
the minimum supported Android version from Firebase Remote Config. Firebase
generates an app installation identifier for this. We do not use it to
identify you personally.

**On-device only:** your preferences, and the daily verse notifications the
app schedules locally. Images you export are saved to your device gallery
or shared through the app you choose. We do not receive them.

We do not use advertising, analytics or crash-reporting SDKs, and we do not
sell your data.

## Permissions

- **Notifications**: to send the daily verse, if you allow notifications when
  the app asks.
- **Storage / photos**: only to save an exported card image to your gallery.
- **Run at startup**: to restore scheduled reminders after you restart your
  phone.

## Who processes your data

Google (Firebase Authentication, Cloud Firestore, Remote Config) processes
data on our behalf under Google's data processing terms. Data may be
processed in countries other than yours, under safeguards such as Standard
Contractual Clauses.

## Retention and deletion

Your data is kept until you delete it. In the app, go to **Profile → Delete
account and data** to remove your saved cards from Firestore and delete the
Firebase account. You confirm with your password, Google, or Apple first.
You can also request deletion at https://snippetverses.app/delete-account or by emailing support@snippetverses.app;
we will act on requests within 30 days.

## Your rights

Depending on where you live (for example the EU/UK under GDPR, or Uganda
under the Data Protection and Privacy Act, 2019), you may have the right to
access, correct, delete or export your data, to object to processing, and to
complain to your data protection authority. Contact support@snippetverses.app to
exercise them.

## Children

Snippet is not directed at children under 13, and we do not knowingly collect
their data. If you believe a child has signed in, contact us and we will
delete the account.

## Changes

We will update the date above when this policy changes and tell you in the
app if the change is material.

## Contact

Asasira Arthur · support@snippetverses.app
