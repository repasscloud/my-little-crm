#!/usr/bin/env bash

xcrun notarytool info \
    75df63cf-1692-413d-877f-a31c32c7115d \
    --keychain-profile "repasscloud-notary"

echo "When it's completed, run the following: (edit file to see"

# APP="./dist/macos/My Little CRM.app"
# ZIP="./dist/macos/My Little CRM.zip"

# # Staple Apple's notarisation ticket
# xcrun stapler staple "$APP"

# # Validate the ticket
# xcrun stapler validate "$APP"

# # Verify Gatekeeper acceptance
# spctl --assess --type execute --verbose=4 "$APP"

# # Recreate the distribution ZIP
# rm -f "$ZIP"
# ditto -c -k --keepParent "$APP" "$ZIP"

# # Open distribution directory
# open ./dist/macos
