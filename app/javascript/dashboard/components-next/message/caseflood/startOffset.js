export const startOffsetSeconds = (fragments, atMs) => {
  const holding = fragments.find(
    f =>
      f.programDateTime !== null &&
      atMs >= f.programDateTime &&
      atMs < f.programDateTime + f.duration * 1000
  );
  if (holding) return holding.start + (atMs - holding.programDateTime) / 1000;
  const after = fragments.find(
    f => f.programDateTime !== null && f.programDateTime > atMs
  );
  return after ? after.start : 0;
};
