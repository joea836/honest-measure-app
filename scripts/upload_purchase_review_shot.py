#!/usr/bin/env python3
"""Uploads the review screenshot for the one-time unlock to App Store Connect.

Apple wants one picture of the purchase screen before it reviews an in-app purchase.
Run by the "Store pictures" workflow, which passes the App Store Connect key in the
environment (KEY_ID, ISSUER, P8). Nothing secret is printed.

Usage: upload_purchase_review_shot.py <in-app purchase Apple ID> <picture file>
"""
import hashlib
import os
import sys
import time

import jwt
import requests

BASE = "https://api.appstoreconnect.apple.com"
KIND = "inAppPurchaseAppStoreReviewScreenshots"


def fail(step, response):
    print(f"{step} failed: HTTP {response.status_code}\n{response.text[:2000]}")
    sys.exit(1)


def main():
    purchase_id, path = sys.argv[1], sys.argv[2]
    now = int(time.time())
    token = jwt.encode(
        {"iss": os.environ["ISSUER"], "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"},
        os.environ["P8"],
        algorithm="ES256",
        headers={"kid": os.environ["KEY_ID"]},
    )
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}

    with open(path, "rb") as handle:
        data = handle.read()

    # Apple keeps one review screenshot per purchase, so clear an earlier one first.
    current = requests.get(
        f"{BASE}/v2/inAppPurchases/{purchase_id}/appStoreReviewScreenshot", headers=headers, timeout=60
    )
    if current.status_code == 200 and current.json().get("data"):
        old_id = current.json()["data"]["id"]
        removed = requests.delete(f"{BASE}/v1/{KIND}/{old_id}", headers=headers, timeout=60)
        if removed.status_code not in (200, 204):
            fail("Removing the earlier screenshot", removed)
        print("Removed the earlier review screenshot.")
    elif current.status_code not in (200, 404):
        fail("Looking up the purchase", current)

    reserved = requests.post(
        f"{BASE}/v1/{KIND}",
        headers=headers,
        timeout=60,
        json={
            "data": {
                "type": KIND,
                "attributes": {"fileName": os.path.basename(path), "fileSize": len(data)},
                "relationships": {
                    "inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": purchase_id}}
                },
            }
        },
    )
    if reserved.status_code != 201:
        fail("Reserving the upload", reserved)
    shot = reserved.json()["data"]

    for part in shot["attributes"]["uploadOperations"]:
        chunk = data[part["offset"] : part["offset"] + part["length"]]
        part_headers = {h["name"]: h["value"] for h in part["requestHeaders"]}
        sent = requests.request(part["method"], part["url"], headers=part_headers, data=chunk, timeout=300)
        if sent.status_code not in (200, 201, 204):
            print(f"Sending the picture failed: HTTP {sent.status_code}")
            sys.exit(1)

    done = requests.patch(
        f"{BASE}/v1/{KIND}/{shot['id']}",
        headers=headers,
        timeout=60,
        json={
            "data": {
                "type": KIND,
                "id": shot["id"],
                "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()},
            }
        },
    )
    if done.status_code != 200:
        fail("Finishing the upload", done)
    state = done.json()["data"]["attributes"].get("assetDeliveryState", {}).get("state")
    print(f"Review screenshot uploaded ({len(data)} bytes). Apple's state: {state}")


if __name__ == "__main__":
    main()
