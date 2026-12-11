#!/usr/bin/env python3
import sys
from math import sqrt

import numpy


def build_input():
    arr = []
    for i in range(512):
        re = (i * i) % 1024
        im = (i * (i + 13)) % 1024
        arr.append(re + 1j * im)
    return arr


def verify(lines):
    arr = build_input()
    expected = [x for x in numpy.fft.ifft(arr[:256])]
    expected += [x for x in numpy.fft.ifft(arr[256:])]

    max_diff = 0.0
    rms_diff = 0.0
    for line_number, line in enumerate(lines):
        index_text, value_text = line.split(':', 1)
        try:
            index = int(index_text)
        except ValueError:
            continue
        real, imag = (int(x) for x in value_text.split())
        actual = real + 1j * imag
        expected_value = expected[index] * 16
        diff = abs(actual - expected_value)
        max_diff = max(max_diff, diff)
        rms_diff += diff ** 2
        if diff >= 8:
            print(
                f"line {line_number} index {index} "
                f"should be {expected_value}, is {actual}"
            )

    rms_diff = sqrt(rms_diff / len(lines))
    print(f"maxDiff = {max_diff:.2f}")
    print(f"rmsDiff = {rms_diff:.2f}")


if __name__ == "__main__":
    verify(sys.stdin.readlines())
