# Screenshot artwork

The Play Store artwork can be generated as eight images each in `en-US/phone/`, `en-US/tablet7/`, and `en-US/tablet10/`. The current images use the Flutter release web build at phone and tablet sizes, with the built-in sample portfolio. [Screenshot Studio](https://github.com/bernaferrari/screenshot-studio) 0.0.3 renders the artwork from these captures. The README uses unframed 7-inch tablet captures. Portfolio uses the `tablet7-landscape` profile and Rebalance uses `tablet7` in portrait.

To refresh the web captures, build and install the browser test dependencies as described in [the browser test guide](../test/browser/README.md). Serve `build/web` on localhost, then run the following from the repository root, substituting your server URL.

```sh
VARIANTS=listing node test/browser/screens.cjs http://127.0.0.1:8123 store-listing/en-US/raw
npx screenshot-studio@0.0.3 check
npx screenshot-studio@0.0.3 export --locale en-US
```

To refresh the captures on Android, use a disposable emulator. The tour clears the app's data on that emulator.

```sh
flutter build apk --profile
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-profile.apk
npx screenshot-studio@0.0.3 tour --profile phone,tablet7,tablet10,desktop --serial emulator-5554
npx screenshot-studio@0.0.3 check
npx screenshot-studio@0.0.3 export --locale en-US
```

Replace the serial with the capture emulator's serial. `gallery.json`, `en-US/copy.json`, `profiles.json`, and `theme.css` control the artwork. No assets are uploaded by these commands.

To refresh only the two README captures after installing the APK, run:

```sh
npx screenshot-studio@0.0.3 tour --profile tablet7-landscape --only 01-portfolio --serial emulator-5554
npx screenshot-studio@0.0.3 tour --profile tablet7 --only 02-rebalance --serial emulator-5554
```
