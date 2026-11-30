import { fit } from "../../core/index.js";
import { metadata } from "./_lib.js";

export const meta = metadata("recoil", "Recoil air", [80, 48], [40, 24], 0.22);

export function draw(p, seconds, options) {
  const t = seconds / meta.duration;
  if (t < 0 || t >= 1) return;
  const colors = fit(options.palette, 7);
  const travel = 1 - (1 - t) ** 3;
  const fade = 1 - t;
  // Two broken pressure fronts leave the middle clear for the body.
  for (const side of [-1, 1]) {
    const lead = 4 + travel * (side < 0 ? 23 : 19);
    const spread = 3 + travel * 5;
    p.poly([[lead - 13 * fade, side * (spread + 2)],
            [lead, side * spread], [lead - 5 * fade, side * (spread - 2)]],
           colors[3], fade);
    p.line(lead - 6 * fade, side * (spread + 1), lead, side * spread, colors[5], fade);
  }
  const head = 6 + travel * 25;
  p.line(head - 9 * fade, 0, head, 0, colors[4], fade * fade);
}
