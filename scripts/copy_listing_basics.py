#!/usr/bin/env python3
"""Fills in the listing details that are the same for every app from this developer.

Reads the copyright line and the App Review contact (name, phone, email) from an app that
already has them, and writes them to this app's version in App Store Connect. The contact
details are never printed: the log only says whether each one was found.

Also prints the other app's support and marketing links, and sets this app's support link
when one is passed in.

Environment: KEY_ID, ISSUER, P8 (App Store Connect key), SOURCE_BUNDLE_ID, TARGET_APP_ID,
optional SUPPORT_URL and FALLBACK_COPYRIGHT.
"""
import os
import sys
import time

import jwt
import requests

BASE = "https://api.appstoreconnect.apple.com"
CONTACT_FIELDS = ["contactFirstName", "contactLastName", "contactPhone", "contactEmail"]


def session():
    now = int(time.time())
    token = jwt.encode(
        {"iss": os.environ["ISSUER"], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
        os.environ["P8"],
        algorithm="ES256",
        headers={"kid": os.environ["KEY_ID"]},
    )
    s = requests.Session()
    s.headers.update({"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
    return s


def get(s, path, **params):
    r = s.get(f"{BASE}{path}", params=params, timeout=60)
    if r.status_code == 404:
        return None
    if r.status_code != 200:
        # Error bodies name the problem, not the data, so they are safe to show.
        print(f"GET {path} failed: HTTP {r.status_code}\n{r.text[:1500]}")
        sys.exit(1)
    return r.json().get("data")


def patch(s, kind, ident, attributes, what):
    r = s.patch(
        f"{BASE}/v1/{kind}/{ident}",
        json={"data": {"type": kind, "id": ident, "attributes": attributes}},
        timeout=60,
    )
    if r.status_code != 200:
        errors = [e.get("detail", "") for e in r.json().get("errors", [])] if r.text else []
        print(f"Saving {what} failed: HTTP {r.status_code} {errors}")
        sys.exit(1)
    print(f"Saved {what}.")


def latest_version(s, app_id):
    versions = get(s, f"/v1/apps/{app_id}/appStoreVersions", limit=10) or []
    if not versions:
        print(f"App {app_id} has no version yet.")
        sys.exit(1)
    versions.sort(key=lambda v: v["attributes"].get("createdDate") or "", reverse=True)
    return versions[0]


def english(localizations):
    for loc in localizations or []:
        if loc["attributes"].get("locale") == "en-US":
            return loc
    return (localizations or [None])[0]


def main():
    s = session()
    target_app = os.environ["TARGET_APP_ID"]
    source_bundle = os.environ["SOURCE_BUNDLE_ID"]

    apps = get(s, "/v1/apps", **{"filter[bundleId]": source_bundle}) or []
    apps = [a for a in apps if a["attributes"].get("bundleId") == source_bundle]
    if not apps:
        print(f"No app found with bundle id {source_bundle}.")
        sys.exit(1)
    source_version = latest_version(s, apps[0]["id"])
    target_version = latest_version(s, target_app)

    # Copyright line (shown publicly on the store page).
    copyright_line = source_version["attributes"].get("copyright") or os.environ.get("FALLBACK_COPYRIGHT", "")
    print(f"Copyright line on the other app: {source_version['attributes'].get('copyright')!r}")
    if target_version["attributes"].get("copyright"):
        print(f"This app already has a copyright line: {target_version['attributes']['copyright']!r}")
    elif copyright_line:
        patch(s, "appStoreVersions", target_version["id"], {"copyright": copyright_line}, f"copyright line {copyright_line!r}")

    # Support and marketing links (public on the store page).
    source_loc = english(get(s, f"/v1/appStoreVersions/{source_version['id']}/appStoreVersionLocalizations"))
    if source_loc:
        print(f"Support link on the other app: {source_loc['attributes'].get('supportUrl')!r}")
        print(f"Marketing link on the other app: {source_loc['attributes'].get('marketingUrl')!r}")
    support_url = os.environ.get("SUPPORT_URL", "").strip()
    target_loc = english(get(s, f"/v1/appStoreVersions/{target_version['id']}/appStoreVersionLocalizations"))
    if target_loc:
        print(f"Support link on this app now: {target_loc['attributes'].get('supportUrl')!r}")
        if support_url:
            patch(s, "appStoreVersionLocalizations", target_loc["id"], {"supportUrl": support_url}, f"support link {support_url}")

    # App Review contact. Private, so only say which parts exist.
    source_review = get(s, f"/v1/appStoreVersions/{source_version['id']}/appStoreReviewDetail")
    target_review = get(s, f"/v1/appStoreVersions/{target_version['id']}/appStoreReviewDetail")
    if not source_review:
        print("The other app has no App Review contact to copy.")
    elif not target_review:
        print("This app has no App Review section yet; open the version page once and save it.")
    else:
        found = {f: source_review["attributes"].get(f) for f in CONTACT_FIELDS}
        print("App Review contact on the other app: " + ", ".join(f"{f} {'found' if v else 'missing'}" for f, v in found.items()))
        missing_here = [f for f in CONTACT_FIELDS if not target_review["attributes"].get(f)]
        to_copy = {f: found[f] for f in missing_here if found[f]}
        if to_copy:
            patch(s, "appStoreReviewDetails", target_review["id"], to_copy, "App Review contact (" + ", ".join(to_copy) + ")")
        else:
            print("Nothing to copy: this app's App Review contact is already filled in, or the other app's is empty.")


if __name__ == "__main__":
    main()
