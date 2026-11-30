import { fit } from "../../core/index.js";
import { metadata } from "./_lib.js";

export const meta = metadata("dust", "Grounded dust", [72, 40], [36, 30], 0.36);

export function draw(p, seconds, options) {
  const t = seconds / meta.duration;
  if (t < 0 || t >= 1) return;
  const colors = fit(options.palette, 7);
  for (const side of [-1, 1]) {
    for (let i = 0; i < 3; i++) {
      const u = (t - i * 0.07) / (1 - i * 0.07);
      if (u < 0) continue;
      const drift = 1 - (1 - u) ** 2;
      const x = side * (4 + i * 2 + drift * (21 - i * 5));
      const y = -2 - Math.sin(u * Math.PI) * (2 + i * 1.8);
      const radius = 1.6 + 2.3 * Math.sin(u * Math.PI);
      const opacity = (1 - u) ** 1.3;
      p.disc(x, y, radius, colors[1], opacity * 0.65);
      p.disc(x - side, y - 1, radius * 0.75, colors[3], opacity * 0.72);
    }
    const x = side * (3 + 27 * t);
    p.dot(x, -2 - 6 * Math.sin(t * Math.PI), colors[4], 1 - t);
  }
}
