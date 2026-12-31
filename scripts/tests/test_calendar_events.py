import datetime
import importlib.machinery
import io
import json
import os
import pathlib
import stat
import subprocess
import tempfile
import unittest
from zoneinfo import ZoneInfo

ROOT = pathlib.Path(__file__).resolve().parents[1]
calendar = importlib.machinery.SourceFileLoader('alvarium_calendar_events', str(ROOT / 'calendar-events')).load_module()
sync = importlib.machinery.SourceFileLoader('alvarium_calendar_sync', str(ROOT / 'calendar-sync')).load_module()
recent_files = importlib.machinery.SourceFileLoader('alvarium_recent_files', str(ROOT / 'recent-files')).load_module()
LONDON = ZoneInfo('Europe/London')
NOW = datetime.datetime(2026, 11, 8, 6, 30, tzinfo=LONDON)

CALENDAR = '''BEGIN:VCALENDAR\r
VERSION:2.0\r
BEGIN:VEVENT\r
DTSTART;TZID=Europe/London:20261113T143000\r
DTEND;TZID=Europe/London:20261113T151500\r
SUMMARY:Dentist\\, check-up\r
LOCATION:Shenley\r
 Road\r
BEGIN:VALARM\r
TRIGGER:-PT15M\r
SUMMARY:Alarm text\r
END:VALARM\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART:20261108T050000Z\r
DTEND:20261108T070000Z\r
SUMMARY:In progress\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART:20261107T090000Z\r
DTEND:20261107T100000Z\r
SUMMARY:Yesterday\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART;VALUE=DATE:20261121\r
RRULE:FREQ=YEARLY\r
SUMMARY:Birthday\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART;TZID=Europe/London:20261102T100000\r
DTEND;TZID=Europe/London:20261102T103000\r
RRULE:FREQ=WEEKLY;COUNT=3\r
SUMMARY:Team sync\r
END:VEVENT\r
END:VCALENDAR\r
'''


class CalendarEventsTests(unittest.TestCase):
    def upcoming(self, days=30):
        return calendar.upcoming([('test', CALENDAR)], NOW, LONDON, days)

    def test_orders_coming_events_and_skips_past_ones(self):
        titles = [event['title'] for event in self.upcoming()]
        self.assertEqual(titles, ['In progress', 'Team sync', 'Dentist, check-up', 'Team sync', 'Birthday'])

    def test_times_zones_and_folded_text(self):
        dentist = next(event for event in self.upcoming() if event['title'].startswith('Dentist'))
        start = datetime.datetime.fromtimestamp(dentist['start'] / 1000, LONDON)
        self.assertEqual((start.day, start.hour, start.minute), (13, 14, 30))
        self.assertEqual(dentist['end'] - dentist['start'], 45 * 60 * 1000)
        self.assertEqual(dentist['location'], 'ShenleyRoad')
        self.assertFalse(dentist['allDay'])

    def test_all_day_event_lasts_a_day_from_local_midnight(self):
        birthday = next(event for event in self.upcoming() if event['title'] == 'Birthday')
        start = datetime.datetime.fromtimestamp(birthday['start'] / 1000, LONDON)
        self.assertEqual((start.day, start.hour), (21, 0))
        self.assertTrue(birthday['allDay'])
        self.assertEqual(birthday['end'] - birthday['start'], 24 * 3600 * 1000)

    def test_weekly_rule_respects_count(self):
        syncs = [event for event in self.upcoming() if event['title'] == 'Team sync']
        days = [datetime.datetime.fromtimestamp(event['start'] / 1000, LONDON).day for event in syncs]
        # Three occurrences from 2 November; the first is already over.
        self.assertEqual(days, [9, 16])

    def test_window_limits_how_far_ahead(self):
        self.assertEqual([event['title'] for event in self.upcoming(days=3)], ['In progress', 'Team sync'])

    def test_day_counts_cover_each_day_an_event_spans(self):
        trip = CALENDAR.replace('END:VCALENDAR\r\n', 'BEGIN:VEVENT\r\nDTSTART;VALUE=DATE:20261113\r\n'
                                'DTEND;VALUE=DATE:20261116\r\nSUMMARY:Trip\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n')
        counts = calendar.day_counts([('test', trip)], LONDON, datetime.date(2026, 11, 1), datetime.date(2026, 11, 30))
        # The dentist and the first day of the trip share the 13th; the trip ends before the 16th.
        self.assertEqual(counts['2026-11-13'], 2)
        self.assertEqual((counts['2026-11-14'], counts['2026-11-15']), (1, 1))
        self.assertEqual(counts['2026-11-16'], 1)  # Only the team sync.
        self.assertEqual([counts.get('2026-11-0%d' % day) for day in (2, 7, 8, 9)], [1, 1, 1, 1])
        self.assertEqual(counts['2026-11-21'], 1)
        self.assertNotIn('2026-12-01', counts)

    def test_monthly_rule_skips_short_months(self):
        start = datetime.datetime(2026, 1, 31, 9, tzinfo=LONDON)
        moments = list(calendar.occurrences(start, 'FREQ=MONTHLY;COUNT=3', datetime.datetime(2027, 1, 1, tzinfo=LONDON)))
        self.assertEqual([moment.month for moment in moments], [1, 3, 5])



