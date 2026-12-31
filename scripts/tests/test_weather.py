import datetime
import importlib.machinery
import json
import os
import pathlib
import tempfile
import unittest
from unittest.mock import patch

MODULE = pathlib.Path(__file__).resolve().parents[1] / 'weather'
weather = importlib.machinery.SourceFileLoader('alvarium_weather', str(MODULE)).load_module()
FIXTURE = json.loads((pathlib.Path(__file__).with_name('fixtures') / 'wttr-j1.json').read_text())
FORECAST = json.loads((pathlib.Path(__file__).with_name('fixtures') / 'wttr-j1-forecast.json').read_text())
UTC = datetime.timezone.utc


class WeatherSymbolTests(unittest.TestCase):
    def test_condition_symbols(self):
        for code, expected in [(119, 'cloud'), (122, 'cloud'), (143, 'mist'), (248, 'foggy'),
                (176, 'rainy_light'), (296, 'rainy_light'), (302, 'rainy'), (308, 'rainy_heavy'),
                (326, 'weather_snowy'), (332, 'snowing'), (338, 'snowing_heavy'), (230, 'snowing_heavy'),
                (317, 'rainy_snow'), (377, 'weather_hail'), (389, 'thunderstorm'), (395, 'weather_mix')]:
            with self.subTest(code=code):
                self.assertEqual(weather.symbol(code), expected)

    def test_clear_sky_follows_day_and_night(self):
        self.assertEqual(weather.symbol(113, is_day=True, description='Sunny'), 'sunny')
        self.assertEqual(weather.symbol(113, is_day=True, description='Clear '), 'clear_day')
        self.assertEqual(weather.symbol(116, is_day=True), 'partly_cloudy_day')
        self.assertEqual(weather.symbol(113, is_day=False), 'partly_cloudy_night')
        self.assertEqual(weather.symbol(116, is_day=False), 'partly_cloudy_night')

    def test_snow_showers_show_the_sun_by_day(self):
        self.assertEqual(weather.symbol(368, is_day=True), 'sunny_snowing')
        self.assertEqual(weather.symbol(179, is_day=False), 'weather_snowy')

    def test_extreme_temperatures_replace_dry_conditions_only(self):
        self.assertEqual(weather.symbol(113, temperature_c=38), 'emergency_heat_2')
        self.assertEqual(weather.symbol(116, temperature_c=32), 'heat')
        self.assertEqual(weather.symbol(113, temperature_c=29), 'sunny')
        self.assertEqual(weather.symbol(119, temperature_c=-14), 'severe_cold')
        self.assertEqual(weather.symbol(338, temperature_c=-14), 'snowing_heavy')
        self.assertEqual(weather.symbol(113, temperature_c=-14, wind_kmph=60), 'severe_cold')

    def test_strong_wind_replaces_dry_conditions_only(self):
        self.assertEqual(weather.symbol(113, wind_kmph=45), 'air')
        self.assertEqual(weather.symbol(302, wind_kmph=45), 'rainy')

    def test_unknown_code_is_cloud(self):
        self.assertEqual(weather.symbol(999), 'cloud')


class WeatherParseTests(unittest.TestCase):
    def test_parses_metric_and_imperial(self):
        noon = datetime.datetime(2026, 11, 8, 12, tzinfo=UTC)
        metric = weather.parse(FIXTURE, 'Europe/London', 'metric', noon)
        self.assertEqual((metric['temperature'], metric['feelsLike'], metric['unit']), (6, 4, '°C'))
        self.assertEqual(metric['location'], 'Strand, United Kingdom')
        self.assertEqual((metric['description'], metric['symbol']), ('Smoky haze', 'mist'))
        imperial = weather.parse(FIXTURE, 'Europe/London', 'imperial', noon)
        self.assertEqual((imperial['temperature'], imperial['unit']), (43, '°F'))

    def test_daytime_uses_location_timezone(self):
        astronomy = {'sunrise': '07:06 AM', 'sunset': '04:21 PM'}
        # 03:00 UTC is midday in Tokyo and night in London.
        moment = datetime.datetime(2026, 11, 8, 3, tzinfo=UTC)
        self.assertFalse(weather.is_daytime(astronomy, 'Europe/London', moment))
        self.assertTrue(weather.is_daytime(astronomy, 'Asia/Tokyo', moment))

    def test_forecast_leads_with_now_then_coming_slots(self):
        morning = datetime.datetime(2026, 11, 8, 10, 30, tzinfo=UTC)
        result = weather.parse(FORECAST, 'Europe/London', 'metric', morning)
        self.assertEqual((result['high'], result['low']), (12, 6))
        hourly = result['hourly']
        self.assertEqual([slot['time'] for slot in hourly], ['Now', '12:00', '15:00', '18:00', '21:00', '00:00', '03:00'])
        self.assertEqual(hourly[0]['temperature'], result['temperature'])
        self.assertEqual([(slot['temperature'], slot['symbol']) for slot in hourly[1:4]],
                         [(9, 'cloud'), (10, 'partly_cloudy_day'), (8, 'partly_cloudy_night')])
        self.assertEqual([(day['date'], day['high'], day['low'], day['symbol']) for day in result['daily']],
                         [('2026-11-08', 12, 6, 'cloud'), ('2026-11-09', 12, 4, 'partly_cloudy_day'),
                          ('2026-11-10', 12, 6, 'rainy_light')])
        imperial = weather.parse(FORECAST, 'Europe/London', 'imperial', morning)
        self.assertEqual((imperial['high'], imperial['daily'][1]['low']), (54, 39))

    def test_missing_forecast_keeps_current_conditions(self):
        result = weather.parse(FIXTURE, 'Europe/London', 'metric', datetime.datetime(2026, 11, 8, 12, tzinfo=UTC))
        self.assertEqual([slot['time'] for slot in result['hourly']], ['Now'])
        self.assertEqual(result['temperature'], 6)

    def test_unknown_timezone_counts_as_day(self):
        self.assertTrue(weather.is_daytime({'sunrise': '07:06 AM', 'sunset': '04:21 PM'}, 'Nowhere/Else'))


class WeatherCacheTests(unittest.TestCase):
    def run_main(self, *arguments):
        with patch('sys.argv', ['weather', *arguments]), patch('builtins.print') as printed:
            code = weather.main()
        return code, json.loads(printed.call_args.args[0])

    def test_failure_falls_back_to_cache_for_same_location(self):
        with tempfile.TemporaryDirectory() as cache, patch.dict(os.environ, {'XDG_CACHE_HOME': cache}):
            replies = {'format=j1': json.dumps(FIXTURE), 'format=%Z': 'Europe/London'}
            with patch.object(weather, 'fetch', side_effect=lambda location, query: replies[query]):
                code, result = self.run_main('--location', 'London')
            self.assertEqual((code, result['temperature']), (0, 6))
            with patch.object(weather, 'fetch', side_effect=OSError('offline')):
                code, result = self.run_main('--location', 'London')
                self.assertEqual((code, result['stale'], result['temperature']), (0, True, 6))
                code, result = self.run_main('--location', 'Paris')
                self.assertEqual((code, result['ok']), (1, False))


if __name__ == '__main__':
    unittest.main()
