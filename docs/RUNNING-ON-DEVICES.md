# Running on simulators and phones

Each line is a complete command to paste into a terminal on the Mac, from any
folder. It starts the simulator if needed, then installs and opens the app.

Simulator IDs belong to one Mac and change if a simulator is deleted and made
again. To list the current ones:

```sh
xcrun simctl list devices available
```

While the app runs: `r` reloads code changes, `R` restarts the app, `q` quits.
To see a simulator's screen, select it in Device Hub.

"Own data" starts empty and is kept on that simulator. "Sample data" is the
demo: whatever you add is thrown away when the app closes, and the RePass
Cloud intro is not shown.

## With frk

### Own data

```sh
# iPhone 18 Pro, iOS 27.2
cd ~/Developer/my-little-crm && frk run 6F91598F-3482-4F0A-BC9A-961142E5F959

# iPhone 18 Pro, iOS 27.0
cd ~/Developer/my-little-crm && frk run BAE9D741-B583-45DC-B1A2-8BADAD966492

# iPad (A16), iOS 27.2
cd ~/Developer/my-little-crm && frk run 36D24333-486F-40B7-8A43-4F9F127DCDB6

# iPad (A16), iOS 27.0
cd ~/Developer/my-little-crm && frk run F6CC4611-5572-435A-A0E0-72FC606D1E3A

# iPhone Duo, iOS 27.2
cd ~/Developer/my-little-crm && frk run 91244657-D57B-4081-B5EE-B96A5E35AB38
```

### Sample data

```sh
# iPhone 18 Pro, iOS 27.2
cd ~/Developer/my-little-crm && frk run 6F91598F-3482-4F0A-BC9A-961142E5F959 -- --dart-define=DEMO_MODE=true

# iPhone 18 Pro, iOS 27.0
cd ~/Developer/my-little-crm && frk run BAE9D741-B583-45DC-B1A2-8BADAD966492 -- --dart-define=DEMO_MODE=true

# iPad (A16), iOS 27.2
cd ~/Developer/my-little-crm && frk run 36D24333-486F-40B7-8A43-4F9F127DCDB6 -- --dart-define=DEMO_MODE=true

# iPad (A16), iOS 27.0
cd ~/Developer/my-little-crm && frk run F6CC4611-5572-435A-A0E0-72FC606D1E3A -- --dart-define=DEMO_MODE=true

# iPhone Duo, iOS 27.2
cd ~/Developer/my-little-crm && frk run 91244657-D57B-4081-B5EE-B96A5E35AB38 -- --dart-define=DEMO_MODE=true
```

## With flutter

### Own data

```sh
# iPhone 18 Pro, iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 6F91598F-3482-4F0A-BC9A-961142E5F959 -b && flutter run -d 6F91598F-3482-4F0A-BC9A-961142E5F959

# iPhone 18 Pro, iOS 27.0
cd ~/Developer/my-little-crm && xcrun simctl bootstatus BAE9D741-B583-45DC-B1A2-8BADAD966492 -b && flutter run -d BAE9D741-B583-45DC-B1A2-8BADAD966492

# iPad (A16), iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 36D24333-486F-40B7-8A43-4F9F127DCDB6 -b && flutter run -d 36D24333-486F-40B7-8A43-4F9F127DCDB6

# iPad (A16), iOS 27.0
cd ~/Developer/my-little-crm && xcrun simctl bootstatus F6CC4611-5572-435A-A0E0-72FC606D1E3A -b && flutter run -d F6CC4611-5572-435A-A0E0-72FC606D1E3A

# iPhone Duo, iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 91244657-D57B-4081-B5EE-B96A5E35AB38 -b && flutter run -d 91244657-D57B-4081-B5EE-B96A5E35AB38
```

### Sample data

```sh
# iPhone 18 Pro, iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 6F91598F-3482-4F0A-BC9A-961142E5F959 -b && flutter run -d 6F91598F-3482-4F0A-BC9A-961142E5F959 --dart-define=DEMO_MODE=true

# iPhone 18 Pro, iOS 27.0
cd ~/Developer/my-little-crm && xcrun simctl bootstatus BAE9D741-B583-45DC-B1A2-8BADAD966492 -b && flutter run -d BAE9D741-B583-45DC-B1A2-8BADAD966492 --dart-define=DEMO_MODE=true

# iPad (A16), iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 36D24333-486F-40B7-8A43-4F9F127DCDB6 -b && flutter run -d 36D24333-486F-40B7-8A43-4F9F127DCDB6 --dart-define=DEMO_MODE=true

# iPad (A16), iOS 27.0
cd ~/Developer/my-little-crm && xcrun simctl bootstatus F6CC4611-5572-435A-A0E0-72FC606D1E3A -b && flutter run -d F6CC4611-5572-435A-A0E0-72FC606D1E3A --dart-define=DEMO_MODE=true

# iPhone Duo, iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 91244657-D57B-4081-B5EE-B96A5E35AB38 -b && flutter run -d 91244657-D57B-4081-B5EE-B96A5E35AB38 --dart-define=DEMO_MODE=true
```

## Automatic tests

These tap through the main features on the simulator.

```sh
# iPhone 18 Pro, iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 6F91598F-3482-4F0A-BC9A-961142E5F959 -b && flutter test integration_test/core_journey_test.dart -d 6F91598F-3482-4F0A-BC9A-961142E5F959

# iPhone 18 Pro, iOS 27.0
cd ~/Developer/my-little-crm && xcrun simctl bootstatus BAE9D741-B583-45DC-B1A2-8BADAD966492 -b && flutter test integration_test/core_journey_test.dart -d BAE9D741-B583-45DC-B1A2-8BADAD966492

# iPad (A16), iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 36D24333-486F-40B7-8A43-4F9F127DCDB6 -b && flutter test integration_test/core_journey_test.dart -d 36D24333-486F-40B7-8A43-4F9F127DCDB6

# iPad (A16), iOS 27.0
cd ~/Developer/my-little-crm && xcrun simctl bootstatus F6CC4611-5572-435A-A0E0-72FC606D1E3A -b && flutter test integration_test/core_journey_test.dart -d F6CC4611-5572-435A-A0E0-72FC606D1E3A

# iPhone Duo, iOS 27.2
cd ~/Developer/my-little-crm && xcrun simctl bootstatus 91244657-D57B-4081-B5EE-B96A5E35AB38 -b && flutter test integration_test/core_journey_test.dart -d 91244657-D57B-4081-B5EE-B96A5E35AB38
```

## A real iPhone

Unlock the phone and keep it nearby. This installs a release build. It keeps
the records already in the app, and `--no-bump` leaves the build number alone.

```sh
# iPhone Duo (found by its model, iPhone19,4)
cd ~/Developer/my-little-crm && frk build --deploy "$(xcrun devicectl list devices | grep 'iPhone19,4' | grep physical | grep -oE '[0-9A-F]{8}-[0-9A-F]{16}' | head -1)" --no-bump

# Any other iPhone: list them, then use its UDID
xcrun devicectl list devices
cd ~/Developer/my-little-crm && frk build --deploy <UDID> --no-bump
```

This repository is public, so don't write a real phone's UDID here.

To use the phone from the Mac, open Device Hub, select the phone and choose
**View Screen**. Removing the app from a phone deletes its records.

## See the intro again

The intro is shown once per install. On a simulator, remove the app and run it
again. This deletes that simulator's records:

```sh
xcrun simctl uninstall 6F91598F-3482-4F0A-BC9A-961142E5F959 com.repasscloud.mylittlecrm
```