# The shapes Google Calendar's secret iCal feed uses: BYDAY rules, UNTIL in UTC, excluded dates,
# a moved instance (RECURRENCE-ID), a cancelled event and a VTIMEZONE block.
GOOGLE = """BEGIN:VCALENDAR\r
PRODID:-//Google Inc//Google Calendar 70.9054//EN\r
VERSION:2.0\r
X-WR-CALNAME:Family\r
BEGIN:VTIMEZONE\r
TZID:Europe/London\r
BEGIN:STANDARD\r
TZOFFSETFROM:+0100\r
TZOFFSETTO:+0000\r
DTSTART:19701025T020000\r
END:STANDARD\r
END:VTIMEZONE\r
BEGIN:VEVENT\r
DTSTART;TZID=Europe/London:20261102T180000\r
DTEND;TZID=Europe/London:20261102T190000\r
RRULE:FREQ=WEEKLY;BYDAY=MO,WE;UNTIL=20261118T235959Z\r
EXDATE;TZID=Europe/London:20261111T180000\r
UID:swim@google.com\r
SUMMARY:Swimming\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART;TZID=Europe/London:20261110T190000\r
DTEND;TZID=Europe/London:20261110T200000\r
RECURRENCE-ID;TZID=Europe/London:20261109T180000\r
UID:swim@google.com\r
SUMMARY:Swimming (moved)\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART:20261112T120000Z\r
DTEND:20261112T130000Z\r
STATUS:CANCELLED\r
UID:lunch@google.com\r
SUMMARY:Lunch\r
END:VEVENT\r
BEGIN:VEVENT\r
DTSTART;VALUE=DATE:20261101\r
DTEND;VALUE=DATE:20261102\r
RRULE:FREQ=MONTHLY;BYMONTHDAY=1\r
UID:bins@google.com\r
SUMMARY:Bins\r
END:VEVENT\r
END:VCALENDAR\r
"""


class GoogleFeedTests(unittest.TestCase):
    def starts(self, title, days=30):
        found = calendar.upcoming([('google', GOOGLE)], NOW, LONDON, days)
        return [datetime.datetime.fromtimestamp(event['start'] / 1000, LONDON).strftime('%d %H:%M')
                for event in found if event['title'] == title]

    def test_byday_rule_with_until_exdate_and_moved_instance(self):
        # Mondays and Wednesdays to the 18th; the 11th is excluded and the 9th moved to the 10th.
        self.assertEqual(self.starts('Swimming'), ['16 18:00', '18 18:00'])
        self.assertEqual(self.starts('Swimming (moved)'), ['10 19:00'])

    def test_cancelled_event_is_left_out(self):
        self.assertEqual(self.starts('Lunch'), [])

    def test_all_day_monthly_rule_and_day_counts(self):
        self.assertEqual(self.starts('Bins', days=60), ['01 00:00', '01 00:00'])  # December and January.
        counts = calendar.day_counts([('google', GOOGLE)], LONDON, datetime.date(2026, 11, 1), datetime.date(2026, 12, 31))
        self.assertEqual((counts['2026-11-01'], counts['2026-12-01']), (1, 1))
        self.assertNotIn('2026-11-09', counts)  # Moved to the 10th.
        self.assertNotIn('2026-11-11', counts)  # Excluded.

    def test_long_running_daily_rule_reaches_the_window(self):
        old = 'BEGIN:VEVENT\r\nDTSTART:20100101T080000Z\r\nDTEND:20100101T081500Z\r\nRRULE:FREQ=DAILY\r\nSUMMARY:Pill\r\nEND:VEVENT\r\n'
        found = calendar.upcoming([('t', 'BEGIN:VCALENDAR\r\n' + old + 'END:VCALENDAR\r\n')], NOW, LONDON, 2)
        self.assertEqual([event['title'] for event in found], ['Pill', 'Pill'])


