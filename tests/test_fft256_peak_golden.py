#!/usr/bin/env python3
import sys
from math import sqrt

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

    print(f"Time-domain bin: {TEST_BIN}")
    print("Strongest frequency bins:")
    for magnitude, index in strongest:
        print(f"{index}: magnitude={magnitude:.2f}")
    print(f"maxDiff = {max_diff:.2f}")
    print(f"rmsDiff = {rms_diff:.2f}")

    peak_magnitude = abs(actual_spectrum[TEST_BIN])
    one_peak = all(
        index == TEST_BIN or abs(actual) < peak_magnitude / 100
        for index, actual in actual_spectrum.items()
    )
    return 0 if strongest[0][1] == TEST_BIN and one_peak else 1


if __name__ == "__main__":
    sys.exit(verify(sys.stdin.readlines()))
