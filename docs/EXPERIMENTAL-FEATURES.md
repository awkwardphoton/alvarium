# Experimental features

An experimental feature ships in a release switched **off**. Anyone who wants
to try it early turns it on in **Settings › System update › Experimental
features**, and can turn it off again at any time. Several can be on at once,
and they stay on across updates for as long as a release still lists them.

This is for features that are finished enough to try but not yet ready to be on
for everyone. Work that isn't in a release yet lives on its own branch.

## Adding one

1. List it in `experimental/features.json`:

   ```json
   {
     "features": [
       {
         "id": "live-notifications",
         "name": "Live notifications",
         "description": "Updates and other long jobs show their progress in the notification shade.",
         "reload": true
       }
     ]
   }
   ```

   - `id`: lowercase letters, digits and dashes, starting with a letter or digit; at most 64 characters. It's
     what settings.json saves, so don't rename it once released.
   - `name` and `description`: shown in Settings.
   - `reload` (optional): `true` when the feature only takes effect after the shell reloads, as Settings then
     says.

2. Check it where the feature starts:

   - QML: `ExperimentalFeatures.isOn("live-notifications")`. It's a binding, so a switch flipped in Settings
     takes effect straight away unless the feature needs a reload.
   - Python: `from alvarium_experimental import enabled`, then `enabled('live-notifications')`.

   Keep the feature's code out of the way while it's off: nothing loaded, no processes started, nothing
   written.

3. Say so in the release's `CHANGELOG.md` section, so people know it's there to try.

## Retiring one

When it's ready for everyone, or if it didn't work out:

1. Remove it from `experimental/features.json`.
2. Remove the `isOn` / `enabled` checks, keeping the feature's code or deleting it.

Saved switches for features a release no longer lists are ignored, so nobody's settings need cleaning up.
