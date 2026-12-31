import runpy
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

controller = runpy.run_path(str(Path(__file__).resolve().parents[1] / "screen-record"))
AudioCapture = controller["AudioCapture"]
Recorder = controller["Recorder"]


class AudioCaptureTests(unittest.TestCase):
    def test_silent_device_and_microphone_sources(self):
        for device, microphone, expected in [(False, False, ""), (True, False, "speaker.monitor"), (False, True, "microphone")]:
            capture = AudioCapture()
            with patch.object(capture, "pactl", return_value="speaker" if device else "microphone") as command:
                self.assertEqual(capture.source(device, microphone), expected)
                self.assertEqual(command.call_count, int(device or microphone))
            self.assertEqual(capture.modules, [])

    def test_both_sources_are_mixed_and_unloaded_in_reverse_order(self):
        capture = AudioCapture()
        with patch.object(capture, "pactl", side_effect=["speaker", "microphone", "10", "11", "12", "", "", ""]) as command:
            source = capture.source(True, True)
            self.assertTrue(source.startswith("alvarium_recording_"))
            self.assertTrue(source.endswith(".monitor"))
            calls = command.call_args_list
            self.assertIn("source=speaker.monitor", calls[3].args)
            self.assertIn("source=microphone", calls[4].args)
            capture.close()
            self.assertEqual([call.args for call in command.call_args_list[-3:]],
                             [("unload-module", "12"), ("unload-module", "11"), ("unload-module", "10")])
        self.assertEqual(capture.modules, [])

    def test_partial_setup_failure_still_cleans_up(self):
        capture = AudioCapture()
        with patch.object(capture, "pactl", side_effect=["speaker", "microphone", "10", subprocess.CalledProcessError(1, "pactl"), ""]) as command:
            with self.assertRaises(subprocess.CalledProcessError):
                capture.source(True, True)
            capture.close()
            self.assertEqual(command.call_args.args, ("unload-module", "10"))

    def test_monitor_source_is_not_accepted_as_a_microphone(self):
        capture = AudioCapture()
        with patch.object(capture, "pactl", return_value="speaker.monitor"):
            with self.assertRaisesRegex(ValueError, "microphone"):
                capture.source(False, True)

    def test_recorder_passes_both_flags_and_cleans_up_on_encoder_error(self):
        with tempfile.TemporaryDirectory() as directory:
            recorder = Recorder(Path(directory))
            with patch.object(AudioCapture, "source", return_value="mixed.monitor") as source, \
                 patch.object(AudioCapture, "close") as cleanup, \
                 patch.object(subprocess, "Popen", side_effect=OSError("encoder failed")), \
                 patch.dict(Recorder.record.__globals__, {"notify": lambda *args: None}):
                recorder.record({"mode": "screen", "audio": True, "microphone": True, "delay": 0, "directory": directory})
                source.assert_called_once_with(True, True)
                cleanup.assert_called_once()
                self.assertEqual(recorder.state["phase"], "error")


if __name__ == "__main__":
    unittest.main()
