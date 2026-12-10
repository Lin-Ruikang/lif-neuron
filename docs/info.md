<!---

This file is used to generate your project datasheet. Please fill in the information below and delete any unused
sections.

You can also include images in this folder and reference them in the markdown. Each image must be less than
512 kb in size, and the combined size of all images must be less than 1 MB.
-->

## How it works

A 2-bit leaky integrate-and-fire neuron shown on a VGA screen. Each press of button 0 adds one unit of charge, drawn as water in a bucket. With no input the level leaks down one step about every half second. A press when the bucket is full makes the neuron fire: the screen flashes yellow and the level resets to zero. The button passes through a two-flip-flop synchronizer.

## How to test

Connect a TinyVGA Pmod and a monitor. Press button 0 (ui_in[0]) four times quickly: the bucket fills and the screen flashes yellow. Press slowly and the bucket leaks before it fills, so the neuron never fires.

## External hardware

TinyVGA Pmod connected to the output pins, and a VGA monitor.
