import json
import importlib.machinery
import importlib.util
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch, Mock

path = Path(__file__).resolve().parents[1] / 'cast-desktop'
loader = importlib.machinery.SourceFileLoader('cast_desktop', str(path))
spec = importlib.util.spec_from_loader(loader.name, loader)
cast = importlib.util.module_from_spec(spec)
loader.exec_module(cast)


class CastingTests(unittest.TestCase):
    def test_pipeline_uses_selected_screen_and_bounded_segments(self):
        capture, encode = cast.capture_commands('HDMI-A-1', Path('/tmp/session/desktop.m3u8'))
        self.assertEqual(capture[capture.index('-o') + 1], 'HDMI-A-1')
        self.assertIn('delete_segments+independent_segments', encode)
        self.assertEqual(encode[encode.index('-hls_list_size') + 1], '6')
        self.assertEqual(capture[capture.index('-f') + 1], '/dev/stdout')

    @unittest.skipUnless(importlib.util.find_spec('pychromecast'), 'needs .venv-cast (scripts/run-tests uses it)')
    def test_missing_device_leaves_idle_with_error(self):
        cast.CANCEL.clear()
        with patch('pychromecast.get_listed_chromecasts', return_value=([], None)):
            cast.stream('4b1e7383-fb23-d5a4-3859-ff9ef8a99dd6', 'HDMI-A-1')
        self.assertEqual(cast.STATE['phase'], 'idle')
        self.assertIn('no longer available', cast.STATE['error'])

    def test_stop_cancels_worker(self):
        with patch.object(cast, 'WORKER', Mock(is_alive=lambda: True)):
            cast.dispatch({'action': 'stop'})
        self.assertTrue(cast.CANCEL.is_set())
        self.assertEqual(cast.STATE['phase'], 'stopping')
        cast.CANCEL.clear()

    def test_process_cleanup_kills_after_timeout(self):
        process = Mock()
        process.poll.return_value = None
        process.wait.side_effect = [subprocess.TimeoutExpired('capture', 3), 0]
        cast.stop_process(process)
        process.terminate.assert_called_once()
        process.kill.assert_called_once()

    def test_audio_route_restores_existing_and_new_streams(self):
        with tempfile.TemporaryDirectory() as folder, patch.object(cast, 'RUNTIME', Path(folder)):
            route = cast.CastAudioRoute()
            sinks = [{'index': 1, 'name': 'speakers'}, {'index': 2, 'name': 'headphones'}, {'index': 3, 'name': route.sink}]
            streams = [{'index': 10, 'sink': 1}, {'index': 11, 'sink': 2}]
            default = ['speakers']
            unloaded = []
            def pactl(*args):
                if args == ('get-default-sink',):
                    return default[0]
                if args[0] == 'load-module':
                    return '42'
                if args[0] == 'set-default-sink':
                    default[0] = args[1]
                    return ''
                if args[0] == 'move-sink-input':
                    target = next(s['index'] for s in sinks if s['name'] == args[2])
                    next(s for s in streams if str(s['index']) == args[1])['sink'] = target
                    return ''
                if args[0] == 'unload-module':
                    unloaded.append(args[1])
                    return ''
                if args[-1] == 'modules':
                    return '42\tmodule-null-sink\tsink_name=' + route.sink
                return json.dumps(sinks if args[-1] == 'sinks' else streams)
            route.pactl = pactl
            self.assertEqual(route.start(), route.sink + '.monitor')
            self.assertEqual(default[0], route.sink)
            self.assertTrue(all(s['sink'] == 3 for s in streams))
            streams.append({'index': 12, 'sink': 1})
            route.update()
            self.assertEqual(streams[-1]['sink'], 3)
            route.close()
            self.assertEqual(default[0], 'speakers')
            self.assertEqual([s['sink'] for s in streams], [1, 2, 1])
            self.assertEqual(unloaded, ['42'])
            self.assertFalse((Path(folder) / 'audio-route.json').exists())

    def test_real_hls_muxer_with_and_without_audio(self):
        for audio in (False, True):
            with self.subTest(audio=audio), tempfile.TemporaryDirectory() as folder:
                playlist = Path(folder) / 'desktop.m3u8'
                _, encode = cast.capture_commands('test', playlist, 'test.monitor' if audio else None)
                command = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-f', 'lavfi',
                           '-i', 'testsrc2=size=320x180:rate=30']
                if audio:
                    command += ['-f', 'lavfi', '-i', 'sine=frequency=440:sample_rate=48000', '-c:a', 'aac']
                command += ['-t', '4', '-c:v', 'libx264', '-g', '30', '-pix_fmt', 'yuv420p', '-f', 'mpegts', 'pipe:1']
                source = subprocess.Popen(command, stdout=subprocess.PIPE)
                result = subprocess.run(encode, stdin=source.stdout, capture_output=True, timeout=20)
                source.stdout.close()
                source.wait(timeout=5)
                self.assertEqual(result.returncode, 0, result.stderr.decode())
                self.assertGreaterEqual(playlist.read_text().count('#EXTINF'), 3)
                segments = list(Path(folder).glob('*.ts'))
                self.assertGreaterEqual(len(segments), 3)
                probe = json.loads(subprocess.check_output(['ffprobe', '-v', 'error', '-show_streams', '-of', 'json', str(segments[0])]))
                codecs = [stream['codec_name'] for stream in probe['streams']]
                self.assertIn('h264', codecs)
                self.assertEqual('aac' in codecs, audio)


if __name__ == '__main__':
    unittest.main()
