import QtQuick
import QtTest
import "../../modules/login/styles"

// Every color role in the login Theme must equal its palette entry.
// Catches roles that silently resolve to another value, such as on* names
// that QML treats as signal handlers and reads back as #000000.
TestCase {
 name: "AlvariumLoginThemeTokens"
 function camel(key) { return key.replace(/_([a-z])/g, (m, c) => c.toUpperCase()); }
 function checkMode(mode) {
  Theme.mode = mode;
  const scheme = Theme.scheme;
  let checked = 0;
  for (const key of Object.keys(scheme)) {
   const expected = scheme[key];
   if (typeof expected !== "string" || !/^#[0-9a-fA-F]{6}$/.test(expected)) continue;
   const role = camel(key);
   if (Theme[role] === undefined) continue;
   compare(String(Theme[role]).toLowerCase(), expected.toLowerCase(), mode + " " + role);
   checked++;
  }
  verify(checked >= 40, mode + ": only " + checked + " roles checked");
 }
 function test_dark() { checkMode("dark"); }
 function test_light() { checkMode("light"); }
 function cleanupTestCase() { Theme.mode = "light"; }
}
