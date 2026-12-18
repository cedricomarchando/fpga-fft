#!/usr/bin/env python3
import sys
from math import sqrt
from pathlib import Path

import numpy


TEST_BIN = 64
SAMPLE_AMPLITUDE = 1024


def build_input():
    sample = numpy.arange(256)
    angle = 2 * numpy.pi * TEST_BIN * sample / 256
    return numpy.rint(SAMPLE_AMPLITUDE * numpy.exp(-1j * angle))


def verify(lines):
    actual_spectrum = {}

    for line in lines:
        if ":" not in line:
            continue
        index_text, value_text = line.split(":", 1)
        try:
            index = int(index_text)
            real, imag = (int(x) for x in value_text.split())
        except ValueError:
            continue
        actual_spectrum[index] = real + 1j * imag

    # The generated 256-point IFFT applies SCALE_DIV_N to both radix-4 FFTs in
    # the 16-point second stage, so compare against NumPy after correcting 16.
    expected = numpy.fft.ifft(build_input()) * 16
    if set(actual_spectrum) != set(range(256)):
        print("Missing or unexpected frequency-bin output")
        return 1

    max_diff = 0.0
    rms_diff = 0.0
    magnitudes = []
    for index in range(256):
        actual = actual_spectrum[index]
        diff = abs(actual - expected[index])
        max_diff = max(max_diff, diff)
        rms_diff += diff ** 2
        magnitudes.append((abs(actual), index))
        print(f"{index}: expected={expected[index]:.2f}, actual={actual:.2f}, diff={diff:.2f}")

    rms_diff = sqrt(rms_diff / 256)
    strongest = sorted(magnitudes, reverse=True)[:8]

    expected_bin = TEST_BIN
    print(f"Time-domain complex oscillation: bin {TEST_BIN} (Fs/4)")
    print("Strongest frequency bins:")
    for magnitude, index in strongest:
        print(f"{index}: magnitude={magnitude:.2f}")
    print(f"maxDiff = {max_diff:.2f}")
    print(f"rmsDiff = {rms_diff:.2f}")

    peak_magnitude = abs(actual_spectrum[expected_bin])
    only_expected_peaks = all(
        index == expected_bin or abs(actual) < peak_magnitude / 100
        for index, actual in actual_spectrum.items()
    )
    strongest_bin = strongest[0][1]
    return 0 if (
        strongest_bin == expected_bin
        and only_expected_peaks
        and max_diff < 8
    ) else 1


if __name__ == "__main__":
    default_output = Path(__file__).resolve().parents[1] / "tests" / "test_ifft256_peak.dat"
    output_path = Path(sys.argv[1]) if len(sys.argv) > 1 else default_output
    if not output_path.is_file():
        print(f"Output file not found: {output_path}", file=sys.stderr)
        sys.exit(1)
    with output_path.open() as output:
        sys.exit(verify(output.readlines()))
