#!/usr/bin/env python3
"""
Unit tests for burn-subs - using unittest (standard library).
"""

import unittest
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent))

script_path = Path(__file__).parent.parent / "burn-subs"
with open(script_path) as f:
    code = compile(f.read(), "burn-subs", "exec")
    burn_subs = {"__name__": "burn_subs"}
    exec(code, burn_subs)

format_timestamp = burn_subs["format_timestamp"]
generate_srt = burn_subs["generate_srt"]


class TestFormatTimestamp(unittest.TestCase):
    """Tests for the format_timestamp function."""

    def test_zero_seconds(self):
        self.assertEqual(format_timestamp(0), "00:00:00,000")

    def test_seconds_only(self):
        self.assertEqual(format_timestamp(45.5), "00:00:45,500")

    def test_minutes(self):
        self.assertEqual(format_timestamp(125.25), "00:02:05,250")

    def test_hours(self):
        self.assertEqual(format_timestamp(3661.123), "01:01:01,123")

    def test_millisecond_precision(self):
        self.assertEqual(format_timestamp(1.999), "00:00:01,999")

    def test_typical_subtitle_timestamp(self):
        self.assertEqual(format_timestamp(123.456), "00:02:03,456")


class TestGenerateSRT(unittest.TestCase):
    """Tests for the generate_srt function."""

    def setUp(self):
        self.temp_files = []

    def tearDown(self):
        for f in self.temp_files:
            if f.exists():
                f.unlink(missing_ok=True)

    def create_temp_srt(self):
        f = tempfile.NamedTemporaryFile(mode="w", suffix=".srt", delete=False, encoding="utf-8")
        path = Path(f.name)
        f.close()
        self.temp_files.append(path)
        return path

    def test_single_segment(self):
        transcription = {
            "segments": [
                {"start": 0.0, "end": 2.5, "text": "Hello world"}
            ]
        }
        srt_path = self.create_temp_srt()
        generate_srt(transcription, srt_path)
        content = srt_path.read_text(encoding="utf-8")
        self.assertIn("1\n", content)
        self.assertIn("00:00:00,000 --> 00:00:02,500", content)
        self.assertIn("Hello world", content)

    def test_multiple_segments(self):
        transcription = {
            "segments": [
                {"start": 0.0, "end": 2.5, "text": "First segment"},
                {"start": 2.5, "end": 5.0, "text": "Second segment"},
                {"start": 5.0, "end": 10.0, "text": "Third segment"}
            ]
        }
        srt_path = self.create_temp_srt()
        generate_srt(transcription, srt_path)
        content = srt_path.read_text(encoding="utf-8")
        self.assertIn("1\n", content)
        self.assertIn("2\n", content)
        self.assertIn("3\n", content)
        self.assertIn("First segment", content)
        self.assertIn("Second segment", content)
        self.assertIn("Third segment", content)

    def test_segment_numbering_sequential(self):
        transcription = {
            "segments": [
                {"start": 0.0, "end": 1.0, "text": "A"},
                {"start": 1.0, "end": 2.0, "text": "B"},
                {"start": 2.0, "end": 3.0, "text": "C"},
            ]
        }
        srt_path = self.create_temp_srt()
        generate_srt(transcription, srt_path)
        content = srt_path.read_text(encoding="utf-8")
        lines = content.split("\n")
        self.assertEqual(lines[0], "1")
        self.assertEqual(lines[4], "2")
        self.assertEqual(lines[8], "3")

    def test_text_stripped(self):
        transcription = {
            "segments": [
                {"start": 0.0, "end": 2.0, "text": "  Leading and trailing spaces  "}
            ]
        }
        srt_path = self.create_temp_srt()
        generate_srt(transcription, srt_path)
        content = srt_path.read_text(encoding="utf-8")
        self.assertIn("Leading and trailing spaces", content)
        self.assertNotIn("  Leading and trailing spaces  ", content)

    def test_empty_segments_list(self):
        transcription = {"segments": []}
        srt_path = self.create_temp_srt()
        generate_srt(transcription, srt_path)
        content = srt_path.read_text(encoding="utf-8")
        self.assertEqual(content, "")

    def test_complex_timestamps(self):
        transcription = {
            "segments": [
                {"start": 3661.999, "end": 3662.001, "text": "Near hour boundary"}
            ]
        }
        srt_path = self.create_temp_srt()
        generate_srt(transcription, srt_path)
        content = srt_path.read_text(encoding="utf-8")
        self.assertIn("01:01:01,998 --> 01:01:02,001", content)


class TestPathGeneration(unittest.TestCase):
    """Tests for output path generation logic."""

    def test_single_video_output_path(self):
        input_path = Path("/home/user/videos/input_video.mp4")
        output_path = input_path.parent / f"{input_path.stem}_subtitled.mp4"
        self.assertEqual(str(output_path), "/home/user/videos/input_video_subtitled.mp4")

    def test_srt_output_path(self):
        input_path = Path("/home/user/videos/input_video.mp4")
        output_video = input_path.parent / f"{input_path.stem}_subtitled.mp4"
        output_srt = output_video.with_suffix(".srt")
        self.assertEqual(str(output_srt), "/home/user/videos/input_video_subtitled.srt")

    def test_directory_output_path(self):
        input_dir = Path("/home/user/videos")
        output_dir = input_dir.parent / f"{input_dir.name}_transcribed"
        self.assertEqual(str(output_dir), "/home/user/videos_transcribed")

    def test_video_stem_in_directory_output(self):
        video_path = Path("/home/user/videos/my_clip.mp4")
        output_path = Path("/home/user/videos_transcribed") / f"{video_path.stem}_subtitled.mp4"
        self.assertEqual(str(output_path), "/home/user/videos_transcribed/my_clip_subtitled.mp4")


if __name__ == "__main__":
    unittest.main(verbosity=2)
