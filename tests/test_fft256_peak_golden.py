#!/usr/bin/env python3
import sys
from math import sqrt

import numpy


DC_AMPLITUDE = 1024
NYQUIST_AMPLITUDE = 1024


def build_input():
    sample = numpy.arange(256)
    return DC_AMPLITUDE + NYQUIST_AMPLITUDE * (-1) ** sample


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

    rms_diff = sqrt(rms_diff / 256)
    strongest = sorted(magnitudes, reverse=True)[:8]

    expected_bins = {0, 128}
    print("Time-domain components: DC (bin 0) and Nyquist (bin 128)")
    print("Strongest frequency bins:")
    for magnitude, index in strongest:
        print(f"{index}: magnitude={magnitude:.2f}")
    print(f"maxDiff = {max_diff:.2f}")
    print(f"rmsDiff = {rms_diff:.2f}")

    peak_magnitude = min(
        abs(actual_spectrum[index]) for index in expected_bins
    )
    only_expected_peaks = all(
        index in expected_bins or abs(actual) < peak_magnitude / 100
        for index, actual in actual_spectrum.items()
    )
    strongest_bins = {index for _, index in strongest[:2]}
    return 0 if (
        strongest_bins == expected_bins
        and only_expected_peaks
        and max_diff < 8
    ) else 1


if __name__ == "__main__":
    sys.exit(verify(sys.stdin.readlines()))
