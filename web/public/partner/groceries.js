// The app's "this week" list (GroceryPlan.make), for the next seven days.
import { dayNumber, dayString } from './cycle.js';

const WEEK = ['produce', 'meatAndFish', 'dairyAndEggs'];

export function weekList(cycle, day, content) {
  const kept = new Map();
  for (let i = 0; i < 7; i++) {
    const date = dayString(dayNumber(day) + i);
    // while a period is late, the days ahead stay late luteal instead of starting a cycle that hasn't
    const n = cycle.isLate(day) ? cycle.cycle : cycle.cycleDay(date);
    for (const item of content.groceries[cycle.window(n)]) {
      if (WEEK.includes(item.aisle) && !kept.has(item.name)) kept.set(item.name, item);
    }
  }
  return WEEK.map(id => ({
    aisle: content.aisles[id],
    items: [...kept.values()].filter(i => i.aisle === id).map(({ name, why }) => ({ name, why })),
  })).filter(g => g.items.length);
}
