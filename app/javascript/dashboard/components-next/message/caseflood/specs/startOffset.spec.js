import { startOffsetSeconds } from '../startOffset';

const T0 = Date.UTC(2026, 11, 15, 16, 0);
const fragments = [
  { start: 0, duration: 60, programDateTime: T0 - 90_000 },
  { start: 60, duration: 60, programDateTime: T0 + 30_000 },
];

describe('startOffsetSeconds', () => {
  it('starts inside the segment that holds the message', () => {
    expect(startOffsetSeconds(fragments, T0 - 60_000)).toBe(30);
    expect(startOffsetSeconds(fragments, T0 + 40_000)).toBe(70);
  });

  it('starts at the next recorded segment when the message fell in a gap', () => {
    expect(startOffsetSeconds(fragments, T0)).toBe(60);
  });

  it('starts at the beginning when nothing comes after the message', () => {
    expect(startOffsetSeconds(fragments, T0 + 10 * 60_000)).toBe(0);
  });
});