class GoogleSyncTests(unittest.TestCase):
    URL = 'https://calendar.google.com/calendar/ical/me%40gmail.com/private-abc/basic.ics'

    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.folder = pathlib.Path(self.temporary.name) / 'calendar'
        self.state = pathlib.Path(self.temporary.name) / 'state.json'
        self.calls = []

    def tearDown(self):
        self.temporary.cleanup()

    def get(self, url):
        self.calls.append(url)
        return GOOGLE

    def test_parse_feeds_reads_webcal_and_drops_junk(self):
        text = 'webcal://calendar.google.com/a.ics\n  https://x/b.ics \nhttp://plain/c.ics\nhttps://x/b.ics\n'
        self.assertEqual(sync.parse_feeds(text), ['https://calendar.google.com/a.ics', 'https://x/b.ics'])

    def test_downloads_feed_into_folder_and_throttles(self):
        status = sync.sync(self.folder, [self.URL], self.state, max_age=900, now=1000, get=self.get)
        self.assertEqual((status['feeds'], status['ok'], status['skipped']), (1, True, False))
        files = list(self.folder.glob('google-*.ics'))
        self.assertEqual(len(files), 1)
        self.assertNotIn('private-abc', files[0].name)
        again = sync.sync(self.folder, [self.URL], self.state, max_age=900, now=1500, get=self.get)
        self.assertTrue(again['skipped'])
        self.assertEqual(len(self.calls), 1)
        sync.sync(self.folder, [self.URL], self.state, max_age=0, now=1600, get=self.get)
        self.assertEqual(len(self.calls), 2)

    def test_failure_keeps_last_copy_and_never_reports_the_address(self):
        sync.sync(self.folder, [self.URL], self.state, now=1000, get=self.get)

        def broken(url):
            raise sync.urllib.error.HTTPError(url, 404, 'Not Found', {}, io.BytesIO())
        status = sync.sync(self.folder, [self.URL], self.state, now=2000, get=broken)
        self.assertFalse(status['ok'])
        self.assertNotIn('private', status['error'])
        self.assertEqual(status['synced'], 1000 * 1000)
        self.assertEqual(len(list(self.folder.glob('google-*.ics'))), 1)

    def test_rejects_a_page_that_is_not_a_calendar(self):
        status = sync.sync(self.folder, [self.URL], self.state, now=1000, get=lambda url: '<html>Sign in</html>')
        self.assertFalse(status['ok'])
        self.assertEqual(list(self.folder.glob('google-*.ics')), [])

    def test_removed_feeds_are_deleted_but_own_files_stay(self):
        sync.sync(self.folder, [self.URL], self.state, now=1000, get=self.get)
        (self.folder / 'mine.ics').write_text('BEGIN:VCALENDAR\r\nEND:VCALENDAR\r\n')
        status = sync.sync(self.folder, [], self.state, now=1100, get=self.get)
        self.assertEqual(status['feeds'], 0)
        self.assertEqual(sorted(path.name for path in self.folder.iterdir()), ['mine.ics'])

    def test_secret_helper_file_fallback_is_private(self):
        env = dict(os.environ, XDG_STATE_HOME=self.temporary.name, ALVARIUM_CALENDAR_SECRET_BACKEND='file')
        helper = str(ROOT / 'calendar-secret')
        run = lambda *args, text=None: subprocess.run([helper, *args], input=text, capture_output=True, text=True, env=env, check=True).stdout
        self.assertEqual(run('backend').strip(), 'file')
        run('store', text=self.URL + '\n\nhttps://x/b.ics\n')
        self.assertEqual(sync.parse_feeds(run('lookup')), [self.URL, 'https://x/b.ics'])
        stored = pathlib.Path(self.temporary.name) / 'alvarium' / 'calendar' / 'google-feeds'
        self.assertEqual(stat.S_IMODE(stored.stat().st_mode), 0o600)
        run('clear')
        self.assertEqual(run('lookup'), '')


class RecentFilesTests(unittest.TestCase):
    def test_newest_existing_files_first_without_duplicates(self):
        xbel = '''<?xml version="1.0"?>
<xbel version="1.0" xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info">
  <bookmark href="file:///home/a/old.txt" modified="2026-11-01T10:00:00Z"><info><metadata><mime:mime-type type="text/plain"/></metadata></info></bookmark>
  <bookmark href="file:///home/a/My%20Notes.md" modified="2026-11-07T10:00:00Z"><info><metadata><mime:mime-type type="text/markdown"/></metadata></info></bookmark>
  <bookmark href="file:///home/a/gone.png" modified="2026-11-08T10:00:00Z"/>
  <bookmark href="https://example.com/page" modified="2026-11-08T11:00:00Z"/>
</xbel>'''
        with tempfile.NamedTemporaryFile('w', suffix='.xbel') as handle:
            handle.write(xbel)
            handle.flush()
            files = recent_files.recent(handle.name, 5, exists=lambda path: 'gone' not in path)
        self.assertEqual([(item['name'], item['mime']) for item in files],
                         [('My Notes.md', 'text/markdown'), ('old.txt', 'text/plain')])

    def test_missing_bookmarks_file_is_empty(self):
        self.assertEqual(recent_files.recent('/nonexistent/recently-used.xbel', 5), [])


if __name__ == '__main__':
    unittest.main()
