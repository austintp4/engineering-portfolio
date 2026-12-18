"""Desktop model of the EEC 10 steering rules. All thresholds are illustrative."""
from statistics import mean


def level(filtered):
    """Average ten consecutive peaks from a filtered channel in volts."""
    if len(filtered) != 1000:
        raise ValueError("Expected 1000 filtered samples")
    return mean(max(filtered[i:i+100]) for i in range(0, 1000, 100))


def steer(left, right, previous_forward_peak=None, floor=0.05, tolerance=0.02, drop=0.15):
    peak = max(left, right)
    if peak <= floor:
        return "stop"
    if previous_forward_peak is not None and previous_forward_peak - peak >= drop:
        return "pivot"
    if abs(left - right) <= tolerance:
        return "forward"
    return "left" if left > right else "right"


if __name__ == "__main__":
    import unittest

    class RobotTests(unittest.TestCase):
        def test_segments(self):
            samples = [0.0] * 1000
            for i in range(10):
                samples[100*i + 99] = i / 10
            self.assertAlmostEqual(level(samples), 0.45)
            with self.assertRaises(ValueError):
                level(samples[:-1])

        def test_commands(self):
            for left, right, prior, expected in [
                (0.01, 0.02, None, "stop"),
                (0.20, 0.21, None, "forward"),
                (0.30, 0.12, None, "left"),
                (0.10, 0.28, None, "right"),
                (0.12, 0.11, 0.40, "pivot"),
                (0.01, 0.01, 0.40, "stop"),
            ]:
                with self.subTest(expected=expected):
                    self.assertEqual(steer(left, right, prior), expected)

    unittest.main()
