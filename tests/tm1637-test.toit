import expect show *
import gpio

import ..src.tm1637

/** A pin that calls the given lambda with the new level. */
class FakePin extends gpio.VirtualPin:
  constructor set/Lambda: super set
  get: return 0

/** Simulated chip that decodes the messages on the two pins. */
class FakeChip:
  clock/int := 0
  data/int := 0
  bits/List := []
  messages/List := []

  clock-pin -> gpio.Pin:
    return FakePin:: | value/int |
      if clock == 0 and value == 1: bits.add data
      clock = value

  data-pin -> gpio.Pin:
    return FakePin:: | value/int |
      if clock == 1 and data == 1 and value == 0: bits = []
      if clock == 1 and data == 0 and value == 1: messages.add decode_
      data = value

  decode_ -> List:
    // Each byte is followed by the acknowledgment.
    return List bits.size / 9: | index/int |
      result := 0
      8.repeat: result |= bits[index * 9 + it] << it
      result

  /** The segments of the four digits. */
  shown -> List: return messages.last[1..]

main:
  chip := FakeChip
  display := Tm1637 chip.clock-pin chip.data-pin
  expect-equals [0, 0, 0, 0] chip.shown

  display.showNumber 1234
  expect-equals [0x06, 0x5b, 0x4f, 0x66] chip.shown
  display.showNumber 20
  expect-equals [0, 0, 0x5b, 0x3f] chip.shown
  display.showNumber 20 --leading_zero
  expect-equals [0x3f, 0x3f, 0x5b, 0x3f] chip.shown
  display.showNumber 0
  expect-equals [0, 0, 0, 0x3f] chip.shown
